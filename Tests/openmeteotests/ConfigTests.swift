import Foundation
import Testing
@testable import openmeteo

private func makeTemporaryConfigURL() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("openmeteo-tests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory.appendingPathComponent("openmeteo-config.json")
}

@Test
func loadConfigReturnsDefaultsWhenMissing() throws {
    let configURL = try makeTemporaryConfigURL()
    defer { try? FileManager.default.removeItem(at: configURL.deletingLastPathComponent()) }

    let loaded = loadConfig(from: configURL)
    #expect(loaded == Config.defaultValue)
}

@Test
func saveAndLoadConfigRoundTrip() throws {
    let configURL = try makeTemporaryConfigURL()
    defer { try? FileManager.default.removeItem(at: configURL.deletingLastPathComponent()) }

    let expected = Config(defaultLocation: "Medford, OR", units: "metric")
    try saveConfig(expected, to: configURL)

    let loaded = loadConfig(from: configURL)
    #expect(loaded == expected)
}
