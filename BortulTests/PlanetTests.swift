import Testing
import UIKit
import enum WeatherKit.WeatherCondition
@testable import Bortul

@MainActor @Test func planetSkyStatusMatchesWeather() async {
    for location in [SavedLocation.atacama, .miami, .beaverton] {
        let weather = WeatherViewModel(location: location, service: nil, coordinator: AppCoordinator())
        await weather.load()
        guard let report = weather.report else { Issue.record("Missing sample weather"); return }
        let snapshot = PlanetViewModel.Snapshot(report: report, condition: report.current.weatherCode.condition,
                                                isDaylight: report.current.isDay)
        #expect(snapshot.assessment == weather.assessment)
        #expect(snapshot.bestWindowText == weather.bestWindowText)
        if location == .atacama { #expect(snapshot.bestWindowText == "21:00 → 05:00 LOCAL") }
        if location == .beaverton { #expect(snapshot.bestWindowText == nil) }
    }
}

@Test func climateCoverage() {
    let conditions = WeatherCondition.allCases
    #expect(Set(ClimateScene.daylightScenes.keys) == Set(conditions))
    let scenes = conditions.flatMap { condition in
        [true, false].map { ClimateScene.scene(for: condition, isDaylight: $0) }
    }
    #expect(Set(scenes) == Set(ClimateScene.allCases))
    #expect(ClimateScene.scene(for: nil, isDaylight: false) == .overcast)
    #expect(ClimateScene.scene(for: WeatherCode.unknown.condition, isDaylight: true) == .overcast)
    for condition in conditions {
        let day = ClimateScene.scene(for: condition, isDaylight: true)
        let night = ClimateScene.scene(for: condition, isDaylight: false)
        if condition == .clear || condition == .mostlyClear {
            #expect(day == .clear)
            #expect(night == .clearNight)
        } else {
            #expect(day == night)
        }
    }
}

@MainActor @Test func climateAssets() {
    for scene in ClimateScene.allCases {
        #expect(UIImage(named: scene.assetName) != nil)
    }
}

private actor PlanetWeatherStub: WeatherService {
    private var attempt = 0

    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        #expect(latitude == SavedLocation.fairbanks.latitude)
        #expect(longitude == SavedLocation.fairbanks.longitude)
        attempt += 1
        if attempt == 2 { throw WeatherServiceError.networkFailed }
        return attempt == 1 ? MockWeather.fairbanks : MockWeather.beaverton
    }
}

@MainActor @Test func planetLoadFailureAndRetry() async throws {
    let coordinator = AppCoordinator()
    let model = PlanetViewModel(location: .fairbanks, service: PlanetWeatherStub(), coordinator: coordinator)
    guard case .loading = model.state else { Issue.record("Expected loading"); return }
    #expect(!model.hasWeather)
    model.showDetails()
    #expect(coordinator.bottomSheet == nil)
    #expect(model.scene == .overcast)
    await model.load()
    guard case .loaded(let snapshot) = model.state else { Issue.record("Expected current weather"); return }
    #expect(snapshot.scene == .snow)
    #expect(model.hasWeather)
    model.showDetails()
    guard case .planetDetails(let presented)? = coordinator.bottomSheet else {
        Issue.record("Expected the observing sheet")
        return
    }
    #expect(presented === model)
    #expect(snapshot.temperature == MockWeather.fairbanks.current.temperature)
    #expect(snapshot.verdict == StargazingAssessment.evaluate(MockWeather.fairbanks).verdict)
    await model.load()
    guard case .loaded = model.state else { Issue.record("Expected last snapshot kept after refresh failure"); return }
    #expect(model.scene == .snow)
    #expect(coordinator.errorAlert == nil)
    await model.load()
    #expect(model.scene == .rain)
    #expect(presented.scene == .rain)
    presented.dismissDetails()
    #expect(coordinator.bottomSheet == nil)
}

private struct FailingPlanetWeather: WeatherService {
    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        throw WeatherServiceError.networkFailed
    }
}

@MainActor @Test func planetInitialFailureShowsRetry() async throws {
    let coordinator = AppCoordinator()
    let model = PlanetViewModel(location: .fairbanks, service: FailingPlanetWeather(), coordinator: coordinator)
    await model.load()
    guard case .failed = model.state else { Issue.record("Expected failure"); return }
    #expect(!model.hasWeather)
    #expect(model.scene == .overcast)
    #expect(coordinator.errorAlert?.retry != nil)
}

@MainActor @Test func planetUnknownCodeStillLoads() {
    let report = MockWeather.beaverton
    let snapshot = PlanetViewModel.Snapshot(report: report, condition: nil, isDaylight: true)
    #expect(snapshot.scene == .overcast)
    #expect(snapshot.condition == report.current.weatherCode.description.uppercased())
    let model = PlanetViewModel(location: .beaverton, service: nil, coordinator: AppCoordinator(),
                                initialState: .loaded(snapshot))
    #expect(model.hasWeather)
    #expect(model.scene == .overcast)
}

@Test func observingDetailsUseLocationTimeAndWindow() throws {
    let report = MockWeather.deathValley
    let details = PlanetDetails(report: report, assessment: .evaluate(report))
    #expect(details.hours.count == 24)
    #expect(details.hours.first?.forecast.time == report.current.time)
    #expect(details.visibilityMiles == details.hours.first.map { $0.forecast.visibility / 1609.344 })
    #expect(details.hours.last?.forecast.time == "2026-12-02T12:00")
    #expect(details.days.count == 7)
    #expect(details.sunrise != nil)
    #expect(details.sunset != nil)
    let window = try #require(details.window)
    #expect(window.hasPrefix(details.hours[5].label))
    #expect(details.windowSummary?.contains("0% clouds") == true)
}

@Test func observingDetailsHandlePoorAndMissingForecasts() {
    let report = MockWeather.beaverton
    let poor = PlanetDetails(report: report, assessment: .evaluate(report))
    #expect(poor.window == nil)
    #expect(poor.windowSummary == nil)
    let empty = WeatherReport(timezone: report.timezone, current: report.current, hourly: [], daily: [])
    let missing = PlanetDetails(report: empty, assessment: .evaluate(empty))
    #expect(missing.hours.isEmpty)
    #expect(missing.visibilityMiles == nil)
    #expect(missing.days.isEmpty)
    #expect(missing.sunrise == nil)
    #expect(missing.sunset == nil)
    #expect(missing.window == nil)
}
