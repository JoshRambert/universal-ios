import SwiftUI

struct SkyStatusPanel: View {
    let verdict: StargazingAssessment.Verdict
    let score: Int
    let telemetry: String
    let window: String?
    let isSample: Bool

    @ScaledMetric(relativeTo: .caption2) private var labelTracking: CGFloat = 1.6
    @ScaledMetric(relativeTo: .title2) private var calloutTracking: CGFloat = 1.4
    @ScaledMetric(relativeTo: .title2) private var lampSize: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var panelPadding: CGFloat = 14
    @ScaledMetric(relativeTo: .body) private var rowSpacing: CGFloat = 10
    @ScaledMetric(relativeTo: .caption2) private var bracketLength: CGFloat = 12
    @ScaledMetric(relativeTo: .caption2) private var meterHeight: CGFloat = 6
    @ScaledMetric(relativeTo: .footnote) private var taglineSpacing: CGFloat = 2
    @ScaledMetric(relativeTo: .caption2) private var dotSpacing: CGFloat = 4
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: rowSpacing))
            : AnyLayout(HStackLayout(spacing: rowSpacing))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: rowSpacing) {
            header
            Rectangle().fill(MissionPalette.hairline).frame(height: 1)
            rowLayout {
                StatusLamp(status: verdict.status)
                    .frame(width: lampSize, height: lampSize)
                VStack(alignment: .leading, spacing: taglineSpacing) {
                    Text(verdict.callout)
                        .font(.title2.monospaced().weight(.heavy))
                        .tracking(calloutTracking)
                        .foregroundStyle(verdict.tint)
                        .lineLimit(2)
                    Text(verdict.tagline)
                        .font(.footnote)
                        .foregroundStyle(MissionPalette.ink.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            MissionStatusBoard(status: verdict.status)
            Rectangle().fill(MissionPalette.hairline).frame(height: 1)
            readout("SKY QUALITY") {
                HStack(spacing: rowSpacing) {
                    SignalMeter(score: score, tint: verdict.tint, track: MissionPalette.hairline)
                        .frame(height: meterHeight)
                    Text("\(score)/100").foregroundStyle(MissionPalette.ink)
                }
            }
            readout("TELEMETRY") { Text(telemetry.uppercased()).foregroundStyle(MissionPalette.ink.opacity(0.85)) }
            if let window {
                readout("WINDOW") { Text(window).foregroundStyle(MissionPalette.ink) }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(panelPadding)
        .background(MissionPalette.panel, in: Rectangle())
        .overlay(Rectangle().stroke(MissionPalette.hairline, lineWidth: 1))
        .overlay(CornerBrackets(length: bracketLength).stroke(MissionPalette.ink.opacity(0.7), lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }

    private var header: some View {
        rowLayout {
            Text("SKY STATUS // TONIGHT")
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: dotSpacing) {
                Circle().fill(isSample ? Color.secondary : verdict.tint).frame(width: meterHeight, height: meterHeight)
                Text(isSample ? "SAMPLE FEED" : "LIVE FEED")
            }
            .fixedSize()
        }
        .font(.caption2.monospaced().weight(.semibold))
        .tracking(labelTracking)
        .foregroundStyle(MissionPalette.ink.opacity(0.6))
    }

    private func readout(_ label: String, @ViewBuilder value: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: rowSpacing))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: rowSpacing))
        return layout {
            Text(label)
                .foregroundStyle(MissionPalette.ink.opacity(0.5))
                .fixedSize()
            value()
        }
        .font(.caption2.monospaced())
        .tracking(labelTracking * 0.6)
    }
}

/// Ten-segment bar like a launch-console level indicator.
struct SignalMeter: View {
    let score: Int
    let tint: Color
    let track: Color

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<10, id: \.self) { index in
                Rectangle().fill(index < Int((Double(score) / 10).rounded()) ? tint : track)
            }
        }
        .accessibilityHidden(true)
    }
}
