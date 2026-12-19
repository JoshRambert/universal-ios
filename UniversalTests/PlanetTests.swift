import Testing
import UIKit
import enum WeatherKit.WeatherCondition
@testable import Universal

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
    #expect(model.scene == .overcast)
    await model.load()
    guard case .loaded(let snapshot) = model.state else { Issue.record("Expected current weather"); return }
    #expect(snapshot.scene == .snow)
    #expect(snapshot.temperature == MockWeather.fairbanks.current.temperature)
    #expect(snapshot.verdict == StargazingAssessment.evaluate(MockWeather.fairbanks).verdict)
    await model.load()
    guard case .loaded = model.state else { Issue.record("Expected last snapshot kept after refresh failure"); return }
    #expect(model.scene == .snow)
    #expect(coordinator.errorAlert == nil)
    await model.load()
    #expect(model.scene == .rain)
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
    #expect(model.scene == .overcast)
    #expect(coordinator.errorAlert?.retry != nil)
}

@MainActor @Test func planetUnknownCodeStillLoads() {
    let report = MockWeather.beaverton
    let snapshot = PlanetViewModel.Snapshot(report: report, condition: nil, isDaylight: true)
    #expect(snapshot.scene == .overcast)
    #expect(snapshot.condition == report.current.weatherCode.description.uppercased())
}
