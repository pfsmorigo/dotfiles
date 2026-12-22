#!/usr/bin/env bash
# ~/.config/waybar/scripts/load.sh
# Reads the system load average and outputs Waybar JSON with a CSS class for
# the load level (idle, low, medium, high, critical) relative to the CPU core
# count so style.css can swap CPU chip SVG icons.
# The load readout is always emitted; style.css keeps the module icon-only and
# reveals the text on hover.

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

if [ -r /proc/loadavg ]; then
    read -r load1 load5 load15 _ < /proc/loadavg
else
    emit_json "" "Load average unavailable" "idle"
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

emit_json "$load1" "$status_line" "$level"
