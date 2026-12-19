import SwiftUI

struct PlanetMarker: View {
    let planet: UniversePlanet
    let size: CGSize
    let namespace: Namespace.ID
    var blooming = false
    var showLabels = true
    let select: () -> Void
    @ScaledMetric(relativeTo: .caption2) private var diameter: CGFloat = 12
    @ScaledMetric(relativeTo: .caption2) private var target: CGFloat = 48
    @ScaledMetric(relativeTo: .caption2) private var gap: CGFloat = 10
    @ScaledMetric(relativeTo: .caption2) private var spacing: CGFloat = 3
    @ScaledMetric(relativeTo: .subheadline) private var tracking: CGFloat = 1.6
    @ScaledMetric(relativeTo: .caption2) private var coordinateTracking: CGFloat = 0.4
    @ScaledMetric(relativeTo: .caption2) private var ring: CGFloat = 26
    @State private var selections = 0

    var body: some View {
        let radius = min(14, max(10, diameter)) / 2
        let labelOffset = radius + gap
        let width = 2 * size.width * min(planet.position.x, 1 - planet.position.x)
        Button {
            selections += 1
            select()
        } label: {
            PlanetCore(color: planet.color, diameter: radius * 2)
                .overlay(Circle().fill(.white).opacity(blooming ? 1 : 0))
                .scaleEffect(blooming ? 0.18 : 1)
                .background {
                    Circle()
                        .stroke(planet.color.opacity(0.28), lineWidth: 0.5)
                        .frame(width: ring, height: ring)
                        .opacity(blooming ? 0 : 1)
                }
                .frame(width: max(44, target), height: max(44, target))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: selections)
        .modifier(PlanetZoomSource(id: planet.id, namespace: namespace))
        .background {
            PlanetGlow(color: planet.color, diameter: radius * 2,
                       duration: planet.duration, phase: planet.pulsePhase)
                .scaleEffect(blooming ? 0.02 : 1)
                .overlay {
                    Circle().fill(RadialGradient(colors: [.white, planet.color.opacity(0.7), .clear],
                                                 center: .center, startRadius: 0, endRadius: radius * 12))
                        .frame(width: radius * 24, height: radius * 24)
                        .scaleEffect(blooming ? 0.02 : 1.6)
                        .opacity(blooming ? 1 : 0)
                        .blur(radius: radius)
                }
                .accessibilityHidden(true)
        }
        .overlay {
            VStack(spacing: spacing) {
                Text(planet.location.name.uppercased())
                    .lineLimit(planet.location.order == nil ? nil : 2)
                    .font(MissionTypography.location)
                    .tracking(tracking)
                    .foregroundStyle(.white.opacity(0.95))
                Text(planet.coordinates)
                    .font(MissionTypography.telemetry)
                    .tracking(coordinateTracking)
                    .foregroundStyle(.white.opacity(0.55))
            }
            .multilineTextAlignment(.center)
            .opacity(showLabels ? 1 : 0)
            .frame(width: max(0, width - gap * 2))
            .fixedSize(horizontal: false, vertical: true)
            .alignmentGuide(VerticalAlignment.center) { $0[.bottom] + labelOffset }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityLabel(planet.location.name)
        .accessibilityValue(planet.coordinates)
    }
}

struct PlanetCore: View {
    let color: Color
    let diameter: CGFloat

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [.white, .white.opacity(0.92), color, color.opacity(0.85)],
                                 center: .center, startRadius: 0, endRadius: diameter * 0.55))
            .frame(width: diameter, height: diameter)
            .shadow(color: color.opacity(0.9), radius: diameter * 0.35)
    }
}

struct PlanetGlow: View {
    let color: Color
    let diameter: CGFloat
    let duration: Double
    var phase: Double = 0
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSince(start)
            let pulse = reduceMotion ? 0 : sin(time * .pi / duration + phase)
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [color.opacity(0.42), color.opacity(0.12), .clear],
                                         center: .center, startRadius: 0, endRadius: diameter * 3.2))
                    .frame(width: diameter * 6.4, height: diameter * 6.4)
                    .scaleEffect(1 + 0.15 * pulse)
                    .opacity(reduceMotion ? 0.78 : 0.70 + 0.30 * pulse)
                Circle()
                    .fill(color.opacity(0.55 + 0.13 * pulse))
                    .frame(width: diameter * 1.7, height: diameter * 1.7)
                    .blur(radius: diameter * 0.45)
                    .scaleEffect(1 + 0.08 * pulse)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct PlanetZoomSource: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}
