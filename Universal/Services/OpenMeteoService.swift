import Foundation

enum WeatherServiceError: Error, Equatable {
    case invalidURL
    case badResponse(statusCode: Int)
    case decodingFailed
    case networkFailed
}

protocol WeatherService: Sendable {
    func fetchWeather(for location: SavedLocation) async throws -> WeatherReport
    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport
}

extension WeatherService {
    func fetchWeather(for location: SavedLocation) async throws -> WeatherReport {
        try await fetchWeather(latitude: location.latitude, longitude: location.longitude)
    }
}

struct OpenMeteoService: WeatherService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        let url = try forecastURL(latitude: latitude, longitude: longitude)
        let result: (Data, URLResponse)
        do {
            result = try await session.data(from: url)
        } catch {
            throw WeatherServiceError.networkFailed
        }
        return try Self.decode(result.0, response: result.1)
    }

    static func decode(_ data: Data, response: URLResponse) throws -> WeatherReport {
        guard let response = response as? HTTPURLResponse else {
            throw WeatherServiceError.networkFailed
        }
        guard (200..<300).contains(response.statusCode) else {
            throw WeatherServiceError.badResponse(statusCode: response.statusCode)
        }
        do {
            return try JSONDecoder().decode(OpenMeteoResponse.self, from: data).report()
        } catch {
            throw WeatherServiceError.decodingFailed
        }
    }

    func forecastURL(latitude: Double, longitude: Double) throws -> URL {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude),
              var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        else { throw WeatherServiceError.invalidURL }

        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "temperature_unit", value: "fahrenheit"),
            URLQueryItem(name: "wind_speed_unit", value: "mph"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7"),
            URLQueryItem(name: "current", value: [
                "temperature_2m",
                "relative_humidity_2m",
                "dew_point_2m",
                "apparent_temperature",
                "weather_code",
                "precipitation",
                "cloud_cover",
                "cloud_cover_low",
                "cloud_cover_mid",
                "cloud_cover_high",
                "wind_speed_10m",
                "wind_direction_10m",
                "wind_gusts_10m",
                "pressure_msl",
                "is_day"
            ].joined(separator: ",")),
            URLQueryItem(name: "hourly", value: [
                "temperature_2m",
                "relative_humidity_2m",
                "dew_point_2m",
                "weather_code",
                "precipitation",
                "precipitation_probability",
                "cloud_cover",
                "cloud_cover_low",
                "cloud_cover_mid",
                "cloud_cover_high",
                "wind_speed_10m",
                "wind_gusts_10m",
                "visibility"
            ].joined(separator: ",")),
            URLQueryItem(name: "daily", value: [
                "weather_code",
                "temperature_2m_max",
                "temperature_2m_min",
                "sunrise",
                "sunset",
                "precipitation_sum",
                "precipitation_probability_max",
                "wind_speed_10m_max"
            ].joined(separator: ","))
        ]
        guard let url = components.url else { throw WeatherServiceError.invalidURL }
        return url
    }
}
