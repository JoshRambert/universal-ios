typealias WeatherReport = WeatherReportCodable

struct WeatherReportCodable: Codable, Sendable {
    let timezone: String
    let current: CurrentConditions
    let hourly: [HourlyForecast]
    let daily: [DailyForecast]

    static func fetch(for location: SavedLocation, using service: any WeatherService) async throws -> Self {
        try await service.fetchWeather(for: location)
    }

    static func fetch(latitude: Double, longitude: Double, using service: any WeatherService) async throws -> Self {
        try await service.fetchWeather(latitude: latitude, longitude: longitude)
    }
}

protocol DewPointProviding {
    var temperature: Double { get }
    var dewPoint: Double { get }
}

extension DewPointProviding {
    var dewPointSpread: Double { temperature - dewPoint }

    var dewRisk: String {
        if dewPointSpread < 3 { return "High" }
        if dewPointSpread < 6 { return "Moderate" }
        return "Low"
    }
}

typealias CurrentConditions = CurrentConditionsCodable

struct CurrentConditionsCodable: Codable, Sendable, DewPointProviding {
    let time: String
    let temperature: Double
    let relativeHumidity: Double
    let dewPoint: Double
    let apparentTemperature: Double
    let weatherCode: WeatherCode
    let precipitation: Double
    let cloudCover: Double
    let cloudCoverLow: Double
    let cloudCoverMid: Double
    let cloudCoverHigh: Double
    let windSpeed: Double
    let windDirection: Double
    let windGusts: Double
    let pressureMSL: Double
    let isDay: Bool
}

typealias HourlyForecast = HourlyForecastCodable

struct HourlyForecastCodable: Codable, Sendable, DewPointProviding {
    let time: String
    let temperature: Double
    let relativeHumidity: Double
    let dewPoint: Double
    let weatherCode: WeatherCode
    let precipitation: Double
    let precipitationProbability: Double
    let cloudCover: Double
    let cloudCoverLow: Double
    let cloudCoverMid: Double
    let cloudCoverHigh: Double
    let windSpeed: Double
    let windGusts: Double
    let visibility: Double
}

typealias DailyForecast = DailyForecastCodable

struct DailyForecastCodable: Codable, Sendable {
    let time: String
    let weatherCode: WeatherCode
    let temperatureMax: Double
    let temperatureMin: Double
    let sunrise: String
    let sunset: String
    let precipitationSum: Double
    let precipitationProbabilityMax: Double
    let windSpeedMax: Double
}
