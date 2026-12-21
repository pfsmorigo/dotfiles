#!/usr/bin/env bash
# ~/.config/waybar/scripts/load.sh
# Reads the system load average and outputs Waybar JSON with a CSS class for
# the load level (idle, low, medium, high, critical) relative to the CPU core
# count so style.css can swap CPU chip SVG icons.
# By default shows only the SVG icon; left-click (--toggle) expands/collapses
# the 1-minute load next to the icon.

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-load-expanded"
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
    pkill -RTMIN+14 waybar 2>/dev/null || true
    exit 0
fi

if [ -r /proc/loadavg ]; then
    read -r load1 load5 load15 _ < /proc/loadavg
else
    emit_json "$zero_width_space" "Load average unavailable" "idle"
    exit 0
fi

if command -v nproc >/dev/null 2>&1; then
    cores=$(nproc)
else
    cores=$(grep -c '^processor' /proc/cpuinfo)
fi
[ "$cores" -gt 0 ] || cores=1

util=$(awk -v l="$load1" -v c="$cores" 'BEGIN { printf "%d", (l / c) * 100 }')

if [ "$util" -ge 150 ]; then
    level="critical"
elif [ "$util" -ge 100 ]; then
    level="high"
elif [ "$util" -ge 50 ]; then
    level="medium"
elif [ "$util" -ge 15 ]; then
    level="low"
else
    level="idle"
fi

status_line="Load average: ${load1} (1m) / ${load5} (5m) / ${load15} (15m) on ${cores} cores"

if [ -f "$state_file" ]; then
    text="${load1}"
    tooltip="${status_line}"$'\n'"Left-click: collapse"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${status_line}"$'\n'"Left-click: expand"
    emit_json "$text" "$tooltip" "$level"
fi
