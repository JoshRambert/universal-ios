import SwiftUI

enum MissionStatus: CaseIterable, Sendable {
    case go, hold, scrub

    var label: String {
        switch self {
        case .go: "GO"
        case .hold: "HOLD"
        case .scrub: "SCRUB"
        }
    }

    var tint: Color {
        switch self {
        case .go: MissionPalette.go
        case .hold: MissionPalette.hold
        case .scrub: MissionPalette.scrub
        }
    }
}
