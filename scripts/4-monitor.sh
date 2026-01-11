#!/bin/bash
#
# Monitor serial output from the device (auto-reconnect)
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
VENV_DIR="$PROJECT_DIR/.venv"
PYTHON="$VENV_DIR/bin/python"

if [ ! -x "$PYTHON" ]; then
    SYSTEM_PYTHON="$(command -v python3 || true)"
    if [ -z "$SYSTEM_PYTHON" ]; then
        echo -e "${RED}Error: python3 not found!${NC}"
        echo "Install Python 3 to use this monitor."
        exit 1
    fi

    echo -e "${YELLOW}Creating virtual environment...${NC}"
    "$SYSTEM_PYTHON" -m venv "$VENV_DIR"
fi

if ! "$PYTHON" -c "import serial" &> /dev/null; then
    echo -e "${YELLOW}Installing dependencies (pyserial)...${NC}"
    "$PYTHON" -m pip install --upgrade pip >/dev/null
    "$PYTHON" -m pip install pyserial
fi

exec "$PYTHON" "$SCRIPT_DIR/src/monitor.py" "$@"
