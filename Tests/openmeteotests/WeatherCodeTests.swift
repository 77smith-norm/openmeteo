import Testing
@testable import openmeteo

@Test
func weatherCodeToConditionMapsAllWmoCodes0To99() {
    let knownMappings: [Int: String] = [
        0: "Clear sky",
        1: "Mainly clear",
        2: "Partly cloudy",
        3: "Overcast",
        45: "Fog",
        48: "Fog",
        51: "Drizzle",
        53: "Drizzle",
        55: "Drizzle",
        61: "Rain",
        63: "Rain",
        65: "Rain",
        71: "Snow",
        73: "Snow",
        75: "Snow",
        77: "Snow grains",
        80: "Rain showers",
        81: "Rain showers",
        82: "Rain showers",
        85: "Snow showers",
        86: "Snow showers",
        95: "Thunderstorm",
        96: "Thunderstorm with hail",
        99: "Thunderstorm with hail"
    ]

    for code in 0...99 {
        if let expected = knownMappings[code] {
            #expect(weatherCodeToCondition(code) == expected)
        } else {
            #expect(weatherCodeToCondition(code) == "Unknown (\(code))")
        }
    }
}
