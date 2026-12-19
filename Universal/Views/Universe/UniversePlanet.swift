import SwiftUI

struct UniversePlanet: Identifiable {
    var location: SavedLocation
    let position: CGPoint
    let color: Color
    let duration: Double
    let pulsePhase: Double

    var id: String { location.id }

    var coordinates: String {
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(4))
        let latitude = abs(location.latitude).formatted(format)
        let longitude = abs(location.longitude).formatted(format)
        return "\(latitude)°\(location.latitude < 0 ? "S" : "N")  \(longitude)°\(location.longitude < 0 ? "W" : "E")"
    }

    static let route: [Self] = [
        Self(location: .beaverton, position: CGPoint(x: 0.27, y: 0.17),
             color: MissionPalette.sage, duration: 3.25, pulsePhase: 0),
        Self(location: .deathValley, position: CGPoint(x: 0.73, y: 0.32),
             color: MissionPalette.wheat, duration: 4.45, pulsePhase: 0.8 * .pi),
        Self(location: .miami, position: CGPoint(x: 0.48, y: 0.50),
             color: MissionPalette.coral, duration: 2.65, pulsePhase: 1.6 * .pi),
        Self(location: .fairbanks, position: CGPoint(x: 0.25, y: 0.69),
             color: MissionPalette.glacier, duration: 3.85, pulsePhase: 0.4 * .pi),
        Self(location: .atacama, position: CGPoint(x: 0.66, y: 0.87),
             color: MissionPalette.lilac, duration: 5.15, pulsePhase: 1.2 * .pi)
    ]

    static func color(for location: SavedLocation) -> Color {
        if let original = route.first(where: { $0.id == location.id }) { return original.color }
        switch location.tint {
        case .red: return MissionPalette.coral
        case .yellow: return MissionPalette.wheat
        case .green: return MissionPalette.sage
        case .blue: return MissionPalette.glacier
        case .indigo, nil: return MissionPalette.iris
        case .violet: return MissionPalette.lilac
        }
    }

    static func marker(_ location: SavedLocation) -> Self {
        if var original = route.first(where: { $0.id == location.id }) {
            original.location = location
            return original
        }
        let slot = (location.order ?? route.count) - route.count
        return Self(location: location, position: CGPoint(x: slot.isMultiple(of: 2) ? 0.34 : 0.66, y: 1),
                    color: color(for: location), duration: 3.8, pulsePhase: 0)
    }

    static func nearest(to point: CGPoint, among points: ArraySlice<CGPoint>) -> CGPoint? {
        points.min { hypot($0.x - point.x, $0.y - point.y) < hypot($1.x - point.x, $1.y - point.y) }
    }

    func center(in size: CGSize) -> CGPoint {
        CGPoint(x: position.x * size.width, y: position.y * size.height)
    }
}
