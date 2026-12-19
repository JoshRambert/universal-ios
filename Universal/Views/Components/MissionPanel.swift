import SwiftUI

extension View {
    func missionPanel(bracket: CGFloat) -> some View {
        background(MissionPalette.panel)
            .overlay(Rectangle().strokeBorder(MissionPalette.hairline, lineWidth: 1))
            .overlay(CornerBrackets(length: bracket).stroke(MissionPalette.ink.opacity(0.7), lineWidth: 1.5))
    }
}
