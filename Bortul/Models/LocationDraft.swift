import Foundation

struct LocationDraft: Equatable {
    var name = ""
    var latitude = ""
    var longitude = ""

    private func coordinate(_ input: String, limit: Double) -> Double? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: ",", with: ".")
        guard text.allSatisfy({ "0123456789.+-".contains($0) }),
              let value = Double(text), abs(value) <= limit else { return nil }
        return value
    }

    var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var north: Double? { coordinate(latitude, limit: 90) }
    var east: Double? { coordinate(longitude, limit: 180) }

    var nameError: String? { trimmed.isEmpty ? "Enter a name." : nil }
    var latitudeError: String? { north == nil ? "Enter a latitude from −90 to 90." : nil }
    var longitudeError: String? { east == nil ? "Enter a longitude from −180 to 180." : nil }
}
