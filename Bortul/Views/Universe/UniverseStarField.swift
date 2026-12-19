import SwiftUI

struct UniverseStarField: View {
    var clearings: [CGPoint] = []
    var clearance: CGFloat = 56
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let stars = UniverseStar.field(count: 160, seed: 0x5EED)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduceMotion)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                for star in stars {
                    let twinkle = star.twinkles ? 0.55 + 0.45 * sin(time * star.speed + star.phase) : 1
                    let center = CGPoint(x: star.position.x * size.width, y: star.position.y * size.height)
                    let distance = clearings.map { hypot((center.x - $0.x) / 1.6, center.y - $0.y) }.min() ?? .infinity
                    guard distance > clearance else { continue }
                    let rect = CGRect(x: center.x - star.radius, y: center.y - star.radius,
                                      width: star.radius * 2, height: star.radius * 2)
                    canvas.fill(Path(ellipseIn: rect), with: .color(star.tint.opacity(star.brightness * twinkle)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct UniverseStar {
    let position: CGPoint
    let radius: CGFloat
    let brightness: Double
    let tint: Color
    let twinkles: Bool
    let speed: Double
    let phase: Double

    static func field(count: Int, seed: UInt64) -> [Self] {
        var generator = SeededGenerator(seed: seed)
        let tints: [Color] = [.white, .white, .white, Color(red: 0.80, green: 0.88, blue: 1), Color(red: 1, green: 0.90, blue: 0.78)]
        return (0..<count).map { _ in
            let depth = Double.random(in: 0...1, using: &generator)
            return Self(position: CGPoint(x: CGFloat.random(in: 0...1, using: &generator), y: CGFloat.random(in: 0...1, using: &generator)),
                        radius: 0.43 + 0.65 * depth * depth,
                        brightness: 0.15 + 0.35 * depth * depth,
                        tint: tints.randomElement(using: &generator) ?? .white,
                        twinkles: Double.random(in: 0...1, using: &generator) < 0.18,
                        speed: .random(in: 0.4...1.1, using: &generator),
                        phase: .random(in: 0...(2 * .pi), using: &generator))
        }
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
