import Foundation

struct Config: Codable, Equatable {
    var defaultLocation: String?
    var units: String

    init(defaultLocation: String? = nil, units: String = "imperial") {
        self.defaultLocation = defaultLocation
        self.units = units
    }
    
    static var defaultValue: Config {
        Config()
    }
}

func configFileURL(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL {
    homeDirectory
        .appendingPathComponent(".openmeteo")
        .appendingPathComponent("openmeteo-config.json")
}

func loadConfig(from fileURL: URL = configFileURL()) -> Config {
    guard let data = try? Data(contentsOf: fileURL),
          let config = try? JSONDecoder().decode(Config.self, from: data) else {
        return Config.defaultValue
    }
    return config
}

func saveConfig(_ config: Config, to fileURL: URL = configFileURL()) throws {
    let directoryURL = fileURL.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(config)
    try data.write(to: fileURL, options: .atomic)
}
