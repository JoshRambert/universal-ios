import SwiftData
import Testing
@testable import Universal

@MainActor
struct LocationDraftTests {
    @Test func validationMessages() {
        let empty = LocationDraft(name: " ", latitude: "91", longitude: "abc")
        #expect(empty.nameError != nil && empty.latitudeError != nil && empty.longitudeError != nil)
        let valid = LocationDraft(name: "X", latitude: "−90", longitude: "180,0")
        #expect(valid.nameError == nil && valid.latitudeError == nil && valid.longitudeError == nil)
        #expect(valid.north == -90 && valid.east == 180)
    }

    @Test func entitySaveUpsertsByID() throws {
        let container = try ModelContainer(for: SavedLocationEntity.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let location = SavedLocation(id: "x", name: "A", region: "", latitude: 1, longitude: 2, tint: .red, order: 5)
        try location.toEntity().save(in: context)
        let renamed = SavedLocation(id: "x", name: "B", region: "", latitude: 1, longitude: 2, tint: .blue, order: 5)
        try renamed.toEntity().save(in: context)
        #expect(try SavedLocationEntity.loadAll(in: context).map { $0.toCodable() } == [renamed])
        #expect(SavedLocation.isPlotted(latitude: 1, longitude: 2, in: [renamed]))
        #expect(!SavedLocation.isPlotted(latitude: 1, longitude: 3, in: [renamed]))
    }
}
