import Testing
@testable import openmeteo

@Test
func weatherCodeToConditionKnownMappings() {
    #expect(weatherCodeToCondition(0) == "Clear sky")
    #expect(weatherCodeToCondition(1) == "Mainly clear")
    #expect(weatherCodeToCondition(63) == "Moderate rain")
    #expect(weatherCodeToCondition(95) == "Thunderstorm")
}

@Test
func weatherCodeToConditionUnknownFallback() {
    #expect(weatherCodeToCondition(999) == "Unknown condition")
}
