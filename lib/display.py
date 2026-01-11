"""TFT Display Module for ESP32-S3 Reverse TFT Feather"""

import board
import displayio
import terminalio
from adafruit_display_text import label


# Colors
BLACK = 0x000000
WHITE = 0xFFFFFF
GREEN = 0x00FF00
YELLOW = 0xFFFF00
RED = 0xFF0000
CYAN = 0x00FFFF
GRAY = 0x808080


def get_co2_color(co2: int) -> int:
    """Return color based on CO2 level."""
    if co2 < 800:
        return GREEN
    elif co2 < 1000:
        return YELLOW
    else:
        return RED


class Display:
    """Manages the TFT display output."""

    def __init__(self):
        # The ESP32-S3 Reverse TFT Feather has a built-in display
        self.display = board.DISPLAY
        self.display.rotation = 180  # Reverse feather is upside down

        # Create display group
        self.group = displayio.Group()

        # Background
        color_bitmap = displayio.Bitmap(self.display.width, self.display.height, 1)
        color_palette = displayio.Palette(1)
        color_palette[0] = BLACK
        bg_sprite = displayio.TileGrid(color_bitmap, pixel_shader=color_palette, x=0, y=0)
        self.group.append(bg_sprite)

        # Use built-in font (or load custom later)
        self.font = terminalio.FONT

        # Title (centered)
        # self.title_label = label.Label(
        #     self.font,
        #     text="Environment",
        #     color=CYAN,
        #     anchor_point=(0.5, 0.5),
        #     anchored_position=(self.display.width // 2, 12),
        #     scale=2
        # )
        # self.group.append(self.title_label)

        # CO2 label and value
        self.co2_label = label.Label(self.font, text="CO2:",    color=GRAY,     x=15,    y=15,   scale=2)
        self.group.append(self.co2_label)

        self.co2_value = label.Label(self.font, text="--- ppm", color=WHITE,    x=85,   y=15,   scale=2)
        self.group.append(self.co2_value)

        # Temperature label and value
        self.temp_label = label.Label(self.font, text="Temp:",  color=GRAY,     x=15,    y=40,   scale=2)
        self.group.append(self.temp_label)

        self.temp_value = label.Label(self.font, text="--.- C", color=WHITE,    x=85,   y=40,   scale=2)
        self.group.append(self.temp_value)

        # Humidity label and value
        self.hum_label = label.Label(self.font, text="RH:",     color=GRAY,     x=15,    y=65,   scale=2)
        self.group.append(self.hum_label)

        self.hum_value = label.Label(self.font, text="--.- %",  color=WHITE,    x=85,   y=65,   scale=2)
        self.group.append(self.hum_value)

        # MQTT status row
        self.mqtt_label = label.Label(self.font, text="MQTT:", color=GRAY, x=15, y=90, scale=2)
        self.group.append(self.mqtt_label)

        self.mqtt_value = label.Label(self.font, text="----", color=GRAY, x=85, y=90, scale=2)
        self.group.append(self.mqtt_value)

        # Status line at bottom
        self.status_label = label.Label(
            self.font,
            text="Starting...",
            color=GRAY,
            x=15,
            y=115,
            scale=2
        )
        self.group.append(self.status_label)
        self.status_label_part_two = label.Label(
            self.font,
            text="",
            color=GRAY,
            x=65,
            y=115,
            scale=2
        )
        self.group.append(self.status_label_part_two)

        # Show the group
        self.display.root_group = self.group

    def update_readings(self, co2: int, temperature: float, humidity: float):
        """Update sensor readings on display."""
        # CO2 with color coding
        self.co2_value.text = f"{co2} ppm"
        self.co2_value.color = get_co2_color(co2)

        # Temperature
        self.temp_value.text = f"{temperature:.1f} C"

        # Humidity
        self.hum_value.text = f"{humidity:.1f} %"

    def set_status(self, text: str, text_two:str="", color: int = GRAY):
        """Update status line."""
        self.status_label.text = text
        self.status_label_part_two.text = text_two
        self.status_label.color = color
        self.status_label_part_two.color = color

    def set_mqtt_status(self, text: str, color: int = GRAY):
        """Update MQTT status row."""
        self.mqtt_value.text = text
        self.mqtt_value.color = color

    def show_mqtt_status(self, configured: bool, connected: bool):
        """Show MQTT status based on configuration and connection."""
        if not configured:
            self.set_mqtt_status("OFF", GRAY)
        elif connected:
            self.set_mqtt_status("OK", GREEN)
        else:
            self.set_mqtt_status("WAIT", YELLOW)

    def show_connecting(self):
        """Show connecting status."""
        self.set_status("Connecting...", color=YELLOW)

    def show_connected(self, ip: str = ""):
        """Show connected status."""
        if ip:
            self.set_status("IP:", str(ip), color=GREEN)
        else:
            self.set_status("Connected", color=GREEN)

    def show_error(self, msg: str = "Error"):
        """Show error status."""
        self.set_status(msg, color=RED)

    def show_waiting_sensor(self):
        """Show waiting for sensor status."""
        self.set_status("Waiting for sensor...", color=YELLOW)
