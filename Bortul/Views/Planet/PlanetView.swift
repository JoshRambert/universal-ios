import SwiftUI
import WeatherKit

struct PlanetHostingView: View {
    @State private var viewModel: PlanetViewModel

    init(location: SavedLocation, service: any WeatherService, coordinator: AppCoordinator) {
        _viewModel = State(initialValue: PlanetViewModel(location: location, service: service, coordinator: coordinator))
    }

    var body: some View { PlanetView(viewModel: viewModel) }
}

struct PlanetView: View {
    @Bindable var viewModel: PlanetViewModel
    @ScaledMetric(relativeTo: .subheadline) private var inset: CGFloat = 26
    @ScaledMetric(relativeTo: .subheadline) private var spacing: CGFloat = 10
    @ScaledMetric(relativeTo: .subheadline) private var tracking: CGFloat = 1.6

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: spacing) {
                    Text(viewModel.location.name.uppercased())
                        .font(MissionTypography.title)
                    Spacer(minLength: spacing)
                    switch viewModel.state {
                    case .loading:
                        ProgressView { Text("Loading weather").font(MissionTypography.body) }.tint(.white)
                    case .failed:
                        Text("WEATHER UNAVAILABLE")
                    case .loaded(let snapshot):
                        Text(snapshot.condition)
                        Text("\(snapshot.temperature, specifier: "%.0f")°F")
                            .font(MissionTypography.planetTemperature)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        SkyStatusPanel(
                            verdict: snapshot.verdict,
                            score: snapshot.assessment.score,
                            telemetry: snapshot.assessment.telemetry,
                            window: snapshot.bestWindowText,
                            isSample: viewModel.isSample
                        )
                        .tracking(0)
                        .frame(maxWidth: .infinity)
                    }
                }
                .font(MissionTypography.location)
                .tracking(tracking)
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.8), radius: 3, y: 1)
                .padding(inset)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.hasWeather {
                Button(action: viewModel.showDetails) {
                    Label("Observing details", systemImage: "chevron.up")
                        .font(MissionTypography.compactCommand)
                        .foregroundStyle(.white)
                        .shadow(radius: 3)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .simultaneousGesture(DragGesture().onEnded { drag in
                    if drag.translation.height < -24,
                       -drag.translation.height > abs(drag.translation.width) {
                        viewModel.showDetails()
                    }
                })
            }
        }
        .background {
            PlanetBackground(scene: viewModel.scene, hasWeather: viewModel.hasWeather)
                .ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .task { await viewModel.observeWeather() }
    }
}

private struct PlanetBackground: View {
    let scene: ClimateScene
    let hasWeather: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var enlarged = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Image(scene.assetName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .id(scene)
                    .transition(.opacity)
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: scene)
            .blur(radius: hasWeather ? 0 : 9, opaque: true)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.32)
                .delay(scene == .overcast ? 0 : 0.6), value: hasWeather)
            .scaleEffect(reduceMotion || !enlarged ? 1 : 1.06)
            .onChange(of: reduceMotion, initial: true) { _, reduced in
                enlarged = false
                if !reduced {
                    withAnimation(.easeInOut(duration: 20).repeatForever(autoreverses: true)) {
                        enlarged = true
                    }
                }
            }
            .clipped()
        }
        .background(.black)
        .overlay {
            LinearGradient(colors: [.black.opacity(0.6), .clear, .clear, .black.opacity(0.6)],
                           startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
@MainActor
private func planetPreview(_ location: SavedLocation, _ condition: WeatherCondition, day: Bool = true) -> some View {
    let snapshot = PlanetViewModel.Snapshot(report: MockWeather.report(for: location) ?? MockWeather.beaverton,
                                            condition: condition, isDaylight: day)
    return PlanetView(viewModel: PlanetViewModel(location: location, service: nil,
                                                coordinator: AppCoordinator(), initialState: .loaded(snapshot)))
}

#Preview("Clear") { planetPreview(.deathValley, .clear) }
#Preview("Clear night") { planetPreview(.atacama, .mostlyClear, day: false) }
#Preview("Rain") { planetPreview(.beaverton, .rain) }
#Preview("Snow") { planetPreview(.fairbanks, .snow) }
#Preview("Dust and sand") { planetPreview(.deathValley, .blowingDust) }
#endif
