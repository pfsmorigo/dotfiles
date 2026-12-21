#!/usr/bin/env bash
# ~/.config/waybar/scripts/disk.sh
# Reads the root filesystem usage and outputs Waybar JSON with a CSS class for
# the usage level (idle, low, medium, high, critical) so style.css can swap
# drive SVG icons.
# By default shows only the SVG icon; left-click (--toggle) expands/collapses
# the free space next to the icon.

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-disk-expanded"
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
    pkill -RTMIN+17 waybar 2>/dev/null || true
    exit 0
fi

humanize_bytes() {
    awk -v b="$1" 'BEGIN {
        if (b >= 1099511627776) printf "%.1fTiB", b / 1099511627776;
        else if (b >= 1073741824) printf "%.1fGiB", b / 1073741824;
        else if (b >= 1048576) printf "%.1fMiB", b / 1048576;
        else printf "%.1fKiB", b / 1024;
    }'
}

stats=$(df -B1 --output=used,avail,size / 2>/dev/null | awk 'NR==2 { print $1, $2, $3 }')

if [ -z "$stats" ]; then
    emit_json "$zero_width_space" "Disk information unavailable" "idle"
    exit 0
fi

read -r used_b avail_b total_b <<< "$stats"

if [ "$total_b" -eq 0 ]; then
    emit_json "$zero_width_space" "Disk information unavailable" "idle"
    exit 0
fi

pct=$(awk -v u="$used_b" -v t="$total_b" 'BEGIN { printf "%d", (u / t) * 100 }')

if [ "$pct" -ge 95 ]; then
    level="critical"
elif [ "$pct" -ge 85 ]; then
    level="high"
elif [ "$pct" -ge 60 ]; then
    level="medium"
elif [ "$pct" -ge 30 ]; then
    level="low"
else
    level="idle"
fi

used_h=$(humanize_bytes "$used_b")
free_h=$(humanize_bytes "$avail_b")
total_h=$(humanize_bytes "$total_b")
free_pct=$((100 - pct))
status_line="/: ${free_h} free (${free_pct}% free)"$'\n'"${used_h} used of ${total_h} (${pct}%)"

if [ -f "$state_file" ]; then
    text="${free_h}"
    tooltip="${status_line}"$'\n'"Left-click: collapse"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${status_line}"$'\n'"Left-click: expand"
    emit_json "$text" "$tooltip" "$level"
fi
