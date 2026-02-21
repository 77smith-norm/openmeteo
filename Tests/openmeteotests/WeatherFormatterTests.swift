import Foundation
import Testing
@testable import openmeteo

@Test
func buildCurrentOutputUsesHourlyEnrichment() {
    let location = GeocodingResult(
        name: "Medford",
        latitude: 42.3265,
        longitude: -122.8756,
        country: "United States",
        admin1: "Oregon"
    )

    let output = buildCurrentOutput(
        location: location,
        time: "2026-02-21T10:00",
        temperature: 52.0,
        windSpeed: 8.3,
        windDirection: 120,
        weatherCode: 2,
        temperatureUnit: "fahrenheit",
        windSpeedUnit: "mph",
        hourlyTimes: ["2026-02-21T09:00", "2026-02-21T10:00"],
        hourlyFeelsLike: [49.0, 50.5],
        hourlyHumidity: [60.0, 58.0]
    )

    #expect(output.location == "Medford, Oregon, United States")
    #expect(output.feelsLike == 50.5)
    #expect(output.humidity == 58)
    #expect(output.condition == "Partly cloudy")
}

@Test
func buildForecastDaysProducesExpectedShape() throws {
    let days = buildForecastDays(
        dates: ["2026-02-21"],
        tempMax: [60],
        tempMin: [42],
        temperatureUnit: "fahrenheit",
        precipitationSum: [0.2],
        precipitationUnit: "inch",
        weatherCodes: [3],
        uvIndexMax: [4.8],
        sunrise: ["2026-02-21T07:00"],
        sunset: ["2026-02-21T18:00"],
        windSpeedMax: [12],
        windSpeedUnit: "mph"
    )

    #expect(days.count == 1)
    #expect(days[0].condition == "Overcast")

    let payload = WeatherOutput(ok: true, location: "Medford, Oregon, United States", data: days, error: nil)
    let encoded = try JSONEncoder().encode(payload)
    let decoded = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]

    #expect(decoded?["ok"] as? Bool == true)
    #expect(decoded?["location"] as? String == "Medford, Oregon, United States")
    #expect(decoded?["data"] as? [Any] != nil)
}

@Test
func buildHourlyEntriesFiltersToNextHours() {
    let now = ISO8601DateFormatter().date(from: "2026-02-21T10:00:00Z")!

    let entries = buildHourlyEntries(
        times: [
            "2026-02-21T09:00:00Z",
            "2026-02-21T10:00:00Z",
            "2026-02-21T11:00:00Z"
        ],
        temperature: [48, 50, 52],
        temperatureUnit: "fahrenheit",
        humidity: [70, 65, 60],
        precipitationChance: [0.1, 0.0, 0.2],
        windSpeed: [4, 6, 8],
        windSpeedUnit: "mph",
        weatherCode: [1, 2, 3],
        now: now,
        limit: 2
    )

    #expect(entries.count == 2)
    #expect(entries[0].time == "2026-02-21T10:00:00Z")
    #expect(entries[1].time == "2026-02-21T11:00:00Z")
}
