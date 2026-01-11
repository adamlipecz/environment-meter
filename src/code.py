"""
Environment Meter - Main Application
CO2, Temperature & Humidity monitoring with MQTT

Hardware:
- ESP32-S3 Reverse TFT Feather
- Seeedstudio SCD41 CO2 Sensor
"""

import time
import traceback
import gc

# Import our modules
from sensor import EnvironmentSensor
from display import Display
from status_led import StatusLED
from network import Network

try:
    from terminal import Terminal
except Exception:
    Terminal = None


# Timing constants
SENSOR_POLL_INTERVAL = 1.0    # Check sensor every 1 second
DISPLAY_UPDATE_INTERVAL = 1.0  # Update display every 1 second
NETWORK_RETRY_INTERVAL = 30.0  # Retry network every 30 seconds
MQTT_PUBLISH_INTERVAL = 5.0   # Publish to MQTT every 5 seconds


def main():
    print("\n" + "=" * 40)
    print("  Environment Meter Starting...")
    print("=" * 40 + "\n")

    # Initialize components
    print("Initializing display...")
    display = Display()

    print("Initializing status LED...")
    led = StatusLED(brightness=0.2)
    led.connecting()

    print("Initializing sensor...")
    display.show_waiting_sensor()
    sensor = EnvironmentSensor()
    sensor.start()

    print("Initializing network...")
    network = Network()

    terminal = None
    if Terminal:
        try:
            terminal = Terminal(sensor=sensor, network=network)
            terminal.print_banner()
        except Exception as e:
            print(f"Terminal disabled: {e}")

    # Timing trackers
    last_sensor_poll = 0
    last_display_update = 0
    last_network_retry = 0
    last_mqtt_publish = 0

    # State
    has_sensor_data = False
    network_ok = False

    # Initial network connection attempt
    display.show_connecting()
    if network.wifi_configured:
        network_ok = network.connect()
        if network_ok:
            display.show_connected(network.ip_address)
            led.ok()
        else:
            display.show_error("Network error")
            led.error()
    else:
        display.set_status("WiFi not configured")
        led.error()

    display.show_mqtt_status(network.mqtt_configured, network.mqtt_connected)

    print("Starting main loop...\n")

    # Main loop
    while True:
        now = time.monotonic()

        # Process terminal input
        if terminal:
            terminal.poll()

        # Poll sensor for new data
        if (now - last_sensor_poll) >= SENSOR_POLL_INTERVAL:
            last_sensor_poll = now
            if sensor.update():
                has_sensor_data = True

        # Update display
        if has_sensor_data and (now - last_display_update) >= DISPLAY_UPDATE_INTERVAL:
            last_display_update = now
            readings = sensor.get_readings()
            display.update_readings(
                readings["co2"],
                readings["temperature"],
                readings["humidity"]
            )

        # Network maintenance
        if network.wifi_configured:
            # Check connection status
            if not network.wifi_connected or not network.mqtt_connected:
                network_ok = False
                led.error()
                display.show_error("Reconnecting...")

                # Retry connection periodically
                if (now - last_network_retry) >= NETWORK_RETRY_INTERVAL:
                    last_network_retry = now
                    if network.reconnect():
                        network_ok = True
                        led.ok()
                        display.show_connected(network.ip_address)

            # Publish sensor data
            if network_ok and has_sensor_data:
                if (now - last_mqtt_publish) >= MQTT_PUBLISH_INTERVAL:
                    last_mqtt_publish = now
                    readings = sensor.get_readings()
                    if network.publish(readings, force=True):
                        led.ok()
                    else:
                        led.mqtt_error()
                        network_ok = False

            # Process MQTT loop
            network.loop()

        display.show_mqtt_status(network.mqtt_configured, network.mqtt_connected)

        # Small delay to prevent tight loop
        time.sleep(0.05)

        # Periodic garbage collection
        gc.collect()


# Run the application
if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print(f"\n!!! FATAL ERROR: {e}")
        traceback.print_exception(type(e), e, e.__traceback__)
        # Keep LED red to indicate error
        try:
            error_led = StatusLED()
            error_led.error()
        except Exception:
            pass
        # Don't reboot - allow debugging via REPL
        while True:
            time.sleep(1)
