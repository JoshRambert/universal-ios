import Foundation
import Observation
import WeatherKit

@MainActor @Observable final class PlanetViewModel {
    struct Snapshot {
        let scene: ClimateScene
        let condition: String
        let temperature: Double
        let assessment: StargazingAssessment
        var verdict: StargazingAssessment.Verdict { assessment.verdict }
        let bestWindowText: String?
        let details: PlanetDetails

        init(report: WeatherReport, condition: WeatherCondition?, isDaylight: Bool) {
            scene = .scene(for: condition, isDaylight: isDaylight)
            self.condition = (condition?.description ?? report.current.weatherCode.description).uppercased()
            temperature = report.current.temperature
            assessment = StargazingAssessment.evaluate(report)
            bestWindowText = assessment.windowText(in: report.timezone)
            details = PlanetDetails(report: report, assessment: assessment)
        }
    }

    enum State {
        case loading
        case loaded(Snapshot)
        case failed
    }

    let location: SavedLocation
    private let service: (any WeatherService)?
    private let coordinator: AppCoordinator
    private(set) var state: State
    var isSample: Bool { service == nil }

    var hasWeather: Bool {
        if case .loaded = state { return true }
        return false
    }

    func showDetails() {
        guard hasWeather else { return }
        coordinator.presentPlanetDetails(self)
    }

    func dismissDetails() { coordinator.dismissBottomSheet() }

    var scene: ClimateScene {
        if case .loaded(let snapshot) = state { return snapshot.scene }
        return .overcast
    }

    init(location: SavedLocation, service: (any WeatherService)?, coordinator: AppCoordinator,
         initialState: State = .loading) {
        self.location = location
        self.service = service
        self.coordinator = coordinator
        state = initialState
    }

    func observeWeather() async {
        guard service != nil else { return }
        while !Task.isCancelled {
            await load()
            do { try await Task.sleep(for: .seconds(900)) } catch { return }
            if case .failed = state { return }
        }
    }

    func load() async {
        guard let service else { return }
        if case .failed = state { state = .loading }
        do {
            let report = try await WeatherReport.fetch(for: location, using: service)
            guard !Task.isCancelled else { return }
            state = .loaded(Snapshot(report: report, condition: report.current.weatherCode.condition,
                                     isDaylight: report.current.isDay))
        } catch {
            guard !Task.isCancelled else { return }
            if case .loaded = state { return }
            state = .failed
            coordinator.presentErrorAlert("Weather is unavailable.") { [weak self] in
                await self?.load()
            }
        }
    }
}
