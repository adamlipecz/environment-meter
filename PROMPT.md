I want to create a device to log CO2, Temp and Humidity

Hardware I have:
- Seeedstudio SCD41 CO2 sensor -> https://wiki.seeedstudio.com/Grove-CO2_&_Temperature_&_Humidity_Sensor-SCD41/
- ESP32-S3 TFT reverse feather -> https://www.adafruit.com/product/5691

Features:
- Read the CO2 sensor's RH, temp and CO2 data, and send it to MQTT
- Display these values on the screen
- If the connection is OK the onboard multicolor LED is green, if it is not turn it red

Tech:
- setting the WiFi SSID, password, MQTT broker's address over usb-serial

Questions:
- recommend tech stack

Developer experience:
- create build and deploy scripts