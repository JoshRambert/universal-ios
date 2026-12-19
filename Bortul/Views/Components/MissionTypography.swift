import SwiftUI

enum MissionTypography {
    static let body = Font.custom("ChakraPetch-Regular", size: 17, relativeTo: .body)
    static let detail = Font.custom("ChakraPetch-Regular", size: 14, relativeTo: .footnote)
    static let temperature = Font.custom("IBMPlexMono-Medium", size: 34, relativeTo: .largeTitle)
    static let planetTemperature = Font.custom("IBMPlexMono-Medium", size: 76, relativeTo: .largeTitle)
    static let command = Font.custom("ChakraPetch-Bold", size: 17, relativeTo: .body)
    static let compactCommand = Font.custom("ChakraPetch-Bold", size: 15, relativeTo: .subheadline)
    static let verdict = Font.custom("ChakraPetch-Bold", size: 22, relativeTo: .title2)
    static let indicator = Font.custom("ChakraPetch-Bold", size: 12, relativeTo: .caption2)
    static let location = Font.custom("ChakraPetch-SemiBold", size: 16, relativeTo: .subheadline)
    static let title = Font.custom("ChakraPetch-SemiBold", size: 22, relativeTo: .title2)
    static let fieldName = Font.custom("ChakraPetch-SemiBold", size: 14, relativeTo: .footnote)
    static let telemetry = Font.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2)
    static let coordinateInput = Font.custom("IBMPlexMono-Medium", size: 17, relativeTo: .body)
}
