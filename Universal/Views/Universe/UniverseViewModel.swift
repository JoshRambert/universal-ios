import SwiftUI
import SwiftData

@MainActor
@Observable
final class UniverseViewModel {
    private(set) var planets = [UniversePlanet]()
    private(set) var insertedID: String?
    private(set) var pending: UUID?
    private(set) var attempted = false
    private(set) var failure: String?
    var draft = LocationDraft() {
        didSet { failure = nil }
    }
    var presenting: Bool { coordinator.locationAlert != nil }
    private let modelContext: ModelContext
    private let service: any WeatherService
    private let allowTemporaryStore: Bool
    private let commit: (ModelContext) throws -> Void
    private let coordinator: AppCoordinator

    init(coordinator: AppCoordinator, modelContext: ModelContext, service: any WeatherService,
         allowTemporaryStore: Bool = false, commit: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.allowTemporaryStore = allowTemporaryStore
        self.coordinator = coordinator
        self.modelContext = modelContext
        self.service = service
        self.commit = commit
    }

    func load() {
        do {
            planets = try SavedLocation.load(in: modelContext).map(UniversePlanet.marker)
        } catch {
            coordinator.presentErrorAlert("Unable to load saved locations.") { [weak self] in self?.load() }
        }
    }

    func begin() {
        guard !presenting else { return }
        finishReveal()
        draft = LocationDraft()
        attempted = false
        coordinator.presentLocationAlert()
    }

    func cancel() {
        pending = nil
        coordinator.dismissLocationAlert()
    }

    func finishReveal() { insertedID = nil }

    func submit() {
        guard presenting, pending == nil else { return }
        attempted = true
        guard !draft.trimmed.isEmpty, let latitude = draft.north, let longitude = draft.east else { return }
        guard !SavedLocation.isPlotted(latitude: latitude, longitude: longitude, in: planets.map(\.location)) else {
            failure = "These coordinates are already on the map."
            return
        }
        failure = nil
        pending = UUID()
    }

    func acquire(_ request: UUID) async {
        guard pending == request, let session = coordinator.locationAlert,
              let latitude = draft.north, let longitude = draft.east else { return }
        let input = draft
        defer { if pending == request { pending = nil } }
        func current() -> Bool {
            !Task.isCancelled && pending == request && coordinator.locationAlert == session &&
                coordinator.homePath.isEmpty && coordinator.modal == nil && input == draft
        }
        guard current() else { return }
        do {
            _ = try await service.fetchWeather(latitude: latitude, longitude: longitude)
        } catch {
            guard current() else { return }
            switch error as? WeatherServiceError {
            case .decodingFailed: failure = "The forecast could not be decoded. Try again."
            case .badResponse(let code): failure = "Forecast service returned \(code). Try again."
            default: failure = "Unable to reach the forecast service. Check your connection and try again."
            }
            return
        }
        guard current() else { return }
        let location = SavedLocation(id: UUID().uuidString, name: input.trimmed, region: "",
                                     latitude: latitude, longitude: longitude)
        do {
            guard !modelContext.container.configurations.contains(where: \.isStoredInMemoryOnly) || allowTemporaryStore
            else { throw SavedLocation.StorageError.unavailable }
            let saved = try location.insert(in: modelContext, commit: commit)
            planets.append(.marker(saved))
            insertedID = saved.id
            cancel()
        } catch SavedLocation.StorageError.duplicate {
            failure = "These coordinates are already on the map."
        } catch {
            failure = "Could not save this location on your device. Check storage and try again."
        }
    }

    func select(_ planet: UniversePlanet) async {
        coordinator.pushPlanet(planet.location)
    }
}
