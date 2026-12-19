import Testing
@testable import Universal

@MainActor
@Test func retryableFaultIsHold() {
    let error = AppCoordinator.ErrorAlert(message: "Weather is unavailable.", retry: {})
    #expect(error.status == .hold)
}

@MainActor
@Test func terminalFaultIsScrub() {
    let error = AppCoordinator.ErrorAlert(message: "Weather is unavailable.", retry: nil)
    #expect(error.status == .scrub)
}

@Test func verdictMapsToMissionStatus() {
    #expect(StargazingAssessment.Verdict.go.status == .go)
    #expect(StargazingAssessment.Verdict.marginal.status == .hold)
    #expect(StargazingAssessment.Verdict.noGo.status == .scrub)
    #expect(MissionStatus.allCases.map(\.label) == ["GO", "HOLD", "SCRUB"])
}

@MainActor
@Test func dismissErrorAlertClearsFault() {
    let coordinator = AppCoordinator()
    coordinator.presentErrorAlert("Weather is unavailable.")
    #expect(coordinator.errorAlert != nil)
    coordinator.dismissErrorAlert()
    #expect(coordinator.errorAlert == nil)
}
