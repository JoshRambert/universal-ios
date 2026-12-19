import Testing
import UIKit
@testable import Bortul

@MainActor
@Test func missionTypefacesAreRegistered() {
    for name in ["ChakraPetch-Regular", "ChakraPetch-Bold", "ChakraPetch-SemiBold", "IBMPlexMono-Medium"] {
        #expect(UIFont(name: name, size: 17)?.fontName == name)
    }
}
