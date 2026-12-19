import Foundation
import SwiftData

@Model final class SavedLocationEntity {
    @Attribute(.unique) var id: String
    var name: String
    var region: String
    var latitude: Double
    var longitude: Double
    var tint: String?
    var placement: Int

    init(from location: SavedLocation) {
        id = location.id
        name = location.name
        region = location.region
        latitude = location.latitude
        longitude = location.longitude
        tint = location.tint?.rawValue
        placement = location.order ?? SavedLocation.seedLocations.firstIndex(of: location) ?? 0
    }

    func toCodable() -> SavedLocation {
        SavedLocation(id: id, name: name, region: region, latitude: latitude, longitude: longitude,
                      tint: tint.flatMap(LocationTint.init), order: placement < SavedLocation.seedLocations.count ? nil : placement)
    }

    static func loadAll(in context: ModelContext) throws -> [SavedLocationEntity] {
        try context.fetch(FetchDescriptor<SavedLocationEntity>(sortBy: [SortDescriptor(\.placement)]))
    }

    static func loadBy(id: String, in context: ModelContext) throws -> SavedLocationEntity? {
        var descriptor = FetchDescriptor<SavedLocationEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func save(in context: ModelContext, commit: (ModelContext) throws -> Void = { try $0.save() }) throws {
        if let existing = try Self.loadBy(id: id, in: context) {
            existing.name = name
            existing.region = region
            existing.latitude = latitude
            existing.longitude = longitude
            existing.tint = tint
            existing.placement = placement
        } else {
            context.insert(self)
        }
        do {
            try commit(context)
        } catch {
            context.rollback()
            throw error
        }
    }
}
