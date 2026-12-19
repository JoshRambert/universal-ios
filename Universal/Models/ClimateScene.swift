import WeatherKit

enum ClimateScene: String, CaseIterable, Sendable {
    case clear = "planet_bg_clear"
    case clearNight = "planet_bg_clear_night"
    case partlyCloudy = "planet_bg_partly_cloudy"
    case overcast = "planet_bg_overcast"
    case fog = "planet_bg_fog"
    case hazeSmoke = "planet_bg_haze_smoke"
    case dustSand = "planet_bg_dust_sand"
    case windy = "planet_bg_windy"
    case drizzle = "planet_bg_drizzle"
    case rain = "planet_bg_rain"
    case thunderstorm = "planet_bg_thunderstorm"
    case hurricane = "planet_bg_hurricane"
    case snow = "planet_bg_snow"
    case blizzard = "planet_bg_blizzard"
    case freezingIce = "planet_bg_freezing_ice"
    case frigid = "planet_bg_frigid"
    case hotDry = "planet_bg_hot_dry"

    var assetName: String { rawValue }

    // WeatherCondition is non-frozen. Tests check the table against every SDK case.
    static let daylightScenes: [WeatherCondition: Self] = [
        .clear: .clear, .mostlyClear: .clear,
        .partlyCloudy: .partlyCloudy, .mostlyCloudy: .partlyCloudy,
        .cloudy: .overcast, .foggy: .fog, .haze: .hazeSmoke, .smoky: .hazeSmoke,
        .blowingDust: .dustSand, .breezy: .windy, .windy: .windy,
        .drizzle: .drizzle, .sunShowers: .drizzle, .rain: .rain, .heavyRain: .rain,
        .isolatedThunderstorms: .thunderstorm, .scatteredThunderstorms: .thunderstorm,
        .thunderstorms: .thunderstorm, .strongStorms: .thunderstorm, .hail: .thunderstorm,
        .hurricane: .hurricane, .tropicalStorm: .hurricane,
        .flurries: .snow, .snow: .snow, .sunFlurries: .snow, .heavySnow: .snow,
        .blizzard: .blizzard, .blowingSnow: .blizzard,
        .sleet: .freezingIce, .wintryMix: .freezingIce,
        .freezingDrizzle: .freezingIce, .freezingRain: .freezingIce,
        .frigid: .frigid, .hot: .hotDry
    ]

    static func scene(for condition: WeatherCondition?, isDaylight: Bool) -> Self {
        guard let condition, let scene = daylightScenes[condition] else { return .overcast }
        return scene == .clear && !isDaylight ? .clearNight : scene
    }
}

extension WeatherCode {
    var condition: WeatherCondition? {
        switch self {
        case .clear: .clear
        case .mainlyClear: .mostlyClear
        case .partlyCloudy: .partlyCloudy
        case .overcast: .cloudy
        case .fog: .foggy
        case .drizzle: .drizzle
        case .freezingDrizzle: .freezingDrizzle
        case .rain, .rainShowers: .rain
        case .freezingRain: .freezingRain
        case .snow, .snowShowers: .snow
        case .thunderstorm: .thunderstorms
        case .thunderstormWithHail: .hail
        case .unknown: nil
        }
    }
}
