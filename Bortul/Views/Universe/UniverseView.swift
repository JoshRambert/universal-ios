import SwiftUI
import SwiftData

struct UniverseHostingView: View {
    @State private var viewModel: UniverseViewModel
    let namespace: Namespace.ID

    init(coordinator: AppCoordinator, namespace: Namespace.ID, modelContext: ModelContext, service: any WeatherService) {
        _viewModel = State(initialValue: UniverseViewModel(coordinator: coordinator, modelContext: modelContext, service: service))
        self.namespace = namespace
    }

    var body: some View {
        UniverseView(viewModel: viewModel, namespace: namespace)
    }
}

struct UniverseView: View {
    @Bindable var viewModel: UniverseViewModel
    let namespace: Namespace.ID
    @ScaledMetric(relativeTo: .caption2) private var routeInset: CGFloat = 16
    @ScaledMetric(relativeTo: .subheadline) private var labelLift: CGFloat = 28
    @ScaledMetric(relativeTo: .subheadline) private var starClearance: CGFloat = 56
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ScaledMetric(relativeTo: .subheadline) private var strideHeight: CGFloat = 166
    @ScaledMetric private var margin: CGFloat = 10
    @State private var bloom = false
    @State private var labels = false
    @State private var connected = false

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            if !viewModel.planets.isEmpty {
                                map(in: geometry.size)
                                    .onAppear {
                                        guard !revealed else { return }
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.8)) { revealed = true }
                                    }
                            }
                            Color.clear.frame(height: 1).id("map-end")
                        }
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                    .task(id: viewModel.insertedID) {
                        bloom = false
                        labels = false
                        connected = false
                        guard viewModel.insertedID != nil else { return }
                        await Task.yield()
                        guard !Task.isCancelled else { return }
                        proxy.scrollTo("map-end", anchor: .bottom)
                        if !reduceMotion { await reveal() }
                        if !Task.isCancelled { viewModel.finishReveal() }
                    }
                }
                Button("ADD LOCATION") { viewModel.begin() }
                    .buttonStyle(.mission)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.vertical, margin)
            }
        }
        .ignoresSafeArea(.keyboard)
        .allowsHitTesting(!viewModel.presenting)
        .accessibilityHidden(viewModel.presenting)
        .overlay { if viewModel.presenting { NewLocationAlert(viewModel: viewModel) } }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onDisappear {
            viewModel.finishReveal()
            viewModel.cancel()
        }
        .onAppear {
            if viewModel.planets.isEmpty { viewModel.load() }
        }
    }

    private func reveal() async {
        do {
            try await Task.sleep(for: .milliseconds(60))
            withAnimation(.easeInOut(duration: 1.5)) { bloom = true }
            try await Task.sleep(for: .milliseconds(1500))
            withAnimation(.easeInOut(duration: 0.8)) { labels = true }
            try await Task.sleep(for: .milliseconds(800))
            withAnimation(.easeInOut(duration: 1.6)) { connected = true }
            try await Task.sleep(for: .milliseconds(1600))
        } catch { return }
    }

    private func map(in viewport: CGSize) -> some View {
        let count = UniversePlanet.route.count
        let size = CGSize(width: viewport.width, height: max(viewport.height, strideHeight * 4.6))
        let extra = max(0, viewModel.planets.count - count)
        let centers = viewModel.planets.enumerated().map { index, planet in
            let point = planet.center(in: size)
            return index < count ? point : CGPoint(x: point.x, y: size.height + strideHeight * (CGFloat(index - count) + 0.55))
        }
        let height = extra == 0 ? size.height * 0.87 + routeInset * 2.5 : size.height + CGFloat(extra) * strideHeight
        return ZStack(alignment: .topLeading) {
            UniverseStarField(clearings: centers.prefix(count).map { CGPoint(x: $0.x, y: $0.y - labelLift) }, clearance: starClearance)
                .frame(width: size.width, height: size.height)
            if extra > 0 {
                UniverseStarField(clearings: centers.dropFirst(count).map { CGPoint(x: $0.x, y: $0.y - size.height - labelLift) },
                                  clearance: starClearance)
                    .frame(width: size.width, height: height - size.height)
                    .offset(y: size.height)
            }
            route(Array(centers.prefix(count)), visible: revealed)
            ForEach(Array(viewModel.planets.enumerated()), id: \.element.id) { index, planet in
                let inserting = viewModel.insertedID == planet.id && !reduceMotion
                if index >= count, let origin = UniversePlanet.nearest(to: centers[index], among: centers[..<index]) {
                    route([origin, centers[index]], visible: !inserting || connected)
                }
                PlanetMarker(planet: planet, size: size, namespace: namespace,
                             blooming: inserting && !bloom, showLabels: !inserting || labels) {
                    Task { await viewModel.select(planet) }
                }
                .opacity(index >= count || revealed ? 1 : 0)
                .scaleEffect(index >= count || revealed ? 1 : 0.6)
                .animation(reduceMotion || index >= count ? nil : .easeOut(duration: 0.9).delay(0.25 * Double(index)), value: revealed)
                .position(centers[index])
                .zIndex(1)
            }
        }
        .frame(width: size.width, height: height, alignment: .topLeading)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func route(_ centers: [CGPoint], visible: Bool) -> some View {
        UniverseRoute(points: centers, inset: routeInset)
            .trim(from: 0, to: visible ? 1 : 0)
            .stroke(.white.opacity(0.11), lineWidth: 0.75)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct UniverseRoute: Shape {
    let points: [CGPoint]
    let inset: CGFloat

    func path(in rect: CGRect) -> Path {
        Path { path in
            for (start, end) in zip(points, points.dropFirst()) {
                let length = hypot(end.x - start.x, end.y - start.y)
                guard length > inset * 2 else { continue }
                let unit = CGPoint(x: (end.x - start.x) / length, y: (end.y - start.y) / length)
                path.move(to: CGPoint(x: start.x + unit.x * inset, y: start.y + unit.y * inset))
                path.addLine(to: CGPoint(x: end.x - unit.x * inset, y: end.y - unit.y * inset))
            }
        }
    }
}

#Preview("Universe") {
    @Previewable @Namespace var universe
    UniverseView(viewModel: UniverseViewModel.preview(), namespace: universe)
}

#Preview("Universe • Larger Text") {
    @Previewable @Namespace var universe
    UniverseView(viewModel: UniverseViewModel.preview(), namespace: universe)
        .dynamicTypeSize(.accessibility1)
}

private extension UniverseViewModel {
    static let previewContainer = try! ModelContainer(for: SavedLocationEntity.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))

    static func preview() -> UniverseViewModel {
        return UniverseViewModel(coordinator: AppCoordinator(), modelContext: previewContainer.mainContext,
                                 service: OpenMeteoService(), allowTemporaryStore: true)
    }
}
