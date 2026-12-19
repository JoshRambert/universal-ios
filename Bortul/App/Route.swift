import SwiftUI

public enum Route { case homeView }
enum HomeNavigation: Hashable { case planet(SavedLocation) }
public enum ModalRoute: String, Identifiable, Equatable {
    case weather
    public var id: String { rawValue }
}

@MainActor
@Observable
public final class AppCoordinator {
    public private(set) var route: Route = .homeView
    public var modal: ModalRoute?
    public var homePath = NavigationPath()
    private(set) var homeRefreshGeneration = 0
    var errorAlert: ErrorAlert?
    private(set) var locationAlert: UUID?

    func presentLocationAlert() { locationAlert = UUID() }
    func dismissLocationAlert() { locationAlert = nil }

    struct ErrorAlert: Identifiable {
        let id = UUID()
        let message: String
        let retry: (() async -> Void)?
    }

    func toRoute(_ route: Route) { self.route = route }
    func pushPlanet(_ location: SavedLocation) {
        guard homePath.isEmpty else { return }
        homePath.append(HomeNavigation.planet(location))
    }

    func presentModal(_ modalRoute: ModalRoute) async { modal = modalRoute }
    func dismissModal() { modal = nil }
    func popToHomeScreen() { homePath = NavigationPath() }
    func notifyHomeToRefresh() { homeRefreshGeneration += 1 }

    func presentErrorAlert(_ message: String, retryAction: (() async -> Void)? = nil) {
        errorAlert = ErrorAlert(message: message, retry: retryAction)
    }

    func dismissErrorAlert() { errorAlert = nil }

    func clearNavigationState() {
        dismissLocationAlert()
        popToHomeScreen()
        dismissModal()
        errorAlert = nil
    }
}
