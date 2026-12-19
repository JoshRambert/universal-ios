import Foundation
import SwiftUI
import Testing
@testable import Universal

private struct Reading: DewPointProviding {
    let temperature: Double
    let dewPoint: Double = 40
}

@Test func riskThresholds() {
    #expect(Reading(temperature: 42.99).dewRisk == "High")
    #expect(Reading(temperature: 43).dewRisk == "Moderate")
    #expect(Reading(temperature: 45.99).dewRisk == "Moderate")
    #expect(Reading(temperature: 46).dewRisk == "Low")
    #expect(MockWeather.beaverton.current.dewPointSpread == 2)
    #expect(MockWeather.beaverton.hourly.first?.dewRisk == "High")
}

@Test func weatherCodes() {
    let groups: [(WeatherCode, [Int])] = [
        (.clear, [0]), (.mainlyClear, [1]), (.partlyCloudy, [2]), (.overcast, [3]),
        (.fog, [45, 48]), (.drizzle, [51, 53, 55]), (.freezingDrizzle, [56, 57]),
        (.rain, [61, 63, 65]), (.freezingRain, [66, 67]), (.snow, [71, 73, 75, 77]),
        (.rainShowers, [80, 81, 82]), (.snowShowers, [85, 86]), (.thunderstorm, [95]),
        (.thunderstormWithHail, [96, 99]), (.unknown, [-1, 100])
    ]
    for (expected, values) in groups {
        for value in values {
            #expect(WeatherCode(value) == expected)
            #expect(!expected.description.isEmpty && !expected.symbolName.isEmpty)
        }
    }
}

@Test func coordinatesAndUnits() throws {
    let service = OpenMeteoService()
    let url = try service.forecastURL(latitude: -12.25, longitude: 78.125)
    let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
    #expect(components.host == "api.open-meteo.com")
    #expect(components.path == "/v1/forecast")
    let items = try #require(components.queryItems)
    let fields = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    #expect(fields.count == 9)
    #expect(fields["latitude"] == "-12.25")
    #expect(fields["longitude"] == "78.125")
    #expect(fields["temperature_unit"] == "fahrenheit")
    #expect(fields["wind_speed_unit"] == "mph")
    #expect(fields["timezone"] == "auto")
    #expect(fields["forecast_days"] == "7")
    #expect(fields["current"]?.split(separator: ",").count == 15)
    #expect(fields["hourly"]?.split(separator: ",").count == 13)
    #expect(fields["daily"]?.split(separator: ",").count == 8)
    #expect(throws: WeatherServiceError.invalidURL) {
        try service.forecastURL(latitude: 91, longitude: 0)
    }
}

private func fixture(shorten: String? = nil) throws -> Data {
    let url = try OpenMeteoService().forecastURL(latitude: 0, longitude: 0)
    let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    var json: [String: Any] = ["timezone": "UTC"]
    for item in items where ["current", "hourly", "daily"].contains(item.name) {
        var section: [String: Any] = [:]
        for field in (item.value ?? "").components(separatedBy: ",") {
            section[field] = [1, 2]
            if item.name == "current" { section[field] = 1 }
            if field == "sunrise" || field == "sunset" { section[field] = ["a", "b"] }
            if field == shorten { section[field] = [1] }
        }
        section["time"] = ["first", "second"]
        if item.name == "current" { section["time"] = "now" }
        json[item.name] = section
    }
    return try JSONSerialization.data(withJSONObject: json)
}

@Test func responseConversion() throws {
    let url = try OpenMeteoService().forecastURL(latitude: 0, longitude: 0)
    let ok = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
    let report = try OpenMeteoService.decode(fixture(), response: ok)
    #expect(report.current.isDay)
    #expect(report.hourly.map(\.time) == ["first", "second"])
    #expect(report.hourly.map(\.temperature) == [1, 2])
    #expect(report.hourly.last?.weatherCode == .partlyCloudy)
    #expect(report.daily.last?.sunset == "b")
    for field in ["visibility", "precipitation_sum"] {
        let data = try fixture(shorten: field)
        #expect(throws: WeatherServiceError.decodingFailed) {
            try OpenMeteoService.decode(data, response: ok)
        }
    }
    let bad = try #require(HTTPURLResponse(url: url, statusCode: 429, httpVersion: nil, headerFields: nil))
    #expect(throws: WeatherServiceError.badResponse(statusCode: 429)) {
        try OpenMeteoService.decode(Data(), response: bad)
    }
}

private struct OfflineService: WeatherService {
    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        throw WeatherServiceError.networkFailed
    }
}

@MainActor @Test func offlineFallback() async throws {
    #expect(SavedLocation.seedLocations.count == 5)
    for location in SavedLocation.seedLocations {
        let model = WeatherViewModel(location: location, service: OfflineService(), coordinator: AppCoordinator())
        await model.load()
        let report = try #require(model.report)
        #expect(model.isSample)
        #expect(model.assessment == StargazingAssessment.evaluate(report))
        #expect(report.hourly.count == 168)
        #expect(report.daily.count == 7)
        #expect(report.current.temperature == MockWeather.report(for: location)?.current.temperature)
    }
    #expect(MockWeather.fairbanks.current.temperature < 32)
    #expect(MockWeather.fairbanks.current.weatherCode == .snow)
}

@MainActor @Test func offlinePreviewSizes() async {
    let model = WeatherViewModel(location: .atacama, service: nil, coordinator: AppCoordinator())
    await model.load()
    #expect(model.isSample)
    #expect(model.assessment?.verdict == .go)
    #expect(model.bestWindowText?.hasSuffix(" LOCAL") == true)
    for size: DynamicTypeSize in [.large, .xxxLarge, .accessibility3] {
        let content = WeatherView(viewModel: model).dynamicTypeSize(size)
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: 320, height: nil)
        #expect(renderer.uiImage != nil)
    }
}

private struct SuccessfulService: WeatherService {
    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        guard latitude == 25.7617, longitude == -80.1918 else { throw WeatherServiceError.invalidURL }
        return MockWeather.miami
    }
}

@MainActor @Test func successfulLoad() async throws {
    let service = SuccessfulService()
    let model = WeatherViewModel(location: .miami, service: service, coordinator: AppCoordinator())
    await model.load()
    #expect(!model.isSample)
    #expect(model.assessment?.verdict == .marginal)
    #expect(model.report?.current.temperature == 88)
    let manual = try await WeatherReport.fetch(latitude: 25.7617, longitude: -80.1918, using: service)
    #expect(manual.timezone == model.report?.timezone)
}
