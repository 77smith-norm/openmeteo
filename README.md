# openmeteo

A macOS CLI tool for weather data from the Open-Meteo API — JSON output optimized for agent pipelines.

Part of the appl* family: applpass, applspeech, applcal, openmeteo.

## Features

- **No API key required** — Open-Meteo is free for non-commercial use
- **JSON output** — optimized for agent/CI pipelines
- **Multiple commands** — current weather, forecast, hourly
- **Configurable** — set default location, switch between imperial/metric

## Installation

```bash
git clone https://github.com/77smith-norm/openmeteo.git
cd openmeteo
swift build -c release
# Binary at: .build/release/openmeteo
```

## Commands

### current
Get current weather conditions:
```bash
openmeteo current --location "Medford, OR" --units imperial
```

### forecast
Get daily forecast:
```bash
openmeteo forecast --days 7 --location "Medford, OR" --units metric
```

### hourly
Get hourly forecast:
```bash
openmeteo hourly --hours 24 --location "Medford, OR"
```

### config
Set default location:
```bash
openmeteo config set-location "Medford, OR"
```

## Options

| Flag | Description | Default |
|------|-------------|---------|
| `--location` | Location name (e.g., "Medford, OR") | Config default or "Medford, OR" |
| `--units` | `imperial` or `metric` | `imperial` |
| `--days` | Forecast days (max 16) | 7 |
| `--hours` | Hourly hours | 24 |

## Output Format

All commands return JSON. Example `current`:

```json
{
  "ok": true,
  "location": "Medford",
  "data": {
    "latitude": 42.32652,
    "longitude": -122.87559,
    "time": "2026-02-21T21:30",
    "temperature": 51.7,
    "temperatureUnit": "°F",
    "windSpeed": 21.5,
    "windSpeedUnit": "mph",
    "windDirection": 161,
    "weatherCode": 3,
    "condition": "Overcast"
  }
}
```

## Config

Config is stored at `~/.openmeteo/openmeteo-config.json`:

```json
{
  "defaultLocation": "Medford, OR",
  "units": "imperial"
}
```

## License

Open-Meteo data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).