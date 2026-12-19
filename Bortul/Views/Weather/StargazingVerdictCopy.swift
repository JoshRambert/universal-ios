import SwiftUI

extension StargazingAssessment.Verdict {
    var callout: String {
        switch self {
        case .go: "GO FOR OBSERVATION"
        case .marginal: "HOLD"
        case .noGo: "SCRUB"
        }
    }

    var tagline: String {
        switch self {
        case .go: "All systems nominal. Sky clear for observation."
        case .marginal: "Marginal conditions. Standing by for the window."
        case .noGo: "Weather violation. Observation scrubbed tonight."
        }
    }

    var status: MissionStatus {
        switch self {
        case .go: .go
        case .marginal: .hold
        case .noGo: .scrub
        }
    }

    var tint: Color { status.tint }
}
