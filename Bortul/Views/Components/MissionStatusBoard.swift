import SwiftUI

struct MissionStatusBoard: View {
    let status: MissionStatus
    var nominalLabel = "GO"

    @ScaledMetric(relativeTo: .caption2) private var labelTracking: CGFloat = 1.6
    @ScaledMetric(relativeTo: .caption2) private var boardPadding: CGFloat = 5
    @ScaledMetric(relativeTo: .caption2) private var cellSpacing: CGFloat = 4
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: cellSpacing))
            : AnyLayout(HStackLayout(spacing: cellSpacing))
        layout {
            ForEach(MissionStatus.allCases, id: \.self) { cell in
                let lit = cell == status
                Text(cell == .go ? nominalLabel : cell.label)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .font(.caption2.monospaced().weight(.bold))
                    .tracking(labelTracking)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, boardPadding)
                    .foregroundStyle(lit ? Color.black : MissionPalette.ink.opacity(0.35))
                    .background(lit ? cell.tint : Color.clear)
                    .overlay(Rectangle().stroke(lit ? cell.tint : MissionPalette.hairline, lineWidth: 1))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Custom status glyph: reticle ring + status mark (lit core, hold bars, or scrub cross).
struct StatusLamp: View {
    let status: MissionStatus

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let tint = status.tint
            ZStack {
                Circle().fill(tint.opacity(0.18)).blur(radius: side * 0.12)
                Reticle().stroke(tint.opacity(0.9), lineWidth: max(1, side * 0.04))
                switch status {
                case .go:
                    Circle().fill(tint).padding(side * 0.3)
                        .shadow(color: tint, radius: side * 0.12)
                case .hold:
                    HStack(spacing: side * 0.1) {
                        Rectangle().fill(tint)
                        Rectangle().fill(tint)
                    }
                    .frame(width: side * 0.3, height: side * 0.34)
                case .scrub:
                    ScrubCross().stroke(tint, style: StrokeStyle(lineWidth: side * 0.08, lineCap: .square))
                        .padding(side * 0.33)
                }
            }
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct Reticle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let inset = rect.insetBy(dx: rect.width * 0.12, dy: rect.height * 0.12)
        path.addEllipse(in: inset)
        let tick = rect.width * 0.12
        path.move(to: CGPoint(x: rect.midX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + tick))
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY)); path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - tick))
        path.move(to: CGPoint(x: rect.minX, y: rect.midY)); path.addLine(to: CGPoint(x: rect.minX + tick, y: rect.midY))
        path.move(to: CGPoint(x: rect.maxX, y: rect.midY)); path.addLine(to: CGPoint(x: rect.maxX - tick, y: rect.midY))
        return path
    }
}

struct ScrubCross: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        return path
    }
}

struct CornerBrackets: Shape {
    let length: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let corners: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: rect.minX, y: rect.minY), 1, 1), (CGPoint(x: rect.maxX, y: rect.minY), -1, 1),
            (CGPoint(x: rect.minX, y: rect.maxY), 1, -1), (CGPoint(x: rect.maxX, y: rect.maxY), -1, -1),
        ]
        for (point, horizontal, vertical) in corners {
            path.move(to: CGPoint(x: point.x + horizontal * length, y: point.y))
            path.addLine(to: point)
            path.addLine(to: CGPoint(x: point.x, y: point.y + vertical * length))
        }
        return path
    }
}
