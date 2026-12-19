import Foundation
import SwiftData

typealias SavedLocation = SavedLocationCodable

struct SavedLocationCodable: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let region: String
    let latitude: Double
    let longitude: Double
    var tint: LocationTint?
    var order: Int?

    static let beaverton = Self(id: "beaverton", name: "Beaverton", region: "Pacific Northwest / Rain", latitude: 45.4871, longitude: -122.8037)
    static let deathValley = Self(id: "death-valley", name: "Death Valley", region: "Desert / Arid", latitude: 36.5323, longitude: -116.9325)
    static let miami = Self(id: "miami", name: "Miami", region: "Tropical / Humid", latitude: 25.7617, longitude: -80.1918)
    static let fairbanks = Self(id: "fairbanks", name: "Fairbanks", region: "Subarctic / Snow", latitude: 64.8378, longitude: -147.7164)
    static let atacama = Self(id: "san-pedro-de-atacama", name: "San Pedro de Atacama", region: "High Desert / Driest on Earth", latitude: -23.0240, longitude: -68.2019)

    static let seedLocations = [beaverton, deathValley, miami, fairbanks, atacama]
}

enum LocationTint: String, Codable, CaseIterable, Sendable {
    case red, yellow, green, blue, indigo, violet
}

extension SavedLocationCodable {
    enum StorageError: Error { case duplicate, unavailable }

    func toEntity() -> SavedLocationEntity { SavedLocationEntity(from: self) }

    static func isPlotted(latitude: Double, longitude: Double, in locations: [Self]) -> Bool {
        locations.contains { $0.latitude == latitude && $0.longitude == longitude }
    }

    @MainActor static func load(in context: ModelContext) throws -> [Self] {
        let rows = try SavedLocationEntity.loadAll(in: context)
        let ids = Set(rows.map(\.id))
        let missing = seedLocations.filter { !ids.contains($0.id) }
        if !missing.isEmpty {
            for seed in missing { context.insert(seed.toEntity()) }
            do { try context.save() } catch {
                context.rollback()
                throw error
            }
        }
        let saved = rows.map { $0.toCodable() }
        return seedLocations.map { seed in saved.first { $0.id == seed.id } ?? seed }
            + saved.filter { $0.order != nil }
    }

    @MainActor func insert(in context: ModelContext,
                           commit: (ModelContext) throws -> Void = { try $0.save() }) throws -> Self {
        let current = try Self.load(in: context)
        guard !Self.isPlotted(latitude: latitude, longitude: longitude, in: current) else { throw StorageError.duplicate }
        var copy = self
        copy.order = current.count
        copy.tint = LocationTint.allCases.randomElement() ?? .indigo
        try copy.toEntity().save(in: context, commit: commit)
        return copy
    }
}
