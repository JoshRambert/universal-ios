import SwiftData
import SwiftUI
import Testing
@testable import Universal

actor LocationWeatherStub: WeatherService {
    var calls: [[Double]] = []
    var error: WeatherServiceError?
    var continuation: CheckedContinuation<Void, Never>?
    let suspended: Bool

    init(error: WeatherServiceError? = nil, suspended: Bool = false) {
        self.error = error
        self.suspended = suspended
    }

    func resume() { continuation?.resume(); continuation = nil }

    func fetchWeather(latitude: Double, longitude: Double) async throws -> WeatherReport {
        calls.append([latitude, longitude])
        if suspended { await withCheckedContinuation { continuation = $0 } }
        if let error { self.error = nil; throw error }
        return MockWeather.miami
    }
}

@MainActor
struct AddLocationTests {
    private let valid = LocationDraft(name: " Miami ", latitude: "−12.5", longitude: "+179,25")
    private let container: ModelContainer

    init() throws {
        container = try ModelContainer(for: SavedLocationEntity.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private func make(_ service: LocationWeatherStub = LocationWeatherStub(),
                      commit: @escaping (ModelContext) throws -> Void = { try $0.save() }) -> UniverseViewModel {
        let model = UniverseViewModel(coordinator: AppCoordinator(), modelContext: container.mainContext,
                                      service: service, allowTemporaryStore: true, commit: commit)
        model.load()
        model.begin()
        model.draft = valid
        return model
    }

    @Test func validationAndDuplicates() async throws {
        let service = LocationWeatherStub()
        let model = make(service)
        for invalid in [LocationDraft(name: " \n", latitude: "0", longitude: "0"),
                        LocationDraft(name: "X", latitude: "90.01", longitude: "0"),
                        LocationDraft(name: "X", latitude: "0", longitude: "-180.01"),
                        LocationDraft(name: "X", latitude: "1e1", longitude: "nan"),
                        LocationDraft(name: "Other", latitude: "25.76170", longitude: "-80.1918")] {
            model.draft = invalid
            model.submit()
            #expect(model.pending == nil)
        }
        #expect(model.failure != nil)
        #expect(await service.calls.isEmpty)
        model.draft = LocationDraft(name: "Boundary", latitude: "-90", longitude: "180")
        model.submit()
        #expect(model.pending != nil)
    }

    @Test func successfulInsertionAndReload() async throws {
        let service = LocationWeatherStub()
        let model = make(service)
        model.submit()
        let request = try #require(model.pending)
        model.submit()
        #expect(model.pending == request)
        await model.acquire(request)
        #expect(await service.calls == [[-12.5, 179.25]])
        #expect(!model.presenting)
        #expect(model.planets.count == 6)
        let planet = try #require(model.planets.last)
        #expect(planet.location.name == "Miami")
        #expect(planet.location.tint != nil)
        #expect(model.insertedID == planet.id)
        let reloaded = make()
        #expect(reloaded.insertedID == nil)
        #expect(reloaded.planets.last?.location == planet.location)
        #expect(reloaded.planets.last?.color == planet.color)
        reloaded.submit()
        #expect(reloaded.pending == nil)
    }

    @Test func cancelledRequestCannotPublishAfterReopening() async throws {
        let service = LocationWeatherStub(suspended: true)
        let model = make(service)
        model.submit()
        let request = try #require(model.pending)
        let task = Task { await model.acquire(request) }
        while await service.calls.isEmpty { await Task.yield() }
        model.cancel()
        model.begin()
        model.draft = valid
        model.submit()
        await service.resume()
        await task.value
        #expect(model.pending != nil && model.pending != request)
        #expect(model.planets.count == 5)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<SavedLocationEntity>()) == 5)
    }

    @Test func cancelledTaskDiscardsSuccessfulResponse() async throws {
        let service = LocationWeatherStub(suspended: true)
        let model = make(service)
        model.submit()
        let request = try #require(model.pending)
        let task = Task { await model.acquire(request) }
        while await service.calls.isEmpty { await Task.yield() }
        task.cancel()
        await service.resume()
        await task.value
        #expect(model.pending == nil && model.insertedID == nil)
        #expect(model.planets.count == 5 && model.draft == valid)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<SavedLocationEntity>()) == 5)
    }

    @Test(arguments: [WeatherServiceError.decodingFailed, .networkFailed, .badResponse(statusCode: 503)])
    func failedForecastRetries(error: WeatherServiceError) async throws {
        let model = make(LocationWeatherStub(error: error))
        model.submit()
        await model.acquire(try #require(model.pending))
        #expect(model.draft == valid && model.presenting && model.failure != nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<SavedLocationEntity>()) == 5)
        model.submit()
        await model.acquire(try #require(model.pending))
        #expect(model.planets.count == 6)
    }

    @Test func rollbackAndRetry() async throws {
        var fail = true
        let model = make { context in
            if fail { throw CocoaError(.fileWriteOutOfSpace) }
            try context.save()
        }
        model.submit()
        await model.acquire(try #require(model.pending))
        #expect(model.draft == valid && model.failure != nil)
        #expect(model.planets.count == 5 && model.insertedID == nil)
        #expect(!container.mainContext.hasChanges)
        fail = false
        model.submit()
        await model.acquire(try #require(model.pending))
        #expect(model.planets.count == 6)
    }

    @Test func seedAndReopenDiskStore() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func open() throws -> ModelContainer {
            try ModelContainer(for: SavedLocationEntity.self, configurations:
                ModelConfiguration(url: directory.appending(path: "test.store"), cloudKitDatabase: .none))
        }
        let saved = try autoreleasepool {
            let first = try open()
            defer { withExtendedLifetime(first) {} }
            let context = first.mainContext
            #expect(try SavedLocation.load(in: context) == SavedLocation.seedLocations)
            #expect(try SavedLocation.load(in: context) == SavedLocation.seedLocations)
            return try SavedLocation(id: "new", name: "Test", region: "", latitude: 1, longitude: 2).insert(in: context)
        }
        let reopened = try open()
        #expect(try SavedLocation.load(in: reopened.mainContext) == SavedLocation.seedLocations + [saved])
    }

    @Test func nearestUsesRenderedDistance() {
        let points = [CGPoint(x: 10, y: 100), CGPoint(x: 110, y: 15), CGPoint(x: 80, y: 82)]
        #expect(UniversePlanet.nearest(to: CGPoint(x: 95, y: 102), among: points[...]) == points[2])
        #expect(UniversePlanet.nearest(to: .zero, among: []) == nil)
    }
}
