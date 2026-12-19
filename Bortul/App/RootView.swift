import SwiftUI
import SwiftData

struct RootView: View {
    @Namespace private var universe
    @Environment(\.modelContext) private var modelContext
    @AccessibilityFocusState private var focusedFault: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppCoordinator.self) private var coordinator
    @Environment(AppDependencies.self) private var dependencies
    @Environment(FoldabilityService.self) private var foldability
    @Environment(\.horizontalSizeClass) private var widthClass

    var body: some View {
        @Bindable var coordinator = coordinator
        Group {
            switch coordinator.route {
            case .homeView:
                NavigationStack(path: $coordinator.homePath) {
                    UniverseHostingView(coordinator: coordinator, namespace: universe,
                                        modelContext: modelContext, service: dependencies.weatherService)
                        .navigationDestination(for: HomeNavigation.self) { destination in
                            switch destination {
                            case .planet(let location):
                                if #available(iOS 18, *), !reduceMotion {
                                    planet(location)
                                        .navigationTransition(.zoom(sourceID: location.id, in: universe))
                                } else {
                                    planet(location)
                                }
                            }
                        }
                }
            }
        }
        .allowsHitTesting(coordinator.errorAlert == nil)
        .accessibilityHidden(coordinator.errorAlert != nil)
        .overlay { faultOverlay(coordinator.modal == nil ? coordinator.errorAlert : nil) }
        .fullScreenCover(item: $coordinator.modal) { modal in
            switch modal {
            case .weather:
                weather(.beaverton)
                    .allowsHitTesting(coordinator.errorAlert == nil)
                    .accessibilityHidden(coordinator.errorAlert != nil)
                    .interactiveDismissDisabled(coordinator.errorAlert != nil)
                    .overlay { faultOverlay(coordinator.errorAlert) }
            }
        }
        .sheet(item: $coordinator.bottomSheet) { route in
            switch route {
            case .planetDetails(let model):
                PlanetDetailsView(viewModel: model)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(.ultraThinMaterial)
                    .preferredColorScheme(.dark)
            }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            foldability.update(size: size, widthClass: widthClass)
        }
        .onChange(of: widthClass) { _, value in
            foldability.update(size: foldability.size, widthClass: value)
        }
        .buttonStyle(.mission)
        .font(MissionTypography.body)
    }

    private func faultOverlay(_ error: AppCoordinator.ErrorAlert?) -> some View {
        ZStack {
            if let error {
                Color.black.opacity(0.6).ignoresSafeArea()
                    .accessibilityHidden(true)
                    .transition(.opacity)
                let alert = MissionFaultAlert(error: error, onRetry: {
                    guard coordinator.errorAlert?.id == error.id, let retry = error.retry else { return }
                    coordinator.dismissErrorAlert()
                    Task { await retry() }
                }, onDismiss: {
                    guard coordinator.errorAlert?.id == error.id else { return }
                    coordinator.dismissErrorAlert()
                })
                GeometryReader { geometry in
                    ScrollView {
                        alert
                            .accessibilityFocused($focusedFault, equals: error.id)
                            .onAppear { focusedFault = error.id }
                            .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                .id(error.id)
                .transition(.asymmetric(
                    insertion: reduceMotion ? .opacity : .scale(scale: 0.96).combined(with: .opacity),
                    removal: .opacity
                ))
            }
        }
        .animation(.easeOut(duration: error == nil ? 0.12 : 0.18), value: error?.id)
    }

    private func planet(_ location: SavedLocation) -> some View {
        PlanetHostingView(location: location, service: dependencies.weatherService, coordinator: coordinator)
            .toolbar(.visible, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func weather(_ location: SavedLocation) -> some View {
        WeatherHostingView(location: location, service: dependencies.weatherService, coordinator: coordinator)
    }
}
