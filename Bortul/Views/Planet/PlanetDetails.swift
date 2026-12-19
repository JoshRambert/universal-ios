import Foundation

struct PlanetDetails {
    struct Hour {
        let label: String
        let forecast: HourlyForecast
    }

    struct Day {
        let label: String
        let forecast: DailyForecast
    }

    let current: CurrentConditions
    let visibilityMiles: Double?
    let hours: [Hour]
    let days: [Day]
    let sunrise: String?
    let sunset: String?
    let window: String?
    let windowSummary: String?

    init(report: WeatherReport, assessment: StargazingAssessment) {
        current = report.current
        let local = DateFormatter()
        local.locale = Locale(identifier: "en_US_POSIX")
        local.timeZone = TimeZone(identifier: report.timezone) ?? TimeZone(secondsFromGMT: 0)
        local.dateFormat = "yyyy-MM-dd'T'HH:mm"
        let clock = DateFormatter()
        clock.timeZone = local.timeZone
        clock.timeStyle = .short
        let weekday = DateFormatter()
        weekday.timeZone = local.timeZone
        weekday.setLocalizedDateFormatFromTemplate("EEE MMM d")

        let today = String(report.current.time.prefix(10))
        let daily = report.daily.first { $0.time == today }
        func localTime(_ value: String) -> String? {
            local.date(from: value).map { clock.string(from: $0) }
        }
        sunrise = daily.flatMap { localTime($0.sunrise) }
        sunset = daily.flatMap { localTime($0.sunset) }
        days = report.daily.prefix(7).compactMap { day in
            guard let date = local.date(from: day.time + "T12:00") else { return nil }
            return Day(label: day.time == today ? "Today" : weekday.string(from: date), forecast: day)
        }

        let start = String(report.current.time.prefix(13)) + ":00"
        let upcoming = report.hourly.filter { $0.time >= start }.prefix(24)
        hours = upcoming.compactMap { hour in
            guard let label = localTime(hour.time) else { return nil }
            return Hour(label: label, forecast: hour)
        }
        visibilityMiles = upcoming.first.flatMap { hour in
            hour.time.prefix(13) == report.current.time.prefix(13) ? hour.visibility / 1609.344 : nil
        }

        guard assessment.verdict != .noGo, let interval = assessment.bestWindow else {
            window = nil
            windowSummary = nil
            return
        }
        window = clock.string(from: interval.start) + " – " + clock.string(from: interval.end)
        let samples = upcoming.filter {
            guard let date = local.date(from: $0.time) else { return false }
            return date >= interval.start && date < interval.end
        }
        if let worstDew = samples.min(by: { $0.dewPointSpread < $1.dewPointSpread }) {
            func mean(_ key: KeyPath<HourlyForecast, Double>) -> Int {
                Int((samples.reduce(0.0) { $0 + $1[keyPath: key] } / Double(samples.count)).rounded())
            }
            windowSummary = "\(mean(\.cloudCover))% clouds · \(mean(\.windSpeed)) mph wind · \(worstDew.dewRisk.lowercased()) dew risk"
        } else {
            windowSummary = nil
        }
    }
}
