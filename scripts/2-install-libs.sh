#!/bin/bash
#
# Install required CircuitPython libraries
# Downloads from Adafruit CircuitPython Bundle
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# CircuitPython version (update as needed)
CP_VERSION="10.x"
BUNDLE_VERSION="20260108"  # Update to latest from https://circuitpython.org/libraries

# Required libraries
LIBS=(
    "adafruit_scd4x.mpy"
    "adafruit_display_text"
    "adafruit_minimqtt"
    "adafruit_connection_manager.mpy"
    "adafruit_ticks.mpy"
    "neopixel.mpy"
)

# Find the CIRCUITPY drive
find_circuitpy() {
    if [ -d "/Volumes/CIRCUITPY" ]; then
        echo "/Volumes/CIRCUITPY"
        return 0
    fi
    if [ -d "/media/$USER/CIRCUITPY" ]; then
        echo "/media/$USER/CIRCUITPY"
        return 0
    fi
    if [ -d "/run/media/$USER/CIRCUITPY" ]; then
        echo "/run/media/$USER/CIRCUITPY"
        return 0
    fi
    mount | grep CIRCUITPY | awk '{print $3}' | head -1
}

CIRCUITPY=$(find_circuitpy)

if [ -z "$CIRCUITPY" ] || [ ! -d "$CIRCUITPY" ]; then
    echo -e "${RED}Error: CIRCUITPY drive not found!${NC}"
    exit 1
fi

echo -e "${GREEN}Found CIRCUITPY at: ${CIRCUITPY}${NC}"

# Create temp directory
TMPDIR=$(mktemp -d)
trap "rm -rf $TMPDIR" EXIT

# Download bundle
BUNDLE_URL="https://github.com/adafruit/Adafruit_CircuitPython_Bundle/releases/download/${BUNDLE_VERSION}/adafruit-circuitpython-bundle-${CP_VERSION}-mpy-${BUNDLE_VERSION}.zip"
BUNDLE_ZIP="$TMPDIR/bundle.zip"

echo -e "${YELLOW}Downloading CircuitPython library bundle...${NC}"
echo "URL: $BUNDLE_URL"

if command -v curl &> /dev/null; then
    curl -L -o "$BUNDLE_ZIP" "$BUNDLE_URL"
elif command -v wget &> /dev/null; then
    wget -O "$BUNDLE_ZIP" "$BUNDLE_URL"
else
    echo -e "${RED}Error: curl or wget required${NC}"
    exit 1
fi

echo -e "${YELLOW}Extracting bundle...${NC}"
unzip -q "$BUNDLE_ZIP" -d "$TMPDIR"

BUNDLE_DIR="$TMPDIR/adafruit-circuitpython-bundle-${CP_VERSION}-mpy-${BUNDLE_VERSION}/lib"

if [ ! -d "$BUNDLE_DIR" ]; then
    echo -e "${RED}Error: Bundle extraction failed${NC}"
    echo "Contents of $TMPDIR:"
    ls -la "$TMPDIR"
    exit 1
fi

# Create lib directory
mkdir -p "$CIRCUITPY/lib"

# Copy required libraries
echo -e "${YELLOW}Installing libraries...${NC}"
for lib in "${LIBS[@]}"; do
    src="$BUNDLE_DIR/$lib"
    if [ -e "$src" ]; then
        echo "  Installing: $lib"
        cp -r "$src" "$CIRCUITPY/lib/"
    else
        echo -e "${RED}  Warning: $lib not found in bundle${NC}"
    fi
done

sync

echo ""
echo -e "${GREEN}Library installation complete!${NC}"
echo ""
echo "Installed libraries:"
ls -la "$CIRCUITPY/lib/"
echo ""
echo "Now run ./scripts/3-deploy.sh to deploy your code."
