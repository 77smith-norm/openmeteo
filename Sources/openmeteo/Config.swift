import Foundation

struct Config: Codable, Equatable {
    var defaultLocation: String?
    var units: String
    
    static var defaultValue: Config {
        Config(defaultLocation: nil, units: "imperial")
    }
}

private func configFileURL() -> URL {
    let home = FileManager.default.homeDirectoryForCurrentUser
    return home.appendingPathComponent(".openmeteo").appendingPathComponent("openmeteo-config.json")
}

func loadConfig() -> Config {
    let fileURL = configFileURL()
    guard FileManager.default.fileExists(atPath: fileURL.path) else {
        return Config.defaultValue
    }
    guard let data = try? Data(contentsOf: fileURL),
          let config = try? JSONDecoder().decode(Config.self, from: data) else {
        return Config.defaultValue
    }
    return config
}

func saveConfig(_ config: Config) {
    let fileURL = configFileURL()
    let directoryURL = fileURL.deletingLastPathComponent()
    try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(config) {
        try? data.write(to: fileURL, options: .atomic)
    }
}
