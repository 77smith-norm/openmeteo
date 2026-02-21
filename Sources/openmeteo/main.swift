import Foundation

// MARK: - Errors

struct OpenMeteoError: Error, LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

// MARK: - CLI Commands

enum Command: Equatable {
    case current(location: String?, units: String?)
    case forecast(days: Int?, location: String?, units: String?)
    case hourly(hours: Int?, location: String?, units: String?)
    case configSetLocation(String)
    case help
}

private enum CLIConstants {
    static let defaultLocation = "Medford, OR"
    static let defaultDays = 7
    static let defaultHours = 24
    static let maxForecastDays = 16
}

// MARK: - Geocoding

struct GeocodingResult: Codable {
    let results: [GeocodingLocation]?
}

struct GeocodingLocation: Codable {
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String?
    let admin1: String?
}

func geocode(location: String) throws -> GeocodingLocation {
    guard let encoded = location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
        throw OpenMeteoError(message: "Failed to encode location")
    }

    guard let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=1&format=json") else {
        throw OpenMeteoError(message: "Failed to build URL")
    }

    let data = try Data(contentsOf: url)
    let result = try JSONDecoder().decode(GeocodingResult.self, from: data)

    guard let first = result.results?.first else {
        throw OpenMeteoError(message: "Location not found: \(location)")
    }

    return first
}

// MARK: - Weather API Types

struct WeatherResponse: Codable {
    let latitude: Double
    let longitude: Double
    let elevation: Double?
    let currentWeather: CurrentWeather?
    let hourly: HourlyData?
    let daily: DailyData?

    enum CodingKeys: String, CodingKey {
        case latitude, longitude, elevation
        case currentWeather = "current_weather"
        case hourly, daily
    }
}

struct CurrentWeather: Codable {
    let temperature: Double
    let windspeed: Double
    let winddirection: Int
    let weathercode: Int
    let time: String
}

struct HourlyData: Codable {
    let time: [String]
    let temperature2m: [Double]?
    let relativehumidity2m: [Double]?
    let precipitation: [Double]?
    let windspeed10m: [Double]?
    let weathercode: [Int]?

    enum CodingKeys: String, CodingKey {
        case time
        case temperature2m = "temperature_2m"
        case relativehumidity2m = "relative_humidity_2m"
        case precipitation
        case windspeed10m = "wind_speed_10m"
        case weathercode
    }
}

struct DailyData: Codable {
    let time: [String]
    let temperature2mMax: [Double]?
    let temperature2mMin: [Double]?
    let precipitationSum: [Double]?
    let weathercode: [Int]?
    let sunrise: [String]?
    let sunset: [String]?
    let windspeed10mMax: [Double]?
    let uvindexMax: [Double]?

    enum CodingKeys: String, CodingKey {
        case time
        case temperature2mMax = "temperature_2m_max"
        case temperature2mMin = "temperature_2m_min"
        case precipitationSum = "precipitation_sum"
        case weathercode
        case sunrise, sunset
        case windspeed10mMax = "wind_speed_10m_max"
        case uvindexMax = "uv_index_max"
    }
}

func fetchWeather(lat: Double, lon: Double, current: Bool = false, hourly: [String]? = nil, daily: [String]? = nil, units: String = "imperial") throws -> WeatherResponse {
    guard var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast") else {
        throw OpenMeteoError(message: "Failed to build weather URL")
    }

    var query: [String: String] = [
        "latitude": String(lat),
        "longitude": String(lon)
    ]

    if current {
        query["current_weather"] = "true"
    }

    if let hourly, !hourly.isEmpty {
        query["hourly"] = hourly.joined(separator: ",")
    }

    if let daily, !daily.isEmpty {
        query["daily"] = daily.joined(separator: ",")
    }

    if units == "imperial" {
        query["temperature_unit"] = "fahrenheit"
        query["wind_speed_unit"] = "mph"
    } else {
        query["temperature_unit"] = "celsius"
        query["wind_speed_unit"] = "kmh"
    }

    components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }

    guard let url = components.url else {
        throw OpenMeteoError(message: "Failed to build weather URL")
    }

    let data = try Data(contentsOf: url)
    return try JSONDecoder().decode(WeatherResponse.self, from: data)
}

// MARK: - Weather Code Mapping

func weatherCodeToCondition(_ code: Int) -> String {
    switch code {
    case 0: return "Clear sky"
    case 1: return "Mainly clear"
    case 2: return "Partly cloudy"
    case 3: return "Overcast"
    case 45, 48: return "Fog"
    case 51, 53, 55: return "Drizzle"
    case 61, 63, 65: return "Rain"
    case 71, 73, 75: return "Snow"
    case 77: return "Snow grains"
    case 80, 81, 82: return "Rain showers"
    case 85, 86: return "Snow showers"
    case 95: return "Thunderstorm"
    case 96, 99: return "Thunderstorm with hail"
    default: return "Unknown (\(code))"
    }
}

// MARK: - Output Types

struct CurrentOutput: Codable {
    let ok: Bool
    let location: String
    let data: CurrentData?
    let error: String?

    struct CurrentData: Codable {
        let latitude: Double
        let longitude: Double
        let time: String
        let temperature: Double
        let temperatureUnit: String
        let windSpeed: Double
        let windSpeedUnit: String
        let windDirection: Int
        let weatherCode: Int
        let condition: String
    }
}

struct ForecastOutput: Codable {
    let ok: Bool
    let location: String
    let data: [DayForecast]?
    let error: String?

    struct DayForecast: Codable {
        let date: String
        let tempMax: Double
        let tempMin: Double
        let temperatureUnit: String
        let precipitationSum: Double?
        let weatherCode: Int
        let condition: String
    }
}

struct HourlyOutput: Codable {
    let ok: Bool
    let location: String
    let data: [HourEntry]?
    let error: String?

    struct HourEntry: Codable {
        let time: String
        let temperature: Double
        let temperatureUnit: String
        let weatherCode: Int
        let condition: String
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        guard indices.contains(index) else { return nil }
        return self[index]
    }
}

private func temperatureUnitLabel(for units: String) -> String {
    units == "imperial" ? "°F" : "°C"
}

private func windSpeedUnitLabel(for units: String) -> String {
    units == "imperial" ? "mph" : "kmh"
}

private func normalizedUnits(_ units: String) throws -> String {
    let normalized = units.lowercased()
    guard normalized == "imperial" || normalized == "metric" else {
        throw OpenMeteoError(message: "Invalid units: \(units). Use imperial or metric.")
    }
    return normalized
}

private func jsonEncoder() -> JSONEncoder {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return encoder
}

private func printJSON<T: Encodable>(_ value: T) throws {
    let data = try jsonEncoder().encode(value)
    guard let text = String(data: data, encoding: .utf8) else {
        throw OpenMeteoError(message: "Failed to encode JSON output")
    }
    print(text)
}

// MARK: - Commands

func commandCurrent(locationName: String, units: String) throws -> CurrentOutput {
    let loc = try geocode(location: locationName)
    let weather = try fetchWeather(lat: loc.latitude, lon: loc.longitude, current: true, units: units)

    guard let current = weather.currentWeather else {
        return CurrentOutput(ok: false, location: loc.name, data: nil, error: "No current weather data")
    }

    return CurrentOutput(
        ok: true,
        location: loc.name,
        data: CurrentOutput.CurrentData(
            latitude: loc.latitude,
            longitude: loc.longitude,
            time: current.time,
            temperature: current.temperature,
            temperatureUnit: temperatureUnitLabel(for: units),
            windSpeed: current.windspeed,
            windSpeedUnit: windSpeedUnitLabel(for: units),
            windDirection: current.winddirection,
            weatherCode: current.weathercode,
            condition: weatherCodeToCondition(current.weathercode)
        ),
        error: nil
    )
}

func commandForecast(locationName: String, units: String, days: Int) throws -> ForecastOutput {
    let loc = try geocode(location: locationName)
    let dailyVars = ["temperature_2m_max", "temperature_2m_min", "precipitation_sum", "weather_code", "sunrise", "sunset", "wind_speed_10m_max", "uv_index_max"]
    let weather = try fetchWeather(lat: loc.latitude, lon: loc.longitude, daily: dailyVars, units: units)

    guard let daily = weather.daily else {
        return ForecastOutput(ok: false, location: loc.name, data: nil, error: "No forecast data")
    }

    let limit = min(days, daily.time.count)
    var forecasts: [ForecastOutput.DayForecast] = []

    for index in 0..<limit {
        let code = daily.weathercode?[safe: index] ?? 0
        forecasts.append(
            ForecastOutput.DayForecast(
                date: daily.time[index],
                tempMax: daily.temperature2mMax?[safe: index] ?? 0,
                tempMin: daily.temperature2mMin?[safe: index] ?? 0,
                temperatureUnit: temperatureUnitLabel(for: units),
                precipitationSum: daily.precipitationSum?[safe: index],
                weatherCode: code,
                condition: weatherCodeToCondition(code)
            )
        )
    }

    return ForecastOutput(ok: true, location: loc.name, data: forecasts, error: nil)
}

func commandHourly(locationName: String, units: String, hours: Int) throws -> HourlyOutput {
    let loc = try geocode(location: locationName)
    let hourlyVars = ["temperature_2m", "weather_code"]
    let weather = try fetchWeather(lat: loc.latitude, lon: loc.longitude, hourly: hourlyVars, units: units)

    guard let hourly = weather.hourly else {
        return HourlyOutput(ok: false, location: loc.name, data: nil, error: "No hourly data")
    }

    let limit = min(hours, hourly.time.count)
    var entries: [HourlyOutput.HourEntry] = []

    for index in 0..<limit {
        let code = hourly.weathercode?[safe: index] ?? 0
        entries.append(
            HourlyOutput.HourEntry(
                time: hourly.time[index],
                temperature: hourly.temperature2m?[safe: index] ?? 0,
                temperatureUnit: temperatureUnitLabel(for: units),
                weatherCode: code,
                condition: weatherCodeToCondition(code)
            )
        )
    }

    return HourlyOutput(ok: true, location: loc.name, data: entries, error: nil)
}

// MARK: - Parsing

private struct ParsedOptions {
    var location: String?
    var units: String?
    var days: Int?
    var hours: Int?
    var positionals: [String] = []
}

private func requireValue(_ args: [String], at index: Int, flag: String) throws -> String {
    guard index + 1 < args.count else {
        throw OpenMeteoError(message: "Missing value for \(flag)")
    }
    return args[index + 1]
}

private func parsePositiveInt(_ value: String, flag: String, max: Int? = nil) throws -> Int {
    guard let intValue = Int(value), intValue > 0 else {
        throw OpenMeteoError(message: "Invalid value for \(flag): \(value)")
    }

    if let max, intValue > max {
        throw OpenMeteoError(message: "\(flag) cannot be greater than \(max)")
    }

    return intValue
}

private func parseOptions(_ args: [String]) throws -> ParsedOptions {
    var options = ParsedOptions()
    var index = 0

    while index < args.count {
        let arg = args[index]
        switch arg {
        case "--location":
            options.location = try requireValue(args, at: index, flag: "--location")
            index += 2
        case "--units":
            let value = try requireValue(args, at: index, flag: "--units")
            options.units = try normalizedUnits(value)
            index += 2
        case "--days":
            let value = try requireValue(args, at: index, flag: "--days")
            options.days = try parsePositiveInt(value, flag: "--days", max: CLIConstants.maxForecastDays)
            index += 2
        case "--hours":
            let value = try requireValue(args, at: index, flag: "--hours")
            options.hours = try parsePositiveInt(value, flag: "--hours")
            index += 2
        case "-h", "--help":
            return ParsedOptions(positionals: ["help"])
        default:
            if arg.hasPrefix("-") {
                throw OpenMeteoError(message: "Unknown option: \(arg)")
            }
            options.positionals.append(arg)
            index += 1
        }
    }

    return options
}

func parseArgs(_ args: [String]) throws -> Command {
    guard let command = args.first else {
        return .help
    }

    if ["help", "-h", "--help"].contains(command) {
        return .help
    }

    if command.hasPrefix("-") {
        throw OpenMeteoError(message: "Missing command")
    }

    let options = try parseOptions(Array(args.dropFirst()))

    if options.positionals.first == "help" {
        return .help
    }

    switch command {
    case "current":
        if !options.positionals.isEmpty {
            throw OpenMeteoError(message: "Unexpected argument for current: \(options.positionals.joined(separator: " "))")
        }
        return .current(location: options.location, units: options.units)

    case "forecast":
        if !options.positionals.isEmpty {
            throw OpenMeteoError(message: "Unexpected argument for forecast: \(options.positionals.joined(separator: " "))")
        }
        return .forecast(days: options.days ?? CLIConstants.defaultDays, location: options.location, units: options.units)

    case "hourly":
        if !options.positionals.isEmpty {
            throw OpenMeteoError(message: "Unexpected argument for hourly: \(options.positionals.joined(separator: " "))")
        }
        return .hourly(hours: options.hours ?? CLIConstants.defaultHours, location: options.location, units: options.units)

    case "config":
        guard let subcommand = options.positionals.first else {
            throw OpenMeteoError(message: "Missing config subcommand")
        }
        guard subcommand == "set-location" else {
            throw OpenMeteoError(message: "Unknown config subcommand: \(subcommand)")
        }

        let positionalLocation = options.positionals.dropFirst().joined(separator: " ")
        guard let location = options.location ?? (positionalLocation.isEmpty ? nil : positionalLocation) else {
            throw OpenMeteoError(message: "Missing location for config set-location")
        }

        return .configSetLocation(location)

    case "set-location":
        let positionalLocation = options.positionals.joined(separator: " ")
        guard let location = options.location ?? (positionalLocation.isEmpty ? nil : positionalLocation) else {
            throw OpenMeteoError(message: "Missing location for set-location")
        }

        return .configSetLocation(location)

    default:
        throw OpenMeteoError(message: "Unknown command: \(command)")
    }
}

// MARK: - Main

private func resolvedLocation(cliLocation: String?, config: Config) -> String {
    cliLocation ?? config.defaultLocation ?? CLIConstants.defaultLocation
}

func runCLI(_ args: [String]) throws {
    let command = try parseArgs(args)
    let config = loadConfig()

    switch command {
    case .help:
        print("""
openmeteo — Weather CLI

USAGE:
  openmeteo current [--location PLACE] [--units imperial|metric]
  openmeteo forecast [--days N] [--location PLACE] [--units imperial|metric]
  openmeteo hourly [--hours N] [--location PLACE] [--units imperial|metric]
  openmeteo config set-location "PLACE"
  openmeteo help

OPTIONS:
  --location PLACE   Location name (e.g., "Medford, OR")
  --units            imperial or metric (default: imperial)
  --days N           Forecast days (default: 7, max: 16)
  --hours N          Hourly hours (default: 24)

OUTPUT: JSON (optimized for agent pipelines)
""")

    case .configSetLocation(let location):
        var updated = config
        updated.defaultLocation = location
        try saveConfig(updated)
        print("Saved default location: \(location)")

    case .current(let cliLocation, let cliUnits):
        let location = resolvedLocation(cliLocation: cliLocation, config: config)
        let units = try normalizedUnits(cliUnits ?? config.units)
        let result = try commandCurrent(locationName: location, units: units)
        try printJSON(result)

    case .forecast(let cliDays, let cliLocation, let cliUnits):
        let location = resolvedLocation(cliLocation: cliLocation, config: config)
        let units = try normalizedUnits(cliUnits ?? config.units)
        let result = try commandForecast(locationName: location, units: units, days: cliDays ?? CLIConstants.defaultDays)
        try printJSON(result)

    case .hourly(let cliHours, let cliLocation, let cliUnits):
        let location = resolvedLocation(cliLocation: cliLocation, config: config)
        let units = try normalizedUnits(cliUnits ?? config.units)
        let result = try commandHourly(locationName: location, units: units, hours: cliHours ?? CLIConstants.defaultHours)
        try printJSON(result)
    }
}

private struct ErrorOutput: Codable {
    let ok: Bool
    let error: String
}

// Entry point
let args = Array(CommandLine.arguments.dropFirst())
do {
    try runCLI(args)
} catch {
    if let data = try? jsonEncoder().encode(ErrorOutput(ok: false, error: error.localizedDescription)),
       let text = String(data: data, encoding: .utf8) {
        print(text)
    } else {
        print("{\"ok\": false, \"error\": \"Unexpected error\"}")
    }
    Foundation.exit(1)
}
