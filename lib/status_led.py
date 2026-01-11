"""Status LED Module for ESP32-S3 Reverse TFT Feather"""

import board
import neopixel


class StatusLED:
    """Controls the onboard NeoPixel for status indication."""

    # Color definitions (RGB)
    OFF = (0, 0, 0)
    RED = (255, 0, 0)
    GREEN = (0, 255, 0)
    BLUE = (0, 0, 255)
    YELLOW = (255, 255, 0)
    CYAN = (0, 255, 255)
    MAGENTA = (255, 0, 255)
    WHITE = (255, 255, 255)

    def __init__(self, brightness: float = 0.3):
        """Initialize the NeoPixel LED."""
        self.pixel = neopixel.NeoPixel(
            board.NEOPIXEL,
            1,
            brightness=brightness,
            auto_write=True,
        )
        self._current_color = self.OFF

    def set_color(self, color: tuple):
        """Set the LED color."""
        self._current_color = color
        self.pixel[0] = color

    def off(self):
        """Turn off the LED."""
        self.set_color(self.OFF)

    def ok(self):
        """Indicate everything is working (green)."""
        self.set_color(self.GREEN)

    def error(self):
        """Indicate an error (red)."""
        self.set_color(self.RED)

    def connecting(self):
        """Indicate connecting/working (yellow)."""
        self.set_color(self.YELLOW)

    def mqtt_error(self):
        """Indicate MQTT-specific error (magenta)."""
        self.set_color(self.MAGENTA)

    def wifi_error(self):
        """Indicate WiFi error (red)."""
        self.set_color(self.RED)

    @property
    def brightness(self) -> float:
        """Get current brightness."""
        return self.pixel.brightness

    @brightness.setter
    def brightness(self, value: float):
        """Set brightness (0.0 to 1.0)."""
        self.pixel.brightness = max(0.0, min(1.0, value))
