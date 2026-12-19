import SwiftUI

struct PlanetDetailsView: View {
    let viewModel: PlanetViewModel
    @ScaledMetric(relativeTo: .body) private var inset: CGFloat = 22
    @ScaledMetric(relativeTo: .body) private var spacing: CGFloat = 12

    var body: some View {
        VStack(spacing: spacing) {
            HStack {
                VStack(alignment: .leading) {
                    Text(viewModel.location.name).font(MissionTypography.command)
                    Text("All times local to this location").font(MissionTypography.detail).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done", action: viewModel.dismissDetails)
                    .buttonStyle(.plain)
                    .font(MissionTypography.command)
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, inset)
            .padding(.top, inset)
            if case .loaded(let snapshot) = viewModel.state {
                let details = snapshot.details
                ScrollView {
                    VStack(alignment: .leading, spacing: spacing) {
                        heading("Best viewing window")
                        Text(details.window ?? "No recommended window tonight")
                            .font(MissionTypography.title)
                        if let summary = details.windowSummary {
                            Text(summary).foregroundStyle(.secondary)
                        }
                        observing(details)
                        atmosphere(details.current)
                        forecast(details)
                    }
                    .monospacedDigit()
                    .padding(.horizontal, inset)
                    .padding(.bottom, inset)
                }
            }
        }
        .font(MissionTypography.body)
        .scrollIndicators(.hidden, axes: [.vertical, .horizontal])
    }

    private func heading(_ title: String) -> some View {
        Text(title.uppercased())
            .font(MissionTypography.indicator)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).foregroundStyle(.secondary)
                Spacer()
                Text(value)
            }.fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading) {
                Text(title).foregroundStyle(.secondary)
                Text(value)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    @ViewBuilder private func observing(_ details: PlanetDetails) -> some View {
        let current = details.current
        Divider()
        heading("Observing conditions")
        metric("Cloud cover", "\(number(current.cloudCover))%")
        if let miles = details.visibilityMiles {
            metric("Visibility this hour", "\(number(miles)) mi")
        }
        metric("Humidity", "\(number(current.relativeHumidity))%")
        metric("Dew risk", current.dewRisk)
        metric("Wind", "\(number(current.windSpeed)) mph · \(number(current.windDirection))°")
    }

    @ViewBuilder private func atmosphere(_ current: CurrentConditions) -> some View {
        Divider()
        heading("Atmospheric conditions")
        metric("Low clouds", "\(number(current.cloudCoverLow))%")
        metric("Mid-level clouds", "\(number(current.cloudCoverMid))%")
        metric("High clouds", "\(number(current.cloudCoverHigh))%")
        metric("Dew point", "\(number(current.dewPoint))°F")
        metric("Feels like", "\(number(current.apparentTemperature))°F")
        metric("Pressure", "\(number(current.pressureMSL)) hPa")
        metric("Gusts", "\(number(current.windGusts)) mph")
        metric("Precipitation", "\(current.precipitation.formatted()) mm")
    }

    @ViewBuilder private func forecast(_ details: PlanetDetails) -> some View {
        Divider()
        heading("Observation forecast")
        if let sunrise = details.sunrise { metric("Sunrise", sunrise) }
        if let sunset = details.sunset { metric("Sunset", sunset) }
        if !details.hours.isEmpty {
            heading("Hourly forecast")
            ScrollView(.horizontal) {
                HStack(spacing: inset) {
                    ForEach(details.hours.indices, id: \.self) { index in
                        let hour = details.hours[index]
                        let forecast = hour.forecast
                        VStack(spacing: spacing) {
                            Text(hour.label).font(MissionTypography.compactCommand)
                            Text("\(number(forecast.temperature))°F")
                            Label("\(number(forecast.cloudCover))%", systemImage: "cloud")
                                .accessibilityLabel("Cloud cover \(number(forecast.cloudCover)) percent")
                            Label("\(number(forecast.precipitationProbability))%", systemImage: "drop")
                                .accessibilityLabel("Precipitation chance \(number(forecast.precipitationProbability)) percent")
                        }
                        .font(MissionTypography.detail)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.vertical, spacing)
            }
        }
        if !details.days.isEmpty {
            heading("Seven-day forecast")
            ForEach(details.days.indices, id: \.self) { index in
                let day = details.days[index]
                let forecast = day.forecast
                VStack(alignment: .leading) {
                    metric(day.label, "\(number(forecast.temperatureMin))° / \(number(forecast.temperatureMax))°F")
                    Text("\(forecast.weatherCode.description) · \(number(forecast.precipitationProbabilityMax))% chance of precipitation")
                        .font(MissionTypography.detail).foregroundStyle(.secondary)
                }
            }
        }
    }
}
