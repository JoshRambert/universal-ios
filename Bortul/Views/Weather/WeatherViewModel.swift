import Foundation
import Observation

@MainActor @Observable final class WeatherViewModel {
    let location: SavedLocation
    private let service: (any WeatherService)?
    private let coordinator: AppCoordinator
    private(set) var report: WeatherReport?
    private(set) var isSample = false
    private(set) var assessment: StargazingAssessment?

    var bestWindowText: String? {
        guard let report else { return nil }
        return assessment?.windowText(in: report.timezone)
    }

    init(location: SavedLocation, service: (any WeatherService)?, coordinator: AppCoordinator) {
        self.location = location
        self.service = service
        self.coordinator = coordinator
    }

    private func display(_ forecast: WeatherReport, sample: Bool) {
        report = forecast
        isSample = sample
        assessment = StargazingAssessment.evaluate(forecast)
    }

    func load() async {
        guard let service else {
            if let sample = MockWeather.report(for: location) {
                display(sample, sample: true)
            }
            return
        }
        do {
            let live = try await WeatherReport.fetch(for: location, using: service)
            guard !Task.isCancelled else { return }
            display(live, sample: false)
        } catch {
            guard !Task.isCancelled else { return }
            if let sample = MockWeather.report(for: location) {
                display(sample, sample: true)
            } else {
                coordinator.presentErrorAlert("Weather is unavailable.") { [weak self] in
                    await self?.load()
                }
            }
        }
    }
}
