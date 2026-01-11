#!/bin/bash
#
# Deploy script for Environment Meter
# Copies code and libraries to the CircuitPython device
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

prompt_yes_no() {
    local prompt="$1"
    local default="${2:-y}"
    local reply=""

    while true; do
        if [ "$default" = "y" ]; then
            printf "%s [Y/n] " "$prompt" >&2
            read -r reply
            reply="${reply:-y}"
        else
            printf "%s [y/N] " "$prompt" >&2
            read -r reply
            reply="${reply:-n}"
        fi

        case "$reply" in
            y|Y) return 0 ;;
            n|N) return 1 ;;
            *) echo "Please enter y or n." >&2 ;;
        esac
    done
}

sed_inplace() {
    local expr="$1"
    local file="$2"

    if [ "$(uname)" = "Darwin" ]; then
        sed -i '' "$expr" "$file"
    else
        sed -i "$expr" "$file"
    fi
}

strip_quotes() {
    local value="$1"
    value="${value%\"}"
    value="${value#\"}"
    echo "$value"
}

escape_sed_replacement() {
    printf '%s' "$1" | sed -e 's/[\\/&|]/\\&/g'
}

escape_toml_value() {
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

get_setting_value() {
    local file="$1"
    local key="$2"
    local value

    value=$(awk -v key="$key" '
        $0 ~ "^[[:space:]]*#?[[:space:]]*" key "[[:space:]]*=" {
            sub(/^[^=]*=/, "", $0)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", $0)
            gsub(/^\"|\"$/, "", $0)
            print $0
            exit
        }' "$file")

    echo "$value"
}

write_settings_file() {
    local file="$1"
    local wifi_ssid="$2"
    local wifi_password="$3"
    local mqtt_broker="$4"
    local mqtt_port="$5"
    local mqtt_topic="$6"
    local mqtt_user="$7"
    local mqtt_password="$8"
    local mqtt_user_line=""
    local mqtt_password_line=""

    wifi_ssid=$(escape_toml_value "$wifi_ssid")
    wifi_password=$(escape_toml_value "$wifi_password")
    mqtt_broker=$(escape_toml_value "$mqtt_broker")
    mqtt_topic=$(escape_toml_value "$mqtt_topic")
    mqtt_user=$(escape_toml_value "$mqtt_user")
    mqtt_password=$(escape_toml_value "$mqtt_password")

    if [ -n "$mqtt_user" ] || [ -n "$mqtt_password" ]; then
        mqtt_user_line="MQTT_USER = \"${mqtt_user}\""
        mqtt_password_line="MQTT_PASSWORD = \"${mqtt_password}\""
    else
        mqtt_user_line="# MQTT_USER = \"\""
        mqtt_password_line="# MQTT_PASSWORD = \"\""
    fi

    cat > "$file" <<EOF
# Environment Meter Configuration
# Managed by scripts/3-deploy.sh

# WiFi Configuration
CIRCUITPY_WIFI_SSID = "${wifi_ssid}"
CIRCUITPY_WIFI_PASSWORD = "${wifi_password}"

# MQTT Configuration
MQTT_BROKER = "${mqtt_broker}"
MQTT_PORT = ${mqtt_port}
MQTT_TOPIC = "${mqtt_topic}"
# Optional: MQTT authentication
${mqtt_user_line}
${mqtt_password_line}
EOF
}

set_setting_value() {
    local file="$1"
    local key="$2"
    local value="$3"
    local type="${4:-string}"
    local formatted=""
    local escaped=""

    value=$(strip_quotes "$value")

    if [ "$type" = "number" ]; then
        formatted="$value"
    else
        formatted="\"$value\""
    fi

    if grep -Eq "^[[:space:]]*#?[[:space:]]*$key[[:space:]]*=" "$file"; then
        escaped=$(escape_sed_replacement "$formatted")
        sed_inplace "s|^[[:space:]]*#?[[:space:]]*$key[[:space:]]*=.*|$key = $escaped|" "$file"
    else
        echo "$key = $formatted" >> "$file"
    fi
}

prompt_value() {
    local label="$1"
    local current="$2"
    local display="$current"
    local value=""

    if [ -z "$display" ]; then
        display="(not set)"
    fi

    printf "%s [%s]: " "$label" "$display" >&2
    read -r value
    if [ -z "$value" ]; then
        value="$current"
    fi
    echo "$value"
}

prompt_secret_value() {
    local label="$1"
    local current="$2"
    local display="(not set)"
    local value=""

    if [ -n "$current" ]; then
        display="(set)"
    fi

    printf "%s [%s]: " "$label" "$display" >&2
    read -r -s value
    printf "\n" >&2
    if [ -z "$value" ]; then
        value="$current"
    fi
    echo "$value"
}

show_settings_summary() {
    local file="$1"
    local wifi_ssid=""
    local wifi_password=""
    local mqtt_broker=""
    local mqtt_port=""
    local mqtt_topic=""
    local mqtt_user=""
    local mqtt_password=""
    local wifi_password_display="(not set)"
    local mqtt_password_display="(not set)"
    local mqtt_auth="no"
    local display_value=""

    wifi_ssid=$(get_setting_value "$file" "CIRCUITPY_WIFI_SSID")
    wifi_password=$(get_setting_value "$file" "CIRCUITPY_WIFI_PASSWORD")
    mqtt_broker=$(get_setting_value "$file" "MQTT_BROKER")
    mqtt_port=$(get_setting_value "$file" "MQTT_PORT")
    mqtt_topic=$(get_setting_value "$file" "MQTT_TOPIC")
    mqtt_user=$(get_setting_value "$file" "MQTT_USER")
    mqtt_password=$(get_setting_value "$file" "MQTT_PASSWORD")

    if [ -z "$mqtt_port" ]; then
        mqtt_port="1883"
    fi

    if [ -z "$mqtt_topic" ]; then
        mqtt_topic="environment"
    fi

    if [ -n "$wifi_password" ]; then
        wifi_password_display="(set)"
    fi

    if [ -n "$mqtt_password" ]; then
        mqtt_password_display="(set)"
    fi

    if [ -n "$mqtt_user" ] || [ -n "$mqtt_password" ]; then
        mqtt_auth="yes"
    fi

    display_value="$wifi_ssid"
    if [ -z "$display_value" ]; then
        display_value="(not set)"
    fi

    echo -e "${GREEN}Current settings.toml:${NC}"
    echo "  WiFi SSID:     $display_value"
    echo "  WiFi Password: $wifi_password_display"

    display_value="$mqtt_broker"
    if [ -z "$display_value" ]; then
        display_value="(not set)"
    fi
    echo "  MQTT Broker:   $display_value"
    echo "  MQTT Port:     $mqtt_port"
    echo "  MQTT Topic:    $mqtt_topic"
    echo "  MQTT Auth:     $mqtt_auth"

    if [ "$mqtt_auth" = "yes" ]; then
        display_value="$mqtt_user"
        if [ -z "$display_value" ]; then
            display_value="(not set)"
        fi
        echo "  MQTT User:     $display_value"
        echo "  MQTT Password: $mqtt_password_display"
    fi
}

confirm_setting_value() {
    local label="$1"
    local current="$2"
    local value_type="${3:-string}"
    local secret="${4:-no}"
    local display="$current"

    if [ "$secret" = "yes" ]; then
        if [ -n "$current" ]; then
            display="(set)"
        else
            display="(not set)"
        fi
    else
        if [ -z "$display" ]; then
            display="(not set)"
        fi
    fi

    if prompt_yes_no "Is ${label} up to date? (current: ${display})" "y"; then
        echo "$current"
        return
    fi

    if [ "$secret" = "yes" ]; then
        prompt_secret_value "$label" "$current"
        return
    fi

    if [ "$value_type" = "number" ]; then
        local value="$current"
        while true; do
            local shown="$value"
            local input=""
            if [ -z "$shown" ]; then
                shown="(not set)"
            fi
            printf "%s [%s]: " "$label" "$shown" >&2
            read -r input
            input="${input:-$value}"
            if [[ "$input" =~ ^[0-9]+$ ]]; then
                echo "$input"
                return
            fi
            echo -e "${RED}Please enter a numeric ${label}.${NC}" >&2
        done
    fi

    prompt_value "$label" "$current"
}

review_settings_interactive() {
    local file="$1"
    local wifi_ssid=""
    local wifi_password=""
    local mqtt_broker=""
    local mqtt_port=""
    local mqtt_topic=""
    local mqtt_user=""
    local mqtt_password=""

    echo -e "${YELLOW}Reviewing settings.toml...${NC}"

    wifi_ssid=$(get_setting_value "$file" "CIRCUITPY_WIFI_SSID")
    wifi_password=$(get_setting_value "$file" "CIRCUITPY_WIFI_PASSWORD")
    mqtt_broker=$(get_setting_value "$file" "MQTT_BROKER")
    mqtt_port=$(get_setting_value "$file" "MQTT_PORT")
    mqtt_topic=$(get_setting_value "$file" "MQTT_TOPIC")
    mqtt_user=$(get_setting_value "$file" "MQTT_USER")
    mqtt_password=$(get_setting_value "$file" "MQTT_PASSWORD")

    if [ -z "$mqtt_port" ]; then
        mqtt_port="1883"
    fi

    if [ -z "$mqtt_topic" ]; then
        mqtt_topic="environment"
    fi

    wifi_ssid=$(confirm_setting_value "WiFi SSID" "$wifi_ssid")
    wifi_password=$(confirm_setting_value "WiFi Password" "$wifi_password")
    mqtt_broker=$(confirm_setting_value "MQTT Broker" "$mqtt_broker")
    mqtt_port=$(confirm_setting_value "MQTT Port" "$mqtt_port" "number")
    mqtt_topic=$(confirm_setting_value "MQTT Topic" "$mqtt_topic")

    local mqtt_auth_enabled="no"
    local mqtt_auth_default="n"
    if [ -n "$mqtt_user" ] || [ -n "$mqtt_password" ]; then
        mqtt_auth_enabled="yes"
        mqtt_auth_default="y"
    fi

    if prompt_yes_no "Does MQTT need authentication? (current: ${mqtt_auth_enabled})" "$mqtt_auth_default"; then
        mqtt_user=$(confirm_setting_value "MQTT User" "$mqtt_user")
        mqtt_password=$(confirm_setting_value "MQTT Password" "$mqtt_password" "string" "yes")
    else
        mqtt_user=""
        mqtt_password=""
    fi

    write_settings_file \
        "$file" \
        "$wifi_ssid" \
        "$wifi_password" \
        "$mqtt_broker" \
        "$mqtt_port" \
        "$mqtt_topic" \
        "$mqtt_user" \
        "$mqtt_password"

    echo -e "${GREEN}settings.toml updated.${NC}"
}

# Find the CIRCUITPY drive
find_circuitpy() {
    # macOS
    if [ -d "/Volumes/CIRCUITPY" ]; then
        echo "/Volumes/CIRCUITPY"
        return 0
    fi

    # Linux
    if [ -d "/media/$USER/CIRCUITPY" ]; then
        echo "/media/$USER/CIRCUITPY"
        return 0
    fi

    if [ -d "/run/media/$USER/CIRCUITPY" ]; then
        echo "/run/media/$USER/CIRCUITPY"
        return 0
    fi

    # Check mounts
    mount | grep CIRCUITPY | awk '{print $3}' | head -1
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

PROJECT_SETTINGS_FILE="$PROJECT_DIR/settings.toml"
SETTINGS_TEMPLATE="$PROJECT_DIR/settings.toml.example"
SETTINGS_CREATED="no"

if [ ! -f "$PROJECT_SETTINGS_FILE" ]; then
    echo -e "${YELLOW}settings.toml not found in project. Creating from template...${NC}"
    cp "$SETTINGS_TEMPLATE" "$PROJECT_SETTINGS_FILE"
    SETTINGS_CREATED="yes"
    echo -e "${GREEN}Created $PROJECT_SETTINGS_FILE${NC}"
fi

show_settings_summary "$PROJECT_SETTINGS_FILE"

DEFAULT_UP_TO_DATE="y"
if [ "$SETTINGS_CREATED" = "yes" ]; then
    DEFAULT_UP_TO_DATE="n"
fi

if prompt_yes_no "Is settings.toml up to date?" "$DEFAULT_UP_TO_DATE"; then
    echo -e "${GREEN}Settings confirmed.${NC}"
else
    review_settings_interactive "$PROJECT_SETTINGS_FILE"
fi

CIRCUITPY=$(find_circuitpy)

if [ -z "$CIRCUITPY" ] || [ ! -d "$CIRCUITPY" ]; then
    echo -e "${RED}Error: CIRCUITPY drive not found!${NC}"
    echo "Make sure your ESP32-S3 is connected and in CircuitPython mode."
    echo ""
    echo "To enter CircuitPython mode:"
    echo "  1. Connect USB"
    echo "  2. Double-tap the reset button"
    echo "  3. Wait for CIRCUITPY drive to appear"
    exit 1
fi

echo -e "${GREEN}Found CIRCUITPY at: ${CIRCUITPY}${NC}"

# Create lib directory if it doesn't exist
mkdir -p "$CIRCUITPY/lib"

# Copy main code
echo -e "${GREEN}Copying code.py...${NC}"
cp "$PROJECT_DIR/src/code.py" "$CIRCUITPY/code.py"

# Copy library modules
echo -e "${GREEN}Copying library modules...${NC}"
cp "$PROJECT_DIR/lib/"*.py "$CIRCUITPY/lib/"

DEVICE_SETTINGS_FILE="$CIRCUITPY/settings.toml"
echo -e "${GREEN}Copying settings.toml to device...${NC}"
cp "$PROJECT_SETTINGS_FILE" "$DEVICE_SETTINGS_FILE"
ls -la "$DEVICE_SETTINGS_FILE"

# Sync to ensure writes complete
sync

echo ""
echo -e "${GREEN}Deploy complete!${NC}"
echo ""
echo "Files deployed:"
ls -la "$CIRCUITPY/code.py"
ls -la "$CIRCUITPY/lib/"*.py 2>/dev/null || true
echo ""
echo "The device should auto-reload. Check serial output with:"
echo "  ./scripts/4-monitor.sh"
