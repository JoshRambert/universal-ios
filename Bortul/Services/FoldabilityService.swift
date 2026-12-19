import SwiftUI

enum DevicePosture: CaseIterable { case folded, unfolded, halfOpened }

struct HingeInfo: Equatable {
    let frame: CGRect
    let orientation: Axis
    let isSeparating: Bool
}

enum FoldableLayoutMode {
    case compact, expanded, book, tabletop

    static func resolve(posture: DevicePosture, widthClass: UserInterfaceSizeClass?,
                        hinge: HingeInfo?) -> Self {
        if let hinge, hinge.isSeparating {
            if posture == .halfOpened && hinge.orientation == .horizontal { return .tabletop }
            if posture != .folded && hinge.orientation == .vertical { return .book }
        }
        return widthClass == .regular ? .expanded : .compact
    }
}

struct FoldabilityState: Equatable {
    let posture: DevicePosture
    let layoutMode: FoldableLayoutMode
    let hinge: HingeInfo?
}

@MainActor @Observable final class FoldabilityService {
    private(set) var size: CGSize = .zero
    private(set) var state: FoldabilityState
    private let isFixed: Bool

    init(fixedState: FoldabilityState? = nil) {
        isFixed = fixedState != nil
        state = fixedState ?? FoldabilityState(posture: .folded, layoutMode: .compact, hinge: nil)
    }

    func update(size: CGSize, widthClass: UserInterfaceSizeClass?) {
        guard !isFixed else { return }
        self.size = size
        let posture: DevicePosture = widthClass == .regular ? .unfolded : .folded
        state = FoldabilityState(posture: posture,
                                 layoutMode: .resolve(posture: posture, widthClass: widthClass, hinge: nil),
                                 hinge: nil)
    }
}
