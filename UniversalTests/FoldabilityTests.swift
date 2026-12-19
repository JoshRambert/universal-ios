import SwiftUI
import Testing
@testable import Universal

@Test func layoutModes() {
    for posture in DevicePosture.allCases {
        for width: UserInterfaceSizeClass? in [nil, .compact, .regular] {
            let base: FoldableLayoutMode = width == .regular ? .expanded : .compact
            #expect(FoldableLayoutMode.resolve(posture: posture, widthClass: width, hinge: nil) == base)
            for axis: Axis in [.horizontal, .vertical] {
                for separating in [true, false] {
                    let hinge = HingeInfo(frame: .zero, orientation: axis, isSeparating: separating)
                    var expected = base
                    switch (posture, axis, separating) {
                    case (.halfOpened, .horizontal, true): expected = .tabletop
                    case (.halfOpened, .vertical, true), (.unfolded, .vertical, true): expected = .book
                    default: break
                    }
                    #expect(FoldableLayoutMode.resolve(posture: posture, widthClass: width, hinge: hinge) == expected)
                }
            }
        }
    }
}
