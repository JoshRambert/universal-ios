import SwiftUI

struct MissionButtonStyle: ButtonStyle {
    enum Role {
        case primary, commit, abort

        var fill: Color {
            switch self {
            case .primary: MissionPalette.panel
            case .commit: MissionPalette.commit
            case .abort: MissionPalette.abort
            }
        }
    }

    let role: Role

    init(role: Role = .primary) {
        self.role = role
    }

    func makeBody(configuration: Configuration) -> some View {
        MissionButtonFace(configuration: configuration, role: role)
    }
}

extension ButtonStyle where Self == MissionButtonStyle {
    static var mission: Self { Self() }
    static func mission(_ role: MissionButtonStyle.Role) -> Self { Self(role: role) }
}

private struct MissionButtonFace: View {
    let configuration: ButtonStyleConfiguration
    let role: MissionButtonStyle.Role

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric private var tracking: CGFloat = 1.6
    @ScaledMetric private var verticalPadding: CGFloat = 14
    @ScaledMetric private var horizontalPadding: CGFloat = 24
    @ScaledMetric private var minimumTarget: CGFloat = 44
    @ScaledMetric private var travel: CGFloat = 10
    @ScaledMetric private var borderWidth: CGFloat = 2
    @ScaledMetric private var focusWidth: CGFloat = 1
    @ScaledMetric private var focusInset: CGFloat = 3

    var body: some View {
        let pressed = isEnabled && configuration.isPressed
        let displacement = pressed ? travel : 0
        let ink = MissionPalette.ink.opacity(isEnabled ? 1 : 0.35)
        let foreground = isEnabled && role != .primary ? Color.black : ink
        let target = max(44, minimumTarget)

        configuration.label
            .font(.body.monospaced().weight(.heavy))
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(foreground)
            .multilineTextAlignment(.center)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .frame(minWidth: target, minHeight: target)
            .background(isEnabled ? role.fill : MissionPalette.panel)
            .overlay {
                if role == .primary || !isEnabled {
                    Rectangle().strokeBorder(ink, lineWidth: borderWidth)
                }
                if isFocused && isEnabled {
                    Rectangle().inset(by: focusInset).strokeBorder(MissionPalette.ink, lineWidth: focusWidth)
                }
            }
            .offset(x: displacement, y: displacement)
            .background {
                if isEnabled {
                    Rectangle()
                        .fill(MissionPalette.ink.opacity(0.15))
                        .offset(x: travel, y: travel)
                }
            }
            .padding([.trailing, .bottom], travel)
            .animation(reduceMotion ? nil : .linear(duration: 0.08), value: pressed)
            .contentShape(Rectangle())
            .allowsHitTesting(isEnabled)
            .sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, newValue in newValue }
    }
}

#if DEBUG
struct MissionButtonPreview: View {
    @ScaledMetric private var spacing: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            MissionButtonRow().dynamicTypeSize(.large)
            MissionButtonRow().dynamicTypeSize(.accessibility3)
        }
        .fixedSize()
        .padding(spacing)
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}

private struct MissionButtonRow: View {
    @ScaledMetric private var spacing: CGFloat = 22

    var body: some View {
        HStack(spacing: spacing) {
            Button("Add node") {}
            Button("Execute burn") {}.buttonStyle(.mission(.commit))
            Button("Abort") {}.buttonStyle(.mission(.abort))
            Button("Retry") {}.disabled(true)
        }
        .buttonStyle(.mission)
    }
}

#Preview("Mission buttons") {
    ScrollView([.horizontal, .vertical]) {
        MissionButtonPreview()
    }
}
#endif
