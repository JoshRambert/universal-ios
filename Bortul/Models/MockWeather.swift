import Foundation

enum MockWeather {
    static let beaverton = sample(
        timezone: "America/Los_Angeles", code: .rain, temperature: 48, dewPoint: 46,
        humidity: 93, feelsLike: 44, clouds: 100, precipitation: 1.2, chance: 95,
        speed: 10, gusts: 22, pressure: 1006, visibility: 6000,
        low: 43, high: 51, sunrise: "07:35", sunset: "16:30")
    static let deathValley = sample(
        timezone: "America/Los_Angeles", code: .clear, temperature: 81, dewPoint: 18,
        humidity: 10, feelsLike: 78, clouds: 0, precipitation: 0, chance: 0,
        speed: 6, gusts: 10, pressure: 1016, visibility: 40000,
        low: 49, high: 84, sunrise: "06:40", sunset: "16:35")
    static let miami = sample(
        timezone: "America/New_York", code: .partlyCloudy, temperature: 88, dewPoint: 77,
        humidity: 70, feelsLike: 99, clouds: 42, precipitation: 0, chance: 35,
        speed: 12, gusts: 18, pressure: 1013, visibility: 18000,
        low: 78, high: 90, sunrise: "06:50", sunset: "17:30")
    static let fairbanks = sample(
        timezone: "America/Anchorage", code: .snow, temperature: 9, dewPoint: 6,
        humidity: 87, feelsLike: -2, clouds: 100, precipitation: 0.4, chance: 85,
        speed: 7, gusts: 13, pressure: 1009, visibility: 1200,
        low: -5, high: 12, sunrise: "10:25", sunset: "15:00")
    static let atacama = sample(
        timezone: "America/Santiago", code: .clear, temperature: 77, dewPoint: 9,
        humidity: 7, feelsLike: 73, clouds: 0, precipitation: 0, chance: 0,
        speed: 11, gusts: 20, pressure: 1019, visibility: 50000,
        low: 39, high: 80, sunrise: "06:40", sunset: "20:00")

    static func report(for location: SavedLocation) -> WeatherReport? {
        switch location {
        case .beaverton: beaverton
        case .deathValley: deathValley
        case .miami: miami
        case .fairbanks: fairbanks
        case .atacama: atacama
        default: nil
        }
    }

    private static func sample(
        timezone: String, code: WeatherCode, temperature: Double, dewPoint: Double,
        humidity: Double, feelsLike: Double, clouds: Double, precipitation: Double,
        chance: Double, speed: Double, gusts: Double, pressure: Double, visibility: Double,
        low: Double, high: Double, sunrise: String, sunset: String
    ) -> WeatherReport {
        let days = (1...7).map { "2026-12-0\($0)" }
        let current = CurrentConditions(
            time: "2026-12-01T13:00", temperature: temperature, relativeHumidity: humidity,
            dewPoint: dewPoint, apparentTemperature: feelsLike, weatherCode: code,
            precipitation: precipitation, cloudCover: clouds, cloudCoverLow: clouds * 0.9,
            cloudCoverMid: clouds * 0.6, cloudCoverHigh: clouds * 0.3, windSpeed: speed,
            windDirection: 220, windGusts: gusts, pressureMSL: pressure, isDay: true)
        let hourly = days.flatMap { day in
            (0..<24).map { hour in
                let warmth = (1 + cos(Double(hour - 15) * .pi / 12)) / 2
                let value = hour == 13 ? temperature : low + (high - low) * warmth
                let dew = min(value - 1, dewPoint)
                let wet = (10..<16).contains(hour)
                return HourlyForecast(
                    time: day + String(format: "T%02d:00", hour), temperature: value,
                    relativeHumidity: min(99, humidity * exp((temperature - dewPoint - value + dew) / 28)),
                    dewPoint: dew, weatherCode: !wet && precipitation > 0 ? .overcast : code,
                    precipitation: wet ? precipitation : 0, precipitationProbability: wet ? chance : chance / 3,
                    cloudCover: clouds, cloudCoverLow: current.cloudCoverLow,
                    cloudCoverMid: current.cloudCoverMid, cloudCoverHigh: current.cloudCoverHigh,
                    windSpeed: speed, windGusts: gusts, visibility: visibility)
            }
        }
        let daily = days.map { day in
            DailyForecast(time: day, weatherCode: code, temperatureMax: high, temperatureMin: low,
                          sunrise: day + "T" + sunrise, sunset: day + "T" + sunset,
                          precipitationSum: precipitation * 6, precipitationProbabilityMax: chance,
                          windSpeedMax: speed)
        }
        return WeatherReport(timezone: timezone, current: current, hourly: hourly, daily: daily)
    }
}
