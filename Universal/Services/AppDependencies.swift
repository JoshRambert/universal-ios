import Observation

@MainActor @Observable final class AppDependencies {
    let weatherService: any WeatherService

    init(weatherService: any WeatherService = OpenMeteoService()) {
        self.weatherService = weatherService
    }
}
