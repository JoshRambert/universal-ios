import SwiftUI

struct WeatherHostingView: View {
    @State private var viewModel: WeatherViewModel

    init(location: SavedLocation, service: (any WeatherService)?, coordinator: AppCoordinator) {
        _viewModel = State(initialValue: WeatherViewModel(location: location, service: service, coordinator: coordinator))
    }

    var body: some View { WeatherView(viewModel: viewModel) }
}

struct WeatherView: View {
    @Bindable var viewModel: WeatherViewModel

    var body: some View {
        VStack {
            Text(viewModel.location.name).font(MissionTypography.title)
            if let current = viewModel.report?.current {
                Text("\(current.temperature, specifier: "%.0f")°F").font(MissionTypography.temperature)
                Label(current.weatherCode.description, systemImage: current.weatherCode.symbolName)
                    .font(MissionTypography.location)
                if let assessment = viewModel.assessment {
                    SkyStatusPanel(
                        verdict: assessment.verdict,
                        score: assessment.score,
                        telemetry: assessment.telemetry,
                        window: viewModel.bestWindowText,
                        isSample: viewModel.isSample
                    )
                    .padding(.top)
                }
            } else {
                ProgressView { Text("Loading weather").font(MissionTypography.body) }
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .task { await viewModel.load() }
    }
}

#Preview("Offline") {
    WeatherView(viewModel: WeatherViewModel(location: .beaverton, service: nil, coordinator: AppCoordinator()))
}
