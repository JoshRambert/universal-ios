enum WeatherCode: String, Codable, Sendable, CustomStringConvertible {
    case clear
    case mainlyClear
    case partlyCloudy
    case overcast
    case fog
    case drizzle
    case freezingDrizzle
    case rain
    case freezingRain
    case snow
    case rainShowers
    case snowShowers
    case thunderstorm
    case thunderstormWithHail
    case unknown

    init(_ code: Int) {
        self = switch code {
        case 0: .clear
        case 1: .mainlyClear
        case 2: .partlyCloudy
        case 3: .overcast
        case 45, 48: .fog
        case 51, 53, 55: .drizzle
        case 56, 57: .freezingDrizzle
        case 61, 63, 65: .rain
        case 66, 67: .freezingRain
        case 71, 73, 75, 77: .snow
        case 80, 81, 82: .rainShowers
        case 85, 86: .snowShowers
        case 95: .thunderstorm
        case 96, 99: .thunderstormWithHail
        default: .unknown
        }
    }

    var description: String { presentation.description }
    var symbolName: String { presentation.symbol }

    private var presentation: (description: String, symbol: String) {
        switch self {
        case .clear: ("Clear", "sun.max")
        case .mainlyClear: ("Mainly clear", "sun.min")
        case .partlyCloudy: ("Partly cloudy", "cloud.sun")
        case .overcast: ("Overcast", "cloud")
        case .fog: ("Fog", "cloud.fog")
        case .drizzle: ("Drizzle", "cloud.drizzle")
        case .freezingDrizzle: ("Freezing drizzle", "cloud.sleet")
        case .rain: ("Rain", "cloud.rain")
        case .freezingRain: ("Freezing rain", "cloud.sleet")
        case .snow: ("Snow", "cloud.snow")
        case .rainShowers: ("Rain showers", "cloud.heavyrain")
        case .snowShowers: ("Snow showers", "cloud.snow")
        case .thunderstorm: ("Thunderstorm", "cloud.bolt")
        case .thunderstormWithHail: ("Thunderstorm with hail", "cloud.hail")
        case .unknown: ("Unknown", "questionmark.circle")
        }
    }
}
