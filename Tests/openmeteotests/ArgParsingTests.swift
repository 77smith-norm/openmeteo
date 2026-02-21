import Testing
@testable import openmeteo

@Test
func parseCommands() throws {
    #expect(try parseArgs(["current"]) == .current(location: nil, units: nil))
    #expect(try parseArgs(["forecast"]) == .forecast(days: 7, location: nil, units: nil))
    #expect(try parseArgs(["hourly"]) == .hourly(hours: 24, location: nil, units: nil))
    #expect(try parseArgs(["config", "set-location", "Medford, OR"]) == .configSetLocation("Medford, OR"))
    #expect(try parseArgs(["help"]) == .help)
    #expect(try parseArgs([]) == .help)
}

@Test
func parseLocationAndUnitsFlags() throws {
    let parsed = try parseArgs([
        "current",
        "--location", "Seattle, WA",
        "--units", "metric"
    ])

    #expect(parsed == .current(location: "Seattle, WA", units: "metric"))
}

@Test
func parseDaysAndHoursFlags() throws {
    let forecast = try parseArgs(["forecast", "--days", "5"])
    let hourly = try parseArgs(["hourly", "--hours", "12"])

    #expect(forecast == .forecast(days: 5, location: nil, units: nil))
    #expect(hourly == .hourly(hours: 12, location: nil, units: nil))
}

@Test
func parseConfigWithLocationFlag() throws {
    let parsed = try parseArgs(["config", "set-location", "--location", "Portland, OR"])
    #expect(parsed == .configSetLocation("Portland, OR"))
}

@Test
func parseInvalidFlagsThrow() {
    #expect(throws: OpenMeteoError.self) {
        try parseArgs(["forecast", "--days", "abc"])
    }

    #expect(throws: OpenMeteoError.self) {
        try parseArgs(["hourly", "--hours", "0"])
    }

    #expect(throws: OpenMeteoError.self) {
        try parseArgs(["current", "--units", "kelvin"])
    }
}
