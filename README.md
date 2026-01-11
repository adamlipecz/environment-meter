# Environment Meter - ESP32-S3 CO2, Temperature, and Humidity Monitor with MQTT

Environment Meter is a CircuitPython project for the ESP32-S3 Reverse TFT Feather + SCD41 CO2 sensor. It reads CO2, temperature, and humidity, shows live values on the onboard TFT, and publishes data to MQTT. A status LED communicates connection state, making this a compact, always-on air quality monitor for home or office.

## Features

- SCD41 CO2, temperature, and humidity readings with on-screen display
- MQTT publishing with per-metric topics and JSON payloads
- WiFi and MQTT settings managed via `settings.toml`
- Auto-reconnect networking with clear status LED states
- Serial monitor with optional auto-reset on connect

## Hardware

- [ESP32-S3 Reverse TFT Feather](https://www.adafruit.com/product/5691)
- [Seeedstudio SCD41 CO2 Sensor](https://wiki.seeedstudio.com/Grove-CO2_&_Temperature_&_Humidity_Sensor-SCD41/)

## How It Works

The ESP32-S3 reads the SCD41 sensor over I2C, updates the TFT display, and publishes readings to your MQTT broker. WiFi and MQTT settings are stored in `settings.toml` and loaded at boot by CircuitPython.

## Quick Start

Scripts are numbered in the order you should run them:

```bash
./scripts/1-flash-circuitpython.sh
./scripts/2-install-libs.sh
./scripts/3-deploy.sh
./scripts/4-monitor.sh
```

## Configuration

- `settings.toml` lives in the project root and is copied to the device during deploy.
- `./scripts/3-deploy.sh` will create `settings.toml` from `settings.toml.example` if missing and walk you through each setting.
- Optional MQTT auth is supported.

To edit manually, update `settings.toml` in the project root and re-run deploy.

## Serial Monitor

```bash
./scripts/4-monitor.sh
```

The monitor resets the board on connect so you see logs from boot. Disable reset with:

```bash
./scripts/4-monitor.sh --no-reset
```

## Dependencies and Versions

Firmware:
- CircuitPython `10.0.3` (see `scripts/1-flash-circuitpython.sh`)

CircuitPython bundle:
- Bundle for `10.x`, version `20260108` (see `scripts/2-install-libs.sh`)

Device libraries (from the Adafruit bundle):
- `adafruit_scd4x`
- `adafruit_display_text`
- `adafruit_minimqtt`
- `adafruit_connection_manager`
- `adafruit_ticks`
- `neopixel`

Host tools:
- Python 3 + `pyserial` (auto-installed into `.venv` by `scripts/4-monitor.sh`)
- `esptool` for flashing

## MQTT Topics

Data is published to:
- `environment/co2` - CO2 in ppm
- `environment/temperature` - Temperature in Celsius
- `environment/humidity` - Relative humidity in %
- `environment/json` - All values as JSON

## Wiring

Connect SCD41 to ESP32-S3 Feather via I2C:

| SCD41 | ESP32-S3 |
|-------|----------|
| VCC | 3.3V |
| GND | GND |
| SDA | SDA |
| SCL | SCL |

The Grove connector on the SCD41 makes this simple with a Grove-to-STEMMA QT cable.

## Status LED

- Green: Connected and working
- Yellow: Connecting
- Red: WiFi error
- Magenta: MQTT error
