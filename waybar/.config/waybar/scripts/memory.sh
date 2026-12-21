#!/usr/bin/env bash
# ~/.config/waybar/scripts/memory.sh
# Reads /proc/meminfo and outputs Waybar JSON with a CSS class for the RAM
# usage level (idle, low, medium, high, critical) so style.css can swap DIMM
# SVG icons.
# By default shows only the SVG icon; left-click (--toggle) expands/collapses
# the used percentage next to the icon.

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-memory-expanded"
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
    pkill -RTMIN+15 waybar 2>/dev/null || true
    exit 0
fi

humanize_kb() {
    awk -v kb="$1" 'BEGIN {
        if (kb >= 1073741824) printf "%.1fTiB", kb / 1073741824;
        else if (kb >= 1048576) printf "%.1fGiB", kb / 1048576;
        else if (kb >= 1024) printf "%.1fMiB", kb / 1024;
        else printf "%.1fKiB", kb;
    }'
}

if [ -r /proc/meminfo ]; then
    read -r total_kb avail_kb < <(awk '
        /^MemTotal:/ { total = $2 }
        /^MemAvailable:/ { avail = $2 }
        /^MemFree:/ { if (avail == "") avail = $2 }
        END { print total + 0, avail + 0 }
    ' /proc/meminfo)
else
    emit_json "$zero_width_space" "Memory information unavailable" "idle"
    exit 0
fi

if [ "$total_kb" -eq 0 ]; then
    emit_json "$zero_width_space" "Memory information unavailable" "idle"
    exit 0
fi

used_kb=$((total_kb - avail_kb))
pct=$(awk -v u="$used_kb" -v t="$total_kb" 'BEGIN { printf "%d", (u / t) * 100 }')

if [ "$pct" -ge 90 ]; then
    level="critical"
elif [ "$pct" -ge 75 ]; then
    level="high"
elif [ "$pct" -ge 50 ]; then
    level="medium"
elif [ "$pct" -ge 25 ]; then
    level="low"
else
    level="idle"
fi

used_h=$(humanize_kb "$used_kb")
total_h=$(humanize_kb "$total_kb")
status_line="RAM: ${used_h} used of ${total_h} (${pct}%)"

if [ -f "$state_file" ]; then
    text="${pct}%"
    tooltip="${status_line}"$'\n'"Left-click: collapse"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${status_line}"$'\n'"Left-click: expand"
    emit_json "$text" "$tooltip" "$level"
fi
