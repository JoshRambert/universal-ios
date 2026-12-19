import Foundation
import Testing
@testable import Bortul

struct StargazingAssessmentTests {
    @Test func seededLocations() {
        let cases: [(WeatherReport, StargazingAssessment.Verdict, Int)] = [
            (MockWeather.atacama, .go, 100),
            (MockWeather.beaverton, .noGo, 0),
            (MockWeather.fairbanks, .noGo, 0),
            (MockWeather.miami, .marginal, 43),
            (MockWeather.deathValley, .go, 100)
        ]
        for (report, verdict, score) in cases {
            let result = StargazingAssessment.evaluate(report)
            #expect(result.verdict == verdict)
            #expect(result.score == score)
        }
    }

    @Test func telemetryAndWindowText() {
        let clear = StargazingAssessment.evaluate(MockWeather.atacama)
        #expect(clear.windowText(in: MockWeather.atacama.timezone) == "21:00 → 05:00 LOCAL")
        #expect(clear.windowText(in: "Not/AZone") == nil)
        #expect(StargazingAssessment.evaluate(MockWeather.beaverton).windowText(in: MockWeather.beaverton.timezone) == nil)
        let quiet = StargazingAssessment(verdict: .go, score: 100, reasons: [], bestWindow: nil)
        #expect(quiet.telemetry == "No anomalies reported")
        #expect(clear.telemetry == clear.reasons.first ?? "No anomalies reported")
    }

    @Test(arguments: [95, 96, 99])
    func thunderstormVeto(code: Int) {
        let result = assess([hour(21), hour(22, code: code)])
        #expect(result.score == 100)
        #expect(result.verdict == .noGo)
        #expect(result.reasons.first?.hasPrefix("Thunderstorms") == true)
    }

    @Test func averageCloudVeto() {
        let result = assess([hour(21, clouds: 80), hour(22, clouds: 100)])
        #expect(result.score == 55)
        #expect(result.verdict == .noGo)
        #expect(result.reasons.first?.hasPrefix("Overcast") == true)
        #expect(assess([hour(21, clouds: 89)]).verdict == .marginal)
    }

    @Test func precipitationVetoRequiresBothConditions() {
        let result = assess([hour(21, chance: 70), hour(22, rain: 0.1)])
        #expect(result.score == 68)
        #expect(result.verdict == .noGo)
        #expect(result.reasons.first?.hasPrefix("Measurable precipitation") == true)
        #expect(assess([hour(21, chance: 70)]).verdict == .go)
        #expect(assess([hour(21, chance: 69, rain: 1)]).verdict == .marginal)
    }

    @Test func gustVetoUsesAverageNotPeak() {
        let result = assess([hour(21, gusts: 30), hour(22, gusts: 50)])
        #expect(result.score == 90)
        #expect(result.verdict == .noGo)
        #expect(result.reasons.first?.hasPrefix("Gusts average") == true)
        #expect(assess([hour(21, gusts: 29), hour(22, gusts: 50)]).verdict == .go)
    }

    @Test func rainyDayAndNextMorningDoNotAffectClearNight() {
        let result = assess([
            hour(13, code: 95, clouds: 100, chance: 100, rain: 5),
            hour(20, chance: 100, rain: 3), hour(21), hour(22), hour(29, code: 99)
        ])
        #expect(result.verdict == .go)
        #expect(result.score == 100)
        #expect(result.bestWindow == DateInterval(start: date(21), end: date(23)))
    }

    @Test func remainingNightUsesLocalTimeAfterMidnight() {
        let result = assess([hour(21, code: 95), hour(24, rain: 5), hour(25), hour(26), hour(29, code: 99)],
                            now: date(24).addingTimeInterval(1800))
        #expect(result.score == 100)
        #expect(result.verdict == .go)
        #expect(result.bestWindow == DateInterval(start: date(25), end: date(27)))
    }

    @Test func longestRunRespectsGapsAndInclusiveLimits() {
        let result = assess([hour(28), hour(21), hour(22), hour(23, gusts: 26), hour(25),
                             hour(26, clouds: 40, chance: 30, gusts: 25), hour(27)])
        #expect(result.bestWindow == DateInterval(start: date(25), end: date(29)))
        #expect(assess([hour(21), hour(23)]).bestWindow == nil)
        #expect(assess([hour(21), hour(22, clouds: 41), hour(23, chance: 31)]).bestWindow == nil)
        #expect(assess([]).verdict == .noGo)
    }

    @Test func penaltiesAndVerdictBoundaries() {
        #expect(assess([hour(21, wind: 15, gusts: 30, humidity: 90, miles: 5)]).score == 100)
        #expect(assess([hour(21, wind: 60)]).score == 85)
        #expect(assess([hour(21, wind: 25), hour(22, wind: 15)]).score == 95)
        #expect(assess([hour(21, spread: 6)]).score == 90)
        #expect(assess([hour(21, spread: 3, miles: 2)]).score == 80)
        let clear = assess([hour(21, spread: 2, humidity: 91)])
        #expect(clear.score == 70)
        #expect(clear.verdict == .go)
        #expect(clear.reasons.last?.contains("Lens fog") == true)
        let marginal = assess([hour(21, clouds: 80, miles: 1)])
        #expect(marginal.score == 40)
        #expect(marginal.verdict == .marginal)
        #expect(assess([hour(21, clouds: 82, miles: 1)]).verdict == .noGo)
    }

    private func assess(_ hours: [HourlyForecast], now: Date? = nil) -> StargazingAssessment {
        let base = MockWeather.atacama
        let report = WeatherReport(timezone: base.timezone, current: base.current, hourly: hours, daily: base.daily)
        return StargazingAssessment.evaluate(report, now: now)
    }

    private func date(_ hour: Int) -> Date {
        // Santiago is UTC-3 on the seeded December date.
        Date(timeIntervalSince1970: 1_796_083_200 + Double(hour + 3) * 3600)
    }

    private func hour(
        _ index: Int, code: Int = 0, clouds: Double = 0, chance: Double = 0, rain: Double = 0,
        wind: Double = 5, gusts: Double = 10, spread: Double = 15, humidity: Double = 50, miles: Double = 10
    ) -> HourlyForecast {
        let time = String(format: "2026-12-%02dT%02d:00", 1 + index / 24, index % 24)
        return HourlyForecast(
            time: time, temperature: 50, relativeHumidity: humidity, dewPoint: 50 - spread,
            weatherCode: WeatherCode(code), precipitation: rain, precipitationProbability: chance,
            cloudCover: clouds, cloudCoverLow: 0, cloudCoverMid: 0, cloudCoverHigh: clouds,
            windSpeed: wind, windGusts: gusts, visibility: miles * 1609.344)
    }
}
