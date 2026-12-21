#!/usr/bin/env bash
# ~/.config/waybar/scripts/battery.sh
# Reads the battery power supply and outputs Waybar JSON with a CSS class for
# the charge level (critical, low, medium, high, full) or the charging state
# so style.css can swap battery SVG icons.
# By default shows only the SVG icon; left-click (--toggle) expands/collapses
# the percentage (and charge/discharge time) next to the icon.
# Hidden automatically on hosts without a battery (like check_updates.sh).

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-battery-expanded"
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
    pkill -RTMIN+13 waybar 2>/dev/null || true
    exit 0
fi

find_battery() {
    local supply type
    for supply in /sys/class/power_supply/*; do
        [ -r "$supply/type" ] && [ -r "$supply/capacity" ] || continue
        type=$(<"$supply/type")
        if [ "$type" = "Battery" ]; then
            echo "$supply"
            return 0
        fi
    done
    return 1
}

battery="$(find_battery || true)"

if [ -z "$battery" ]; then
    emit_json "" "Battery unavailable" "absent"
    exit 0
fi

capacity=$(<"$battery/capacity")
capacity=$((capacity > 100 ? 100 : capacity))
status=$([ -r "$battery/status" ] && cat "$battery/status" || echo "Unknown")

if [ "$status" = "Charging" ]; then
    level="charging"
elif [ "$capacity" -ge 100 ] || [ "$status" = "Full" ] || [ "$status" = "Not charging" ]; then
    level="full"
elif [ "$capacity" -le 15 ]; then
    level="critical"
elif [ "$capacity" -le 30 ]; then
    level="low"
elif [ "$capacity" -le 60 ]; then
    level="medium"
elif [ "$capacity" -le 85 ]; then
    level="high"
else
    level="full"
fi

time_text=""
time_file="$battery/time_to_empty_now"
if [ "$level" = "charging" ]; then
    time_file="$battery/time_to_full_now"
fi
if [ -r "$time_file" ]; then
    time_seconds=$(<"$time_file")
    if [ "$time_seconds" -gt 0 ] 2>/dev/null; then
        time_text=" ($((time_seconds / 3600))h $(((time_seconds % 3600) / 60))m)"
    fi
fi

status_line="${capacity}% (${status})${time_text}"

if [ -f "$state_file" ]; then
    if [ "$level" = "charging" ]; then
        text="⚡ ${capacity}%"
    else
        text="${capacity}%"
    fi
    tooltip="${status_line}"$'\n'"Left-click: collapse"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${status_line}"$'\n'"Left-click: expand"
    emit_json "$text" "$tooltip" "$level"
fi
