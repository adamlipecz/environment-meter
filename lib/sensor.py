"""SCD41 CO2, Temperature & Humidity Sensor Module"""

import time
import board
import busio
import adafruit_scd4x


class EnvironmentSensor:
    """Wrapper for SCD41 sensor with caching."""

    def __init__(self):
        self.i2c = busio.I2C(board.SCL, board.SDA, frequency=100000)
        self.scd4x = adafruit_scd4x.SCD4X(self.i2c)
        self._co2 = 0
        self._temperature = 0.0
        self._humidity = 0.0
        self._last_read = 0
        self._started = False

    def start(self):
        """Start periodic measurements."""
        if not self._started:
            self.scd4x.start_periodic_measurement()
            self._started = True
            print("SCD41: Started periodic measurement")

    def stop(self):
        """Stop measurements."""
        if self._started:
            self.scd4x.stop_periodic_measurement()
            self._started = False

    def update(self) -> bool:
        """
        Check for new data and update cached values.
        Returns True if new data was available.
        """
        if not self._started:
            self.start()

        if self.scd4x.data_ready:
            self._co2 = self.scd4x.CO2
            self._temperature = self.scd4x.temperature
            self._humidity = self.scd4x.relative_humidity
            self._last_read = time.monotonic()
            return True
        return False

    @property
    def co2(self) -> int:
        """CO2 concentration in ppm."""
        return self._co2

    @property
    def temperature(self) -> float:
        """Temperature in Celsius."""
        return self._temperature

    @property
    def humidity(self) -> float:
        """Relative humidity in percent."""
        return self._humidity

    @property
    def has_data(self) -> bool:
        """Returns True if we have received at least one reading."""
        return self._last_read > 0

    def get_readings(self) -> dict:
        """Get all readings as a dictionary."""
        return {
            "co2": self._co2,
            "temperature": round(self._temperature, 1),
            "humidity": round(self._humidity, 1),
        }
