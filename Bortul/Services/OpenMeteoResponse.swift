struct OpenMeteoResponse: Codable {
    let timezone: String
    let current: Current
    let hourly: Hourly
    let daily: Daily

    func report() throws -> WeatherReport {
        try WeatherReport(timezone: timezone, current: current.conditions(),
                          hourly: hourly.forecasts(), daily: daily.forecasts())
    }

    struct Current: Codable {
        let time: String
        let temperature: Double
        let relativeHumidity: Double
        let dewPoint: Double
        let apparentTemperature: Double
        let weatherCode: Int
        let precipitation: Double
        let cloudCover: Double
        let cloudCoverLow: Double
        let cloudCoverMid: Double
        let cloudCoverHigh: Double
        let windSpeed: Double
        let windDirection: Double
        let windGusts: Double
        let pressureMSL: Double
        let isDay: Int

        enum CodingKeys: String, CodingKey {
            case time
            case temperature = "temperature_2m"
            case relativeHumidity = "relative_humidity_2m"
            case dewPoint = "dew_point_2m"
            case apparentTemperature = "apparent_temperature"
            case weatherCode = "weather_code"
            case precipitation
            case cloudCover = "cloud_cover"
            case cloudCoverLow = "cloud_cover_low"
            case cloudCoverMid = "cloud_cover_mid"
            case cloudCoverHigh = "cloud_cover_high"
            case windSpeed = "wind_speed_10m"
            case windDirection = "wind_direction_10m"
            case windGusts = "wind_gusts_10m"
            case pressureMSL = "pressure_msl"
            case isDay = "is_day"
        }

        func conditions() -> CurrentConditions {
            CurrentConditions(
                time: time,
                temperature: temperature,
                relativeHumidity: relativeHumidity,
                dewPoint: dewPoint,
                apparentTemperature: apparentTemperature,
                weatherCode: WeatherCode(weatherCode),
                precipitation: precipitation,
                cloudCover: cloudCover,
                cloudCoverLow: cloudCoverLow,
                cloudCoverMid: cloudCoverMid,
                cloudCoverHigh: cloudCoverHigh,
                windSpeed: windSpeed,
                windDirection: windDirection,
                windGusts: windGusts,
                pressureMSL: pressureMSL,
                isDay: isDay == 1
            )
        }
    }

    struct Hourly: Codable {
        let time: [String]
        let temperature: [Double]
        let relativeHumidity: [Double]
        let dewPoint: [Double]
        let weatherCode: [Int]
        let precipitation: [Double]
        let precipitationProbability: [Double]
        let cloudCover: [Double]
        let cloudCoverLow: [Double]
        let cloudCoverMid: [Double]
        let cloudCoverHigh: [Double]
        let windSpeed: [Double]
        let windGusts: [Double]
        let visibility: [Double]

        enum CodingKeys: String, CodingKey {
            case time
            case temperature = "temperature_2m"
            case relativeHumidity = "relative_humidity_2m"
            case dewPoint = "dew_point_2m"
            case weatherCode = "weather_code"
            case precipitation
            case precipitationProbability = "precipitation_probability"
            case cloudCover = "cloud_cover"
            case cloudCoverLow = "cloud_cover_low"
            case cloudCoverMid = "cloud_cover_mid"
            case cloudCoverHigh = "cloud_cover_high"
            case windSpeed = "wind_speed_10m"
            case windGusts = "wind_gusts_10m"
            case visibility
        }

        func forecasts() throws -> [HourlyForecast] {
            let counts = [
                temperature.count,
                relativeHumidity.count,
                dewPoint.count,
                weatherCode.count,
                precipitation.count,
                precipitationProbability.count,
                cloudCover.count,
                cloudCoverLow.count,
                cloudCoverMid.count,
                cloudCoverHigh.count,
                windSpeed.count,
                windGusts.count,
                visibility.count
            ]
            guard !time.isEmpty, counts.allSatisfy({ $0 == time.count }) else {
                throw WeatherServiceError.decodingFailed
            }
            return time.indices.map { index in
                HourlyForecast(
                    time: time[index],
                    temperature: temperature[index],
                    relativeHumidity: relativeHumidity[index],
                    dewPoint: dewPoint[index],
                    weatherCode: WeatherCode(weatherCode[index]),
                    precipitation: precipitation[index],
                    precipitationProbability: precipitationProbability[index],
                    cloudCover: cloudCover[index],
                    cloudCoverLow: cloudCoverLow[index],
                    cloudCoverMid: cloudCoverMid[index],
                    cloudCoverHigh: cloudCoverHigh[index],
                    windSpeed: windSpeed[index],
                    windGusts: windGusts[index],
                    visibility: visibility[index]
                )
            }
        }
    }

    struct Daily: Codable {
        let time: [String]
        let weatherCode: [Int]
        let temperatureMax: [Double]
        let temperatureMin: [Double]
        let sunrise: [String]
        let sunset: [String]
        let precipitationSum: [Double]
        let precipitationProbabilityMax: [Double]
        let windSpeedMax: [Double]

        enum CodingKeys: String, CodingKey {
            case time
            case weatherCode = "weather_code"
            case temperatureMax = "temperature_2m_max"
            case temperatureMin = "temperature_2m_min"
            case sunrise
            case sunset
            case precipitationSum = "precipitation_sum"
            case precipitationProbabilityMax = "precipitation_probability_max"
            case windSpeedMax = "wind_speed_10m_max"
        }

        func forecasts() throws -> [DailyForecast] {
            let counts = [
                weatherCode.count,
                temperatureMax.count,
                temperatureMin.count,
                sunrise.count,
                sunset.count,
                precipitationSum.count,
                precipitationProbabilityMax.count,
                windSpeedMax.count
            ]
            guard !time.isEmpty, counts.allSatisfy({ $0 == time.count }) else {
                throw WeatherServiceError.decodingFailed
            }
            return time.indices.map { index in
                DailyForecast(
                    time: time[index],
                    weatherCode: WeatherCode(weatherCode[index]),
                    temperatureMax: temperatureMax[index],
                    temperatureMin: temperatureMin[index],
                    sunrise: sunrise[index],
                    sunset: sunset[index],
                    precipitationSum: precipitationSum[index],
                    precipitationProbabilityMax: precipitationProbabilityMax[index],
                    windSpeedMax: windSpeedMax[index]
                )
            }
        }
    }
}
