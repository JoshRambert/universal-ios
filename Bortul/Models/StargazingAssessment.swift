import Foundation

struct StargazingAssessment: Equatable, Sendable {
    enum Verdict: String, Sendable {
        case go = "GO"
        case marginal = "MARGINAL"
        case noGo = "NO-GO"
    }

    let verdict: Verdict
    let score: Int
    let reasons: [String]
    let bestWindow: DateInterval?

    var telemetry: String { reasons.first ?? "No anomalies reported" }

    func windowText(in timezone: String) -> String? {
        guard verdict != .noGo, let window = bestWindow,
              let zone = TimeZone(identifier: timezone) else { return nil }
        let style = Date.VerbatimFormatStyle(
            format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
            timeZone: zone, calendar: Calendar(identifier: .gregorian))
        return "\(window.start.formatted(style)) → \(window.end.formatted(style)) LOCAL"
    }

    static func evaluate(_ report: WeatherReport, now: Date? = nil) -> Self {
        guard let zone = TimeZone(identifier: report.timezone) else {
            return unavailable("Unknown forecast time zone")
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        guard let reference = now ?? formatter.date(from: report.current.time) else {
            return unavailable("Missing forecast time")
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let sunsets = report.daily.compactMap { formatter.date(from: $0.sunset) }.sorted()
        // Keep the previous evening's session active after local midnight.
        let active = sunsets.last {
            let elapsed = reference.timeIntervalSince($0)
            return elapsed >= hour && elapsed < 9 * hour
        }
        guard let sunset = active ?? sunsets.first(where: { calendar.isDate($0, inSameDayAs: reference) }) else {
            return unavailable("No sunset available for tonight")
        }
        let start = max(reference, sunset.addingTimeInterval(hour))
        let end = sunset.addingTimeInterval(9 * hour)
        let samples = report.hourly.compactMap { forecast -> Sample? in
            guard let time = formatter.date(from: forecast.time), time >= start, time < end else {
                return nil
            }
            return Sample(time: time, forecast: forecast)
        }.sorted { $0.time < $1.time }
        guard !samples.isEmpty else {
            return unavailable("No hourly forecast for the remaining observing window")
        }
        return score(samples, until: end)
    }
}

private extension StargazingAssessment {
    static let hour: TimeInterval = 3600

    struct Sample {
        let time: Date
        let forecast: HourlyForecast

        var usable: Bool {
            forecast.cloudCover <= 40 && forecast.precipitationProbability <= 30 && forecast.windGusts <= 25
        }
    }

    static func unavailable(_ reason: String) -> Self {
        Self(verdict: .noGo, score: 0, reasons: [reason], bestWindow: nil)
    }

    static func longestRun(_ samples: [Sample], until end: Date) -> DateInterval? {
        var best: DateInterval?
        var start: Date?
        var previous: Date?
        for sample in samples {
            guard sample.usable else {
                previous = nil
                continue
            }
            if previous?.addingTimeInterval(hour) != sample.time {
                start = sample.time
            }
            previous = sample.time
            guard let start else { continue }
            let interval = DateInterval(start: start, end: min(sample.time.addingTimeInterval(hour), end))
            if interval.duration >= 2 * hour && interval.duration > (best?.duration ?? 0) {
                best = interval
            }
        }
        return best
    }

    static func score(_ samples: [Sample], until end: Date) -> Self {
        let hours = samples.map(\.forecast)
        func average(_ value: (HourlyForecast) -> Double) -> Double {
            hours.reduce(0) { $0 + value($1) } / Double(hours.count)
        }
        func number(_ value: Double) -> String {
            value.formatted(.number.locale(Locale(identifier: "en_US_POSIX")).precision(.fractionLength(0...1)))
        }

        let clouds = average(\.cloudCover)
        let layers = average { $0.cloudCoverLow + $0.cloudCoverMid }
        let chance = hours.map(\.precipitationProbability).max() ?? 0
        let wet = hours.contains { $0.precipitation > 0 }
        let wind = average(\.windSpeed)
        let gusts = average(\.windGusts)
        let peak = hours.map(\.windGusts).max() ?? 0
        let spread = hours.map(\.dewPointSpread).min() ?? 0
        let humidity = average(\.relativeHumidity)
        let miles = (hours.map(\.visibility).min() ?? 0) / 1609.344
        var vetoes: [String] = []
        var factors: [(penalty: Double, reason: String)] = []
        var points = 100.0
        func record(_ penalty: Double, _ reason: String, veto: Bool = false) {
            points -= penalty
            if veto {
                vetoes.append(reason)
            } else {
                factors.append((penalty, reason))
            }
        }

        if hours.contains(where: { $0.weatherCode == .thunderstorm || $0.weatherCode == .thunderstormWithHail }) {
            vetoes.append("Thunderstorms forecast. Stay indoors.")
        }
        let sky = clouds >= 90 ? "Overcast" : clouds <= 10 ? "Clear skies" : "Cloud cover"
        record(clouds * 0.5, "\(sky): \(number(clouds))% total cloud cover", veto: clouds >= 90)
        if layers > 0 {
            record(layers * 0.2, "Low clouds \(number(average(\.cloudCoverLow)))%, mid clouds \(number(average(\.cloudCoverMid)))%")
        } else if clouds > 0 {
            record(0, "High cloud only: no low or mid clouds")
        }
        let precipitation = wet ? "Measurable precipitation forecast" : "Precipitation risk"
        record(chance * 0.25 + (wet ? 15 : 0), "\(precipitation): \(number(chance))% peak probability",
               veto: chance >= 70 && wet)
        if wind > 15 {
            record(min(wind - 15, 15), "Wind averages \(number(wind)) mph, which can blur exposures")
        }
        if gusts >= 40 {
            record(10, "Gusts average \(number(gusts)) mph. Unsafe for telescope setup.", veto: true)
        } else if peak > 30 {
            record(10, "Gusts reach \(number(peak)) mph and may shake the mount")
        } else {
            record(0, "Peak gusts: \(number(peak)) mph")
        }
        if spread < 3 {
            record(20, "High dew risk: within \(number(spread))°F of the dew point. Lens fog likely.")
        } else if spread <= 6 {
            record(10, "Moderate dew risk: \(number(spread))°F above the dew point")
        }
        if humidity > 90 {
            record(10, "Humidity averages \(number(humidity))%, increasing fogging risk")
        }
        if miles < 5 {
            record(miles < 2 ? 20 : 10, "Visibility drops to \(number(miles)) miles. Fog or haze possible.")
        }

        let score = Int(min(100, max(0, points)).rounded())
        let verdict: Verdict = !vetoes.isEmpty || score < 40 ? .noGo : score >= 70 ? .go : .marginal
        let reasons = vetoes + factors.sorted { $0.penalty < $1.penalty }.map(\.reason)
        return Self(verdict: verdict, score: score, reasons: reasons, bestWindow: longestRun(samples, until: end))
    }
}
