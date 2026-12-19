import SwiftUI

extension AppCoordinator.ErrorAlert {
    var status: MissionStatus {
        retry == nil ? .scrub : .hold
    }
}

struct MissionFaultAlert: View {
    private enum Presentation {
        case fault(AppCoordinator.ErrorAlert, retry: () -> Void, dismiss: () -> Void)
        case observation(heading: String, status: MissionStatus, callout: String, tagline: String)
    }

    private let presentation: Presentation

    init(error: AppCoordinator.ErrorAlert, onRetry: @escaping () -> Void, onDismiss: @escaping () -> Void) {
        presentation = .fault(error, retry: onRetry, dismiss: onDismiss)
    }

    init(heading: String, status: MissionStatus, callout: String, tagline: String) {
        presentation = .observation(heading: heading, status: status, callout: callout, tagline: tagline)
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appearedAt = Date.now
    @State private var hasAppeared = false

    @ScaledMetric private var panelPadding: CGFloat = 14
    @ScaledMetric private var rowSpacing: CGFloat = 10
    @ScaledMetric private var actionHeight: CGFloat = 48
    @ScaledMetric(relativeTo: .caption2) private var labelTracking: CGFloat = 1.6
    @ScaledMetric(relativeTo: .caption2) private var bracketLength: CGFloat = 12
    @ScaledMetric(relativeTo: .caption2) private var dotSize: CGFloat = 6
    @ScaledMetric(relativeTo: .caption2) private var dotSpacing: CGFloat = 4
    @ScaledMetric(relativeTo: .title2) private var lampSize: CGFloat = 44
    @ScaledMetric(relativeTo: .title2) private var calloutTracking: CGFloat = 1.4
    @ScaledMetric(relativeTo: .footnote) private var taglineSpacing: CGFloat = 2

    private static let maxPanelWidth: CGFloat = 360

    private var status: MissionStatus {
        switch presentation {
        case .fault(let error, _, _): error.status
        case .observation(_, let status, _, _): status
        }
    }
    private var isHold: Bool { status == .hold }
    private var callout: String {
        switch presentation {
        case .fault: isHold ? "Anomaly detected" : "Mission scrubbed"
        case .observation(_, _, let callout, _): callout
        }
    }

    private var tagline: String {
        switch presentation {
        case .fault: isHold ? "Signal lost. Standing by to reacquire." : "Unrecoverable fault. Returning to safe mode."
        case .observation(_, _, _, let tagline): tagline
        }
    }

    private var title: String {
        let heading = switch presentation {
        case .fault: "FAULT DETECTED"
        case .observation(let heading, _, _, _): heading
        }
        return heading + (dynamicTypeSize.isAccessibilitySize ? "\n" : " ") + "// TONIGHT"
    }
    private var stacked: Bool { dynamicTypeSize >= .xxLarge }
    private var rowLayout: AnyLayout {
        stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: rowSpacing))
                : AnyLayout(HStackLayout(spacing: rowSpacing))
    }

    private var timestamp: String {
        appearedAt.formatted(.verbatim(
            "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits)",
            timeZone: .current, calendar: .current
        )) + " LOCAL"
    }

    var body: some View {
        switch presentation {
        case .observation(let heading, _, let callout, let tagline):
            panel
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(heading.capitalized) tonight. \(callout). \(tagline)")
                .onAppear { hasAppeared = true }
        case .fault(let error, let retry, let dismiss):
            modal(error: error, onRetry: retry, onDismiss: dismiss)
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: rowSpacing) {
            header
            divider
            mainReadout
            switch presentation {
            case .observation:
                MissionStatusBoard(status: status)
            case .fault(let error, let retry, let dismiss):
                MissionStatusBoard(status: status, nominalLabel: "NOMINAL")
                divider
                readout("TELEMETRY", error.message.uppercased())
                readout("TIMESTAMP", timestamp)
                actions(onRetry: retry, onDismiss: dismiss)
            }
        }
        .padding(panelPadding)
        .frame(maxWidth: Self.maxPanelWidth, alignment: .leading)
        .missionPanel(bracket: bracketLength)
    }

    private func modal(error: AppCoordinator.ErrorAlert, onRetry: @escaping () -> Void,
                       onDismiss: @escaping () -> Void) -> some View {
        panel
        .padding(rowSpacing)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(status.label.capitalized). \(callout). \(error.message)")
        .accessibilityAddTraits([.isModal, .isButton])
        .accessibilityAction { isHold ? onRetry() : onDismiss() }
        .accessibilityActions {
            if isHold {
                Button("Retry", action: onRetry)
                Button("Stand down", action: onDismiss)
            } else {
                Button("Acknowledge", action: onDismiss)
            }
        }
        .accessibilityAction(.escape, onDismiss)
        .sensoryFeedback(isHold ? .warning : .error, trigger: hasAppeared)
        .onAppear {
            appearedAt = .now
            hasAppeared = true
        }
    }

    private var divider: some View {
        Rectangle().fill(MissionPalette.hairline).frame(height: 1)
    }

    private var header: some View {
        rowLayout {
            Text(title)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: dotSpacing) {
                Circle().fill(status.tint).frame(width: dotSize, height: dotSize)
                Text(status.label)
            }
            .fixedSize()
        }
        .font(.caption2.monospaced().weight(.semibold))
        .tracking(labelTracking)
        .foregroundStyle(MissionPalette.ink.opacity(0.6))
    }

    private var mainReadout: some View {
        let reduceMotion = reduceMotion
        return rowLayout {
            StatusLamp(status: status)
                .frame(width: lampSize, height: lampSize)
                .keyframeAnimator(initialValue: 1.0, trigger: hasAppeared) { lamp, opacity in
                    lamp.opacity(reduceMotion ? 1 : opacity)
                } keyframes: { _ in
                    LinearKeyframe(0.6, duration: 0.09)
                    LinearKeyframe(1, duration: 0.09)
                }
            VStack(alignment: .leading, spacing: taglineSpacing) {
                Text(callout.uppercased())
                    .font(.title2.monospaced().weight(.heavy))
                    .tracking(calloutTracking)
                    .foregroundStyle(status.tint)
                    .fixedSize(horizontal: false, vertical: true)
                Text(tagline)
                    .font(.footnote)
                    .foregroundStyle(MissionPalette.ink.opacity(0.85))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func readout(_ label: String, _ value: String) -> some View {
        rowLayout {
            Text(label)
                .foregroundStyle(MissionPalette.ink.opacity(0.5))
                .frame(width: stacked ? nil : lampSize * 2.2, alignment: .leading)
            Text(value)
                .foregroundStyle(MissionPalette.ink.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption2.monospaced())
        .tracking(labelTracking * (dynamicTypeSize.isAccessibilitySize ? 0.15 : 0.6))
    }

    private func actions(onRetry: @escaping () -> Void, onDismiss: @escaping () -> Void) -> some View {
        rowLayout {
            Button(action: isHold ? onRetry : onDismiss) {
                Text(isHold ? "RETRY" : "ACKNOWLEDGE")
                    .lineLimit(2)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.mission)
            if isHold {
                Button(action: onDismiss) {
                    Text("STAND DOWN")
                        .font(.body.monospaced().weight(.semibold))
                        .tracking(labelTracking)
                        .foregroundStyle(MissionPalette.ink)
                        .frame(maxWidth: .infinity, minHeight: actionHeight)
                        .contentShape(Rectangle())
                        .overlay(Rectangle().strokeBorder(MissionPalette.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

#Preview("Fault alert – HOLD") {
    MissionFaultAlert(error: .init(message: "Weather is unavailable.", retry: {}),
                      onRetry: {}, onDismiss: {})
        .preferredColorScheme(.dark)
}

#Preview("Fault alert – SCRUB") {
    MissionFaultAlert(error: .init(message: "Weather is unavailable.", retry: nil),
                      onRetry: {}, onDismiss: {})
        .preferredColorScheme(.dark)
}
