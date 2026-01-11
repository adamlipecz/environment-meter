# AGENTS.md

This file is for LLM agents working in this repo. It summarizes architecture, workflows, and project-specific conventions.

## Project Overview

Environment Meter is a CircuitPython application for the ESP32-S3 Reverse TFT Feather + SCD41 CO2 sensor. It reads CO2, temperature, and humidity, displays values on the TFT, and publishes readings to MQTT. WiFi/MQTT settings are stored in `settings.toml` and copied to the device during deploy.

## Architecture (Runtime)

- `src/code.py` is the CircuitPython entry point. It:
  - Initializes `Display`, `StatusLED`, `EnvironmentSensor`, and `Network`.
  - Tries to enable the optional `Terminal` (see caveat below).
  - Runs the main loop: read sensor, update display, maintain network, publish MQTT.
- `lib/sensor.py` wraps the SCD41 driver.
- `lib/network.py` handles WiFi and MQTT. It reads settings from environment variables populated by `settings.toml` (CircuitPython automatically loads `settings.toml` into env vars).
- `lib/display.py` renders CO2/Temp/RH plus a dedicated MQTT status row and a status line.
- `lib/status_led.py` controls the onboard NeoPixel for status.
- `lib/terminal.py` provides a serial CLI, but expects a `config.py` that is not currently in the repo.

### Data Flow

1. `EnvironmentSensor.update()` reads SCD41 data.
2. `Display.update_readings()` shows the latest values.
3. `Network.publish()` sends readings to MQTT topics.
4. LED reflects network status (green OK, red error, magenta MQTT error).

### MQTT Topics

- `environment/co2`
- `environment/temperature`
- `environment/humidity`
- `environment/json`

## Repo Layout

- `src/code.py` - main CircuitPython app
- `lib/` - runtime modules (`display.py`, `network.py`, `sensor.py`, `status_led.py`, `terminal.py`)
- `settings.toml.example` - template for settings
- `scripts/` - numbered host scripts (use in order)
- `scripts/src/monitor.py` - serial monitor implementation

## Settings

- `settings.toml` lives in the repo root (not committed; see `.gitignore`).
- `scripts/3-deploy.sh` creates/updates `settings.toml` and copies it to the device.
- Keys used by the app (env vars):  
  - `CIRCUITPY_WIFI_SSID`
  - `CIRCUITPY_WIFI_PASSWORD`
  - `MQTT_BROKER`
  - `MQTT_PORT`
  - `MQTT_TOPIC`
  - `MQTT_USER` (optional)
  - `MQTT_PASSWORD` (optional)

## Scripts (Run in Order)

1. `./scripts/1-flash-circuitpython.sh` - flash CircuitPython
2. `./scripts/2-install-libs.sh` - install required CircuitPython libraries
3. `./scripts/3-deploy.sh` - update settings, copy code/libs/settings to device
4. `./scripts/4-monitor.sh` - serial monitor (auto-reconnect, optional reset)

### Monitor Behavior

`./scripts/4-monitor.sh` resets the board on connect so logs show from boot. Use `--no-reset` to disable.

## Dependencies and Versions

- CircuitPython: `10.0.3` (see `scripts/1-flash-circuitpython.sh`)
- Adafruit CircuitPython Bundle: `10.x` / `20260108` (see `scripts/2-install-libs.sh`)
- Device libs used:
  - `adafruit_scd4x`
  - `adafruit_display_text`
  - `adafruit_minimqtt`
  - `adafruit_connection_manager`
  - `adafruit_ticks`
  - `neopixel`
- Host tools:
  - Python 3 + `pyserial` (auto-installed into `.venv` by `scripts/4-monitor.sh`)
  - `esptool` for flashing

## Caveats / Gotchas

- `lib/terminal.py` imports `config.py`, which is not present in the repo. The terminal is disabled at runtime unless that module is restored.
- Display layout is tight (scaled labels). If adding new rows, adjust y-coordinates carefully to avoid overlap.
- If multiple USB serial devices are connected, the monitor auto-selects the first matching device; add a `--port` option if needed.

## Best Practices for Changes

- Prefer updating `settings.toml` via `scripts/3-deploy.sh` to keep prompts and formatting consistent.
- Keep `settings.toml` out of git; only modify `settings.toml.example` for defaults.
- When changing MQTT topics, update `README.md` and any downstream consumers.
- Avoid heavy allocations in the main loop; CircuitPython is memory-constrained.

## Testing

No automated tests. Validate changes by deploying to hardware and watching serial logs with `./scripts/4-monitor.sh`.
