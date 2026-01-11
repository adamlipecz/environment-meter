#!/bin/bash
#
# Flash CircuitPython onto ESP32-S3 Reverse TFT Feather
#
# Prerequisites:
#   pip install esptool
#
# Usage:
#   ./scripts/1-flash-circuitpython.sh
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# CircuitPython version and board
CP_VERSION="10.0.3"
BOARD="adafruit_feather_esp32s3_reverse_tft"
FIRMWARE_URL="https://downloads.circuitpython.org/bin/${BOARD}/en_US/adafruit-circuitpython-${BOARD}-en_US-${CP_VERSION}.bin"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
FIRMWARE_DIR="$PROJECT_DIR/.firmware"
FIRMWARE_FILE="$FIRMWARE_DIR/circuitpython-${CP_VERSION}.bin"

echo -e "${CYAN}"
echo "╔════════════════════════════════════════════╗"
echo "║   CircuitPython Flasher for ESP32-S3       ║"
echo "║   Reverse TFT Feather                      ║"
echo "╚════════════════════════════════════════════╝"
echo -e "${NC}"

# Check for esptool
if ! command -v esptool.py &> /dev/null; then
    echo -e "${RED}Error: esptool.py not found!${NC}"
    echo ""
    echo "Install it with one of these methods:"
    echo ""
    echo "  # macOS with Homebrew (recommended):"
    echo "  brew install esptool"
    echo ""
    echo "  # Using pipx (isolated install):"
    echo "  brew install pipx && pipx install esptool"
    echo ""
    echo "  # Using pip with venv:"
    echo "  python3 -m venv ~/.venv/esptool"
    echo "  ~/.venv/esptool/bin/pip install esptool"
    echo "  export PATH=\"\$HOME/.venv/esptool/bin:\$PATH\""
    echo ""
    exit 1
fi

# Find serial port
find_serial() {
    # macOS - ESP32-S3 in bootloader mode
    for port in /dev/tty.usbmodem* /dev/cu.usbmodem*; do
        if [ -e "$port" ]; then
            echo "$port"
            return 0
        fi
    done

    # macOS - regular USB serial
    for port in /dev/tty.usbserial* /dev/cu.usbserial* /dev/tty.SLAB*; do
        if [ -e "$port" ]; then
            echo "$port"
            return 0
        fi
    done

    # Linux
    for port in /dev/ttyACM* /dev/ttyUSB*; do
        if [ -e "$port" ]; then
            echo "$port"
            return 0
        fi
    done

    return 1
}

# Download firmware if needed
download_firmware() {
    if [ -f "$FIRMWARE_FILE" ]; then
        echo -e "${GREEN}Firmware already downloaded: ${FIRMWARE_FILE}${NC}"
        return 0
    fi

    echo -e "${YELLOW}Downloading CircuitPython ${CP_VERSION}...${NC}"
    echo "URL: $FIRMWARE_URL"
    echo ""

    mkdir -p "$FIRMWARE_DIR"

    if command -v curl &> /dev/null; then
        curl -L -o "$FIRMWARE_FILE" "$FIRMWARE_URL"
    elif command -v wget &> /dev/null; then
        wget -O "$FIRMWARE_FILE" "$FIRMWARE_URL"
    else
        echo -e "${RED}Error: curl or wget required${NC}"
        exit 1
    fi

    if [ ! -f "$FIRMWARE_FILE" ]; then
        echo -e "${RED}Error: Download failed${NC}"
        exit 1
    fi

    echo -e "${GREEN}Downloaded successfully!${NC}"
}

# Main flow
echo -e "${YELLOW}Step 1: Checking for firmware...${NC}"
download_firmware
echo ""

echo -e "${YELLOW}Step 2: Put device in bootloader mode${NC}"
echo ""
echo "  1. Connect the ESP32-S3 via USB"
echo "  2. Hold the BOOT button"
echo "  3. While holding BOOT, press and release RESET"
echo "  4. Release BOOT button"
echo ""
echo "  The device should now be in bootloader mode."
echo "  (No drive will appear - that's normal)"
echo ""
read -p "Press Enter when ready to continue..."
echo ""

echo -e "${YELLOW}Step 3: Finding serial port...${NC}"
PORT=$(find_serial)

if [ -z "$PORT" ]; then
    echo -e "${RED}Error: No serial port found!${NC}"
    echo ""
    echo "Make sure:"
    echo "  - Device is connected via USB"
    echo "  - Device is in bootloader mode (BOOT + RESET)"
    echo "  - You have permissions to access serial ports"
    echo ""
    echo "On Linux, you may need:"
    echo "  sudo usermod -a -G dialout \$USER"
    echo "  (then log out and back in)"
    exit 1
fi

echo -e "${GREEN}Found port: ${PORT}${NC}"
echo ""

echo -e "${YELLOW}Step 4: Erasing flash...${NC}"
esptool.py --chip esp32s3 --port "$PORT" erase_flash
echo ""

echo -e "${YELLOW}Step 5: Flashing CircuitPython...${NC}"
esptool.py --chip esp32s3 --port "$PORT" write_flash -z 0x0 "$FIRMWARE_FILE"
echo ""

echo -e "${GREEN}╔════════════════════════════════════════════╗"
echo "║   Flash complete!                          ║"
echo "╚════════════════════════════════════════════╝${NC}"
echo ""
echo "The device will now reboot."
echo ""
echo "Next steps:"
echo "  1. Wait for CIRCUITPY drive to appear"
echo "  2. Run: ./scripts/2-install-libs.sh"
echo "  3. Run: ./scripts/3-deploy.sh"
echo "  4. Run: ./scripts/4-monitor.sh (to watch logs)"
echo ""
