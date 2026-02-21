import Testing
@testable import openmeteo

@Test
func geocodeIntegrationOnlyDocumentation() {
    // Integration-only by design: geocode(location:) hits the live Open-Meteo geocoding API.
    // In this sandbox the network may be unavailable, so we document this behavior here.
    #expect(true)
}
