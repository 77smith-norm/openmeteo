import Foundation
import Testing
@testable import openmeteo

@Test
func configEncodeDecodeRoundTrip() throws {
    let config = Config(defaultLocation: "Medford, OR", units: "metric")

    let data = try JSONEncoder().encode(config)
    let decoded = try JSONDecoder().decode(Config.self, from: data)

    #expect(decoded == config)
}
