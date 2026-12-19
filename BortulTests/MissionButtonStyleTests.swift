import Testing
@testable import Bortul

@MainActor
@Test func missionButtonDefaultsToPrimary() {
    #expect(MissionButtonStyle().role == .primary)
}
