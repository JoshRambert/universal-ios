import SwiftUI
import SwiftData
import Testing
@testable import Universal

@MainActor
@Test func universeRoute() async throws {
    let coordinator = AppCoordinator()
    let container = try ModelContainer(for: SavedLocationEntity.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let model = UniverseViewModel(coordinator: coordinator, modelContext: container.mainContext, service: LocationWeatherStub())
    model.load()
    #expect(model.planets.map(\.location) == SavedLocation.seedLocations)
    #expect(Set(model.planets.map(\.color)).count == model.planets.count)
    for planet in model.planets {
        #expect((0...1).contains(planet.position.x))
        #expect((0...1).contains(planet.position.y))
        await model.select(planet)
        await model.select(planet)
        var expected = NavigationPath()
        expected.append(HomeNavigation.planet(planet.location))
        #expect(coordinator.homePath == expected)
        coordinator.popToHomeScreen()
    }
}

@Test func starFieldSpread() {
    let stars = UniverseStar.field(count: 160, seed: 0x5EED)
    #expect(stars.count == 160)
    #expect(stars.allSatisfy { (0...1).contains($0.position.x) && (0...1).contains($0.position.y) })
    #expect(Set(stars.map { "\($0.position.x),\($0.position.y)" }).count == stars.count)
    #expect(stars.allSatisfy { $0.brightness <= 0.5 })
}
