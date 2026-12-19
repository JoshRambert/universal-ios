import Testing
@testable import Universal

@MainActor
@Test func missionButtonDefaultsToPrimary() {
    #expect(MissionButtonStyle().role == .primary)
}
