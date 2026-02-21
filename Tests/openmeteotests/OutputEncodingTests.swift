import Foundation
import Testing
@testable import openmeteo

@Test
func currentOutputEncodesExpectedShape() throws {
    let payload = CurrentOutput(
        ok: true,
        location: "Medford",
        data: .init(
            latitude: 42.3,
            longitude: -122.8,
            time: "2026-02-21T20:00",
            temperature: 51.2,
            temperatureUnit: "°F",
            windSpeed: 8.1,
            windSpeedUnit: "mph",
            windDirection: 180,
            weatherCode: 2,
            condition: "Partly cloudy"
        ),
        error: nil
    )

    let data = try JSONEncoder().encode(payload)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let current = object?["data"] as? [String: Any]

    #expect(object?["ok"] as? Bool == true)
    #expect(object?["location"] as? String == "Medford")
    #expect(current?["temperatureUnit"] as? String == "°F")
    #expect(current?["weatherCode"] as? Int == 2)
}

@Test
func forecastOutputEncodesExpectedShape() throws {
    let payload = ForecastOutput(
        ok: true,
        location: "Medford",
        data: [
            .init(
                date: "2026-02-22",
                tempMax: 60,
                tempMin: 42,
                temperatureUnit: "°F",
                precipitationSum: 0.2,
                weatherCode: 3,
                condition: "Overcast"
            )
        ],
        error: nil
    )

    let data = try JSONEncoder().encode(payload)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let forecast = (object?["data"] as? [[String: Any]])?.first

    #expect(object?["ok"] as? Bool == true)
    #expect(object?["location"] as? String == "Medford")
    #expect(forecast?["tempMax"] as? Double == 60)
    #expect(forecast?["condition"] as? String == "Overcast")
}

@Test
func hourlyOutputEncodesExpectedShape() throws {
    let payload = HourlyOutput(
        ok: true,
        location: "Medford",
        data: [
            .init(
                time: "2026-02-21T21:00",
                temperature: 49,
                temperatureUnit: "°F",
                weatherCode: 1,
                condition: "Mainly clear"
            )
        ],
        error: nil
    )

    let data = try JSONEncoder().encode(payload)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let hourly = (object?["data"] as? [[String: Any]])?.first

    #expect(object?["ok"] as? Bool == true)
    #expect(object?["location"] as? String == "Medford")
    #expect(hourly?["temperature"] as? Double == 49)
    #expect(hourly?["weatherCode"] as? Int == 1)
}
