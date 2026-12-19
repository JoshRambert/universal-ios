import SwiftUI

struct NewLocationAlert: View {
    @Bindable var viewModel: UniverseViewModel
    private enum Field { case name, latitude, longitude }
    @FocusState private var focus: Field?
    @AccessibilityFocusState private var errorFocused: Bool
    @ScaledMetric private var padding: CGFloat = 16
    @ScaledMetric private var gap: CGFloat = 12
    @ScaledMetric private var height: CGFloat = 46
    @ScaledMetric(relativeTo: .caption2) private var tracking: CGFloat = 1.4
    @ScaledMetric(relativeTo: .caption2) private var bracket: CGFloat = 12
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea().accessibilityHidden(true)
            GeometryReader { bounds in
                ScrollView {
                    panel.frame(maxWidth: .infinity, minHeight: bounds.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { viewModel.cancel() }
        .task(id: viewModel.pending) {
            if let request = viewModel.pending { await viewModel.acquire(request) }
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: gap) {
            Text("MISSION CONTROL // NEW LOCATION")
                .font(MissionTypography.telemetry)
                .tracking(tracking)
                .accessibilityAddTraits(.isHeader)
            divider
            field("Name", $viewModel.draft.name, .name, viewModel.draft.nameError)
            field("Latitude", $viewModel.draft.latitude, .latitude,
                  viewModel.draft.latitudeError)
            field("Longitude", $viewModel.draft.longitude, .longitude,
                  viewModel.draft.longitudeError)
            Text("Enter decimal degrees. Use negative values for south and west.")
                .foregroundStyle(MissionPalette.ink.opacity(0.78))
            if let failure = viewModel.failure {
                Text(failure).foregroundStyle(MissionPalette.scrub)
                    .accessibilityFocused($errorFocused)
                    .onAppear { errorFocused = true }
            }
            divider
            actions
        }
        .font(MissionTypography.detail)
        .foregroundStyle(MissionPalette.ink)
        .tint(MissionPalette.go)
        .padding(padding)
        .frame(maxWidth: 380)
        .missionPanel(bracket: bracket)
        .padding(gap)
        .environment(\.colorScheme, .dark)
    }

    private var divider: some View {
        Rectangle().fill(MissionPalette.hairline).frame(height: 1)
    }

    private func field(_ label: String, _ text: Binding<String>, _ field: Field, _ error: String?) -> some View {
        let message = viewModel.attempted ? error : nil
        return VStack(alignment: .leading, spacing: gap / 3) {
            Text(label).font(MissionTypography.fieldName).accessibilityHidden(true)
            TextField("", text: text)
                .font(field == .name ? MissionTypography.location : MissionTypography.coordinateInput)
                .padding(.horizontal, gap)
                .frame(minHeight: max(44, height))
                .background(.black.opacity(0.42))
                .overlay(Rectangle().strokeBorder(focus == field ? MissionPalette.go : MissionPalette.hairline))
                .focused($focus, equals: field)
                .keyboardType(field == .name ? .default : .numbersAndPunctuation)
                .autocorrectionDisabled()
                .submitLabel(field == .longitude ? .done : .next)
                .onSubmit {
                    switch field {
                    case .name: focus = .latitude
                    case .latitude: focus = .longitude
                    case .longitude: submit()
                    }
                }
                .disabled(viewModel.pending != nil)
                .accessibilityLabel(label)
                .accessibilityHint(message ?? "")
            if let message { Text(message).foregroundStyle(MissionPalette.scrub) }
        }
    }

    private func submit() {
        focus = nil
        viewModel.submit()
        if viewModel.draft.trimmed.isEmpty { focus = .name }
        else if viewModel.draft.north == nil { focus = .latitude }
        else if viewModel.draft.east == nil { focus = .longitude }
    }

    private var actions: some View {
        let waiting = viewModel.pending != nil
        let layout = typeSize >= .xxLarge || waiting
            ? AnyLayout(VStackLayout(spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
        return layout {
            Button("STAND DOWN") { viewModel.cancel() }
                .keyboardShortcut(.cancelAction)
                .frame(maxWidth: .infinity, minHeight: max(44, height))
                .overlay(Rectangle().strokeBorder(MissionPalette.hairline))
            Button(action: submit) {
                Text(waiting ? "ACQUIRING SIGNAL" : "PLOT LOCATION")
                    .frame(maxWidth: .infinity, minHeight: max(44, height))
                    .background(waiting ? MissionPalette.hold : MissionPalette.commit)
                    .foregroundStyle(.black)
            }
            .disabled(waiting)
        }
        .buttonStyle(.plain)
        .font(MissionTypography.compactCommand)
        .multilineTextAlignment(.center)
    }
}
