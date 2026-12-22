#!/usr/bin/env bash
# ~/.config/waybar/scripts/swap.sh
# Reads /proc/meminfo and outputs Waybar JSON with a CSS class for the swap
# usage level (idle, low, medium, high, critical) so style.css can swap swap
# SVG icons.
# The percentage readout is always emitted; style.css keeps the module
# icon-only and reveals the text on hover.

set -euo pipefail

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

humanize_kb() {
    awk -v kb="$1" 'BEGIN {
        if (kb >= 1073741824) printf "%.1fTiB", kb / 1073741824;
        else if (kb >= 1048576) printf "%.1fGiB", kb / 1048576;
        else if (kb >= 1024) printf "%.1fMiB", kb / 1024;
        else printf "%.1fKiB", kb;
    }'
}

if [ -r /proc/meminfo ]; then
    read -r total_kb free_kb < <(awk '
        /^SwapTotal:/ { total = $2 }
        /^SwapFree:/ { free = $2 }
        END { print total + 0, free + 0 }
    ' /proc/meminfo)
else
    emit_json "" "Swap information unavailable" "idle"
    exit 0
fi

if [ "$total_kb" -eq 0 ]; then
    status_line="Swap: none"
    level="idle"
    pct=0
else
    used_kb=$((total_kb - free_kb))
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
    status_line="Swap: ${used_h} used of ${total_h} (${pct}%)"
fi

emit_json "${pct}%" "$status_line" "$level"
