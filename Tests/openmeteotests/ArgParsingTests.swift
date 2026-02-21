import Testing
@testable import openmeteo

@Test
func parseCurrentWithValidFlags() throws {
    let parsed = try parseCommandLine([
        "current",
        "--location", "Medford, OR",
        "--units", "metric"
    ])

    #expect(parsed == .current(location: "Medford, OR", units: "metric"))
}

@Test
func parseForecastInvalidDaysValueThrows() {
    do {
        _ = try parseCommandLine(["forecast", "--days", "abc"])
        Issue.record("Expected parseCommandLine to throw for invalid --days")
    } catch {
        #expect((error as? OpenMeteoError) != nil)
    }
}

@Test
func resolvedLocationThrowsWhenMissing() {
    do {
        _ = try resolvedLocation(cliLocation: nil, config: Config())
        Issue.record("Expected resolvedLocation to throw when no location is available")
    } catch {
        #expect((error as? OpenMeteoError) != nil)
    }
}
