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
    var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
    var query: [String: String] = [
        "latitude": String(lat),
        "longitude": String(lon)
    ]
    
    if current {
        query["current_weather"] = "true"
    }
    
    if let h = hourly, !h.isEmpty {
        query["hourly"] = h.joined(separator: ",")
    }
    
    if let d = daily, !d.isEmpty {
        query["daily"] = d.joined(separator: ",")
    }
    
    if units == "imperial" {
        query["temperature_unit"] = "fahrenheit"
        query["wind_speed_unit"] = "mph"
    } else {
        query["temperature_unit"] = "celsius"
        query["wind_speed_unit"] = "kmh"
    }
    
    components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
    
    let data = try Data(contentsOf: components.url!)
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

// MARK: - Commands

func commandCurrent(locationName: String, units: String) throws -> CurrentOutput {
    let loc = try geocode(location: locationName)
    let weather = try fetchWeather(lat: loc.latitude, lon: loc.longitude, current: true, units: units)
    
    guard let current = weather.currentWeather else {
        return CurrentOutput(ok: false, location: loc.name, data: nil, error: "No current weather data")
    }
    
    let unitLabel = units == "imperial" ? "°F" : "°C"
    let speedLabel = units == "imperial" ? "mph" : "kmh"
    
    return CurrentOutput(
        ok: true,
        location: loc.name,
        data: CurrentOutput.CurrentData(
            latitude: loc.latitude,
            longitude: loc.longitude,
            time: current.time,
            temperature: current.temperature,
            temperatureUnit: unitLabel,
            windSpeed: current.windspeed,
            windSpeedUnit: speedLabel,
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
    
    let unitLabel = units == "imperial" ? "°F" : "°C"
    
    var forecasts: [ForecastOutput.DayForecast] = []
    let limit = min(days, daily.time.count)
    
    for i in 0..<limit {
        let code = daily.weathercode?[i] ?? 0
        forecasts.append(ForecastOutput.DayForecast(
            date: daily.time[i],
            tempMax: daily.temperature2mMax?[i] ?? 0,
            tempMin: daily.temperature2mMin?[i] ?? 0,
            temperatureUnit: unitLabel,
            precipitationSum: daily.precipitationSum?[i],
            weatherCode: code,
            condition: weatherCodeToCondition(code)
        ))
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
    
    let unitLabel = units == "imperial" ? "°F" : "°C"
    
    var entries: [HourlyOutput.HourEntry] = []
    let limit = min(hours, hourly.time.count)
    
    for i in 0..<limit {
        let code = hourly.weathercode?[i] ?? 0
        entries.append(HourlyOutput.HourEntry(
            time: hourly.time[i],
            temperature: hourly.temperature2m?[i] ?? 0,
            temperatureUnit: unitLabel,
            weatherCode: code,
            condition: weatherCodeToCondition(code)
        ))
    }
    
    return HourlyOutput(ok: true, location: loc.name, data: entries, error: nil)
}

// MARK: - Parsing

func parseArgs(_ args: [String]) -> Command {
    var location: String? = nil
    var units: String? = nil
    var days: Int? = nil
    var hours: Int? = nil
    var command: String? = nil
    
    // First pass: collect options
    var i = 0
    while i < args.count {
        let arg = args[i]
        if !arg.hasPrefix("-") && command == nil {
            command = arg
        } else if arg == "--location" && i + 1 < args.count {
            location = args[i + 1]
            i += 1
        } else if arg == "--units" && i + 1 < args.count {
            units = args[i + 1]
            i += 1
        } else if arg == "--days" && i + 1 < args.count {
            days = Int(args[i + 1])
            i += 1
        } else if arg == "--hours" && i + 1 < args.count {
            hours = Int(args[i + 1])
            i += 1
        }
        i += 1
    }
    
    // Second pass: determine command
    guard let cmd = command else { return .help }
    
    switch cmd {
    case "current":
        return .current(location: location, units: units)
    case "forecast":
        return .forecast(days: days ?? 7, location: location, units: units)
    case "hourly":
        return .hourly(hours: hours ?? 24, location: location, units: units)
    case "config", "set-location":
        if let loc = location { return .configSetLocation(loc) }
        return .help
    case "help", "-h", "--help":
        return .help
    default:
        return .help
    }
}

// MARK: - Main

func runCLI(_ args: [String]) throws {
    let command = parseArgs(args)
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
  --units           imperial or metric (default: imperial)
  --days N          Forecast days (default: 7, max: 16)
  --hours N         Hourly hours (default: 24)

OUTPUT: JSON (optimized for agent pipelines)
""")
        
    case .configSetLocation(let location):
        var newConfig = config
        newConfig.defaultLocation = location
        saveConfig(newConfig)
        print("Saved default location: \(location)")
        
    case .current(let loc, let unit):
        let location = loc ?? config.defaultLocation ?? "Medford, OR"
        let u = unit ?? config.units
        let result = try commandCurrent(locationName: location, units: u)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(data: try encoder.encode(result), encoding: .utf8)!)
        
    case .forecast(let d, let loc, let unit):
        let location = loc ?? config.defaultLocation ?? "Medford, OR"
        let u = unit ?? config.units
        let result = try commandForecast(locationName: location, units: u, days: d ?? 7)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(data: try encoder.encode(result), encoding: .utf8)!)
        
    case .hourly(let h, let loc, let unit):
        let location = loc ?? config.defaultLocation ?? "Medford, OR"
        let u = unit ?? config.units
        let result = try commandHourly(locationName: location, units: u, hours: h ?? 24)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(data: try encoder.encode(result), encoding: .utf8)!)
    }
}

// Entry point
let args = Array(CommandLine.arguments.dropFirst())
do {
    try runCLI(args)
} catch {
    print("{\"ok\": false, \"error\": \"\(error.localizedDescription)\"}")
    Foundation.exit(1)
}
