#!/usr/bin/env bash
# ~/.config/waybar/scripts/temperature.sh
# Reads the CPU/system thermal sensor and outputs Waybar JSON with a CSS class
# for the temperature level (cold, cool, warm, hot, critical) so style.css can
# swap thermometer SVG icons.
# By default shows only the SVG icon; left-click (--toggle) expands/collapses
# the numeric temperature next to the icon.

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-temperature-expanded"
zero_width_space=$'\u200b'

emit_json() {
    local text="$1"
    local tooltip="$2"
    shift 2
    if command -v jq >/dev/null 2>&1; then
        jq -nc --arg text "$text" --arg tooltip "$tooltip" \
            '{text: $text, tooltip: $tooltip, class: $ARGS.positional}' \
            --args "$@"
    else
        python3 -c 'import json, sys; print(json.dumps({"text": sys.argv[1], "tooltip": sys.argv[2], "class": sys.argv[3:]}))' \
            "$text" "$tooltip" "$@"
    fi
}

if [ "${1:-}" = "--toggle" ]; then
    if [ -f "$state_file" ]; then
        rm -f "$state_file"
    else
        : > "$state_file"
    fi
    pkill -RTMIN+10 waybar 2>/dev/null || true
    exit 0
fi

sensor_path=""
sensor_label=""

find_sensor() {
    if [ -n "${WAYBAR_TEMP_PATH:-}" ] && [ -r "$WAYBAR_TEMP_PATH" ]; then
        sensor_path="$WAYBAR_TEMP_PATH"
        sensor_label="$(basename "$(dirname "$WAYBAR_TEMP_PATH")")"
        return 0
    fi

    # Prefer CPU package thermal zone when available (e.g. Intel laptops)
    local zone type
    for zone in /sys/class/thermal/thermal_zone*; do
        [ -r "$zone/type" ] && [ -r "$zone/temp" ] || continue
        type=$(<"$zone/type")
        if [ "$type" = "x86_pkg_temp" ]; then
            sensor_path="$zone/temp"
            sensor_label="$type"
            return 0
        fi
    done

    # Next, check standard CPU hwmon drivers
    local hwmon name
    for hwmon in /sys/class/hwmon/hwmon*; do
        [ -r "$hwmon/name" ] && [ -r "$hwmon/temp1_input" ] || continue
        name=$(<"$hwmon/name")
        case "$name" in
            coretemp|k10temp|zenpower|cpu_thermal)
                sensor_path="$hwmon/temp1_input"
                sensor_label="$name"
                return 0
                ;;
        esac
    done

    # Fall back to Waybar's default (thermal_zone0) or first readable zone
    if [ -r /sys/class/thermal/thermal_zone0/temp ]; then
        sensor_path="/sys/class/thermal/thermal_zone0/temp"
        sensor_label=$([ -r /sys/class/thermal/thermal_zone0/type ] && cat /sys/class/thermal/thermal_zone0/type || echo "thermal_zone0")
        return 0
    fi

    for zone in /sys/class/thermal/thermal_zone*; do
        if [ -r "$zone/temp" ]; then
            sensor_path="$zone/temp"
            sensor_label=$([ -r "$zone/type" ] && cat "$zone/type" || basename "$zone")
            return 0
        fi
    done

    return 1
}

if ! find_sensor; then
    emit_json "$zero_width_space" "Temperature sensor unavailable" "cold"
    exit 0
fi

raw=$(<"$sensor_path")
temp_c=$(( (raw + 500) / 1000 ))

if [ "$temp_c" -ge 80 ]; then
    level="critical"
elif [ "$temp_c" -ge 70 ]; then
    level="hot"
elif [ "$temp_c" -ge 55 ]; then
    level="warm"
elif [ "$temp_c" -ge 40 ]; then
    level="cool"
else
    level="cold"
fi

if [ -f "$state_file" ]; then
    text="${temp_c}°C"
    tooltip="${temp_c}°C (${sensor_label})"$'\n'"Left-click: collapse"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${temp_c}°C (${sensor_label})"$'\n'"Left-click: expand"
    emit_json "$text" "$tooltip" "$level"
fi
