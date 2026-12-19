import SwiftUI

enum MissionPalette {
    static let ink = Color(red: 0.93, green: 0.91, blue: 0.86)
    static let panel = Color(red: 0.06, green: 0.06, blue: 0.07)
    static let hairline = ink.opacity(0.18)

    static let coral = Color(.sRGB, red: 0xE6 / 255.0, green: 0x9B / 255.0, blue: 0x90 / 255.0)
    static let wheat = Color(.sRGB, red: 0xE5 / 255.0, green: 0xCB / 255.0, blue: 0x8E / 255.0)
    static let sage = Color(.sRGB, red: 0x98 / 255.0, green: 0xC6 / 255.0, blue: 0xAC / 255.0)
    static let glacier = Color(.sRGB, red: 0x91 / 255.0, green: 0xB9 / 255.0, blue: 0xDB / 255.0)
    static let iris = Color(.sRGB, red: 0x97 / 255.0, green: 0x9E / 255.0, blue: 0xD6 / 255.0)
    static let lilac = Color(.sRGB, red: 0xC4 / 255.0, green: 0xA6 / 255.0, blue: 0xD9 / 255.0)

    static let go = sage
    static let hold = wheat
    static let scrub = coral
    static let commit = go
    static let abort = scrub
}
