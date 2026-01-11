"""WiFi and MQTT Network Module"""

import json
import os
import time
import wifi
import socketpool
import adafruit_minimqtt.adafruit_minimqtt as MQTT


class Network:
    """Manages WiFi connection and MQTT publishing."""

    def __init__(self, config=None):
        self._pool = None
        self._mqtt_client = None
        self._connected_wifi = False
        self._connected_mqtt = False
        self._last_publish = 0
        self._publish_interval = 30  # seconds
        self._config = config

        # Load config from Config object (NVS-based)
        if config:
            self._wifi_ssid = config.wifi_ssid
            self._wifi_password = config.wifi_password
            self._mqtt_broker = config.mqtt_broker
            self._mqtt_port = config.mqtt_port
            self._mqtt_topic = config.mqtt_topic
            self._mqtt_user = config.mqtt_user
            self._mqtt_password = config.mqtt_password
        else:
            # Load from settings.toml via environment variables
            self._wifi_ssid = os.getenv("CIRCUITPY_WIFI_SSID") or ""
            self._wifi_password = os.getenv("CIRCUITPY_WIFI_PASSWORD") or ""
            self._mqtt_broker = os.getenv("MQTT_BROKER") or ""
            self._mqtt_topic = os.getenv("MQTT_TOPIC") or "environment"
            self._mqtt_user = os.getenv("MQTT_USER") or ""
            self._mqtt_password = os.getenv("MQTT_PASSWORD") or ""

            mqtt_port_raw = os.getenv("MQTT_PORT")
            if mqtt_port_raw:
                try:
                    self._mqtt_port = int(mqtt_port_raw)
                except ValueError:
                    self._mqtt_port = 1883
            else:
                self._mqtt_port = 1883

    @property
    def wifi_configured(self) -> bool:
        """Check if WiFi credentials are configured."""
        return bool(self._wifi_ssid and self._wifi_password)

    @property
    def mqtt_configured(self) -> bool:
        """Check if MQTT broker is configured."""
        return bool(self._mqtt_broker)

    @property
    def wifi_connected(self) -> bool:
        """Check WiFi connection status."""
        return self._connected_wifi and wifi.radio.connected

    @property
    def mqtt_connected(self) -> bool:
        """Check MQTT connection status."""
        return self._connected_mqtt

    @property
    def ip_address(self) -> str:
        """Get current IP address."""
        if self.wifi_connected:
            return str(wifi.radio.ipv4_address)
        return ""

    def connect_wifi(self) -> bool:
        """Connect to WiFi network."""
        if not self.wifi_configured:
            print("WiFi: Not configured")
            return False

        if self.wifi_connected:
            return True

        print(f"WiFi: Connecting to {self._wifi_ssid}...")
        try:
            wifi.radio.connect(self._wifi_ssid, self._wifi_password)
            self._pool = socketpool.SocketPool(wifi.radio)
            self._connected_wifi = True
            print(f"WiFi: Connected! IP: {self.ip_address}")
            return True
        except Exception as e:
            print(f"WiFi: Connection failed - {e}")
            self._connected_wifi = False
            return False

    def disconnect_wifi(self):
        """Disconnect from WiFi."""
        wifi.radio.enabled = False
        self._connected_wifi = False
        self._connected_mqtt = False

    def connect_mqtt(self) -> bool:
        """Connect to MQTT broker."""
        if not self.mqtt_configured:
            print("MQTT: Not configured")
            return False

        if not self.wifi_connected:
            print("MQTT: WiFi not connected")
            return False

        if self._connected_mqtt:
            return True

        print(f"MQTT: Connecting to {self._mqtt_broker}:{self._mqtt_port}...")
        try:
            self._mqtt_client = MQTT.MQTT(
                broker=self._mqtt_broker,
                port=self._mqtt_port,
                username=self._mqtt_user if self._mqtt_user else None,
                password=self._mqtt_password if self._mqtt_password else None,
                socket_pool=self._pool,
                ssl_context=None,  # No SSL for now
            )
            self._mqtt_client.connect()
            self._connected_mqtt = True
            print("MQTT: Connected!")
            return True
        except Exception as e:
            print(f"MQTT: Connection failed - {e}")
            self._connected_mqtt = False
            return False

    def disconnect_mqtt(self):
        """Disconnect from MQTT broker."""
        if self._mqtt_client and self._connected_mqtt:
            try:
                self._mqtt_client.disconnect()
            except Exception:
                pass
        self._connected_mqtt = False

    def connect(self) -> bool:
        """Connect to both WiFi and MQTT."""
        wifi_ok = self.connect_wifi()
        if not wifi_ok:
            return False
        return self.connect_mqtt()

    def reconnect(self) -> bool:
        """Attempt to reconnect if disconnected."""
        if not self.wifi_connected:
            self._connected_wifi = False
            self._connected_mqtt = False
            return self.connect()
        if not self._connected_mqtt:
            return self.connect_mqtt()
        return True

    def publish(self, readings: dict, force: bool = False) -> bool:
        """
        Publish sensor readings to MQTT.
        Returns True if published successfully.
        """
        now = time.monotonic()
        if not force and (now - self._last_publish) < self._publish_interval:
            return True  # Not time yet, but not an error

        if not self._connected_mqtt:
            if not self.reconnect():
                return False

        try:
            # Publish individual values
            base_topic = self._mqtt_topic
            self._mqtt_client.publish(f"{base_topic}/co2", str(readings["co2"]))
            self._mqtt_client.publish(f"{base_topic}/temperature", str(readings["temperature"]))
            self._mqtt_client.publish(f"{base_topic}/humidity", str(readings["humidity"]))

            # Also publish as JSON
            self._mqtt_client.publish(f"{base_topic}/json", json.dumps(readings))

            self._last_publish = now
            print(f"MQTT: Published - CO2={readings['co2']} T={readings['temperature']} RH={readings['humidity']}")
            return True
        except Exception as e:
            print(f"MQTT: Publish failed - {e}")
            self._connected_mqtt = False
            return False

    def loop(self):
        """Process MQTT network loop (call periodically)."""
        if self._mqtt_client and self._connected_mqtt:
            try:
                self._mqtt_client.loop()
            except Exception as e:
                print(f"MQTT: Loop error - {e}")
                self._connected_mqtt = False

    def get_status(self) -> dict:
        """Get network status for terminal display."""
        return {
            "wifi_configured": self.wifi_configured,
            "wifi_connected": self.wifi_connected,
            "wifi_ssid": self._wifi_ssid,
            "ip": self.ip_address,
            "mqtt_configured": self.mqtt_configured,
            "mqtt_connected": self.mqtt_connected,
            "mqtt_broker": self._mqtt_broker,
            "mqtt_topic": self._mqtt_topic,
        }
