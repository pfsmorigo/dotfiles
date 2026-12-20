#!/usr/bin/env bash
# ~/.config/waybar/scripts/volume.sh
# Separate Waybar audio output (sink) and input (source) volume helper using
# WirePlumber (wpctl) with a PulseAudio (pactl) fallback.
# Emits Waybar JSON with level classes (muted, low, medium, high, over) so
# style.css swaps SVG icons. Icon-only by default; left-click (--toggle)
# expands/collapses the numeric percentage.
#
# Usage:
#   volume.sh out|in [--toggle|--mute|--up|--down]

set -euo pipefail

mode="${1:-out}"
action="${2:-}"

case "$mode" in
    out)
        wp_target="@DEFAULT_AUDIO_SINK@"
        pa_kind="sink"
        pa_target="@DEFAULT_SINK@"
        signal=11
        label="Output"
        ;;
    in)
        wp_target="@DEFAULT_AUDIO_SOURCE@"
        pa_kind="source"
        pa_target="@DEFAULT_SOURCE@"
        signal=12
        label="Input"
        ;;
    *)
        echo "Usage: $0 out|in [--toggle|--mute|--up|--down]" >&2
        exit 1
        ;;
esac

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-volume-${mode}-expanded"
zero_width_space=$'\u200b'

notify_waybar() {
    pkill "-RTMIN+${signal}" waybar 2>/dev/null || true
}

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

case "$action" in
    --toggle)
        if [ -f "$state_file" ]; then
            rm -f "$state_file"
        else
            : > "$state_file"
        fi
        notify_waybar
        exit 0
        ;;
    --mute)
        if command -v wpctl >/dev/null 2>&1; then
            wpctl set-mute "$wp_target" toggle >/dev/null 2>&1 || true
        elif command -v pactl >/dev/null 2>&1; then
            pactl "set-${pa_kind}-mute" "$pa_target" toggle >/dev/null 2>&1 || true
        fi
        notify_waybar
        exit 0
        ;;
    --up)
        if command -v wpctl >/dev/null 2>&1; then
            wpctl set-volume -l 1 "$wp_target" 5%+ >/dev/null 2>&1 || true
        elif command -v pactl >/dev/null 2>&1; then
            pactl "set-${pa_kind}-volume" "$pa_target" +5% >/dev/null 2>&1 || true
        fi
        notify_waybar
        exit 0
        ;;
    --down)
        if command -v wpctl >/dev/null 2>&1; then
            wpctl set-volume "$wp_target" 5%- >/dev/null 2>&1 || true
        elif command -v pactl >/dev/null 2>&1; then
            pactl "set-${pa_kind}-volume" "$pa_target" -5% >/dev/null 2>&1 || true
        fi
        notify_waybar
        exit 0
        ;;
    "")
        ;;
    *)
        echo "Unknown action: $action" >&2
        exit 1
        ;;
esac

vol=""
muted=0
device=""

if command -v wpctl >/dev/null 2>&1; then
    if out=$(LC_ALL=C wpctl get-volume "$wp_target" 2>/dev/null) && [[ "$out" =~ Volume:[[:space:]]*([0-9]+(\.[0-9]+)?) ]]; then
        vol=$(LC_ALL=C awk -v v="${BASH_REMATCH[1]}" 'BEGIN { printf "%d", (v * 100) + 0.5 }')
        if [[ "$out" == *"[MUTED]"* ]]; then
            muted=1
        fi
        inspect=$(LC_ALL=C wpctl inspect "$wp_target" 2>/dev/null || true)
        device=$(awk -F'"' '
            /node\.description = / { desc=$2 }
            /node\.nick = / { nick=$2 }
            END { print (desc != "" ? desc : nick) }
        ' <<< "$inspect")
    fi
elif command -v pactl >/dev/null 2>&1; then
    if out=$(LC_ALL=C pactl "get-${pa_kind}-volume" "$pa_target" 2>/dev/null) && [[ "$out" =~ ([0-9]+)% ]]; then
        vol="${BASH_REMATCH[1]}"
        mute_out=$(LC_ALL=C pactl "get-${pa_kind}-mute" "$pa_target" 2>/dev/null || true)
        if [[ "$mute_out" == *"yes"* ]]; then
            muted=1
        fi
    fi
fi

if [ -z "$vol" ]; then
    emit_json "$zero_width_space" "${label}: audio unavailable" "muted"
    exit 0
fi

if [ "$muted" -eq 1 ] || [ "$vol" -eq 0 ]; then
    level="muted"
elif [ "$vol" -gt 100 ]; then
    level="over"
elif [ "$vol" -ge 67 ]; then
    level="high"
elif [ "$vol" -ge 34 ]; then
    level="medium"
else
    level="low"
fi

if [ "$muted" -eq 1 ]; then
    status_line="${label}: Muted (${vol}%)"
else
    status_line="${label}: ${vol}%"
fi

if [ -n "$device" ]; then
    status_line="${status_line} — ${device}"
fi

if [ -f "$state_file" ]; then
    if [ "$muted" -eq 1 ]; then
        text="Muted"
    else
        text="${vol}%"
    fi
    tooltip="${status_line}"$'\n'"Left-click: collapse | Middle-click: mute"$'\n'"Right-click: pavucontrol | Scroll: ±5%"
    emit_json "$text" "$tooltip" "$level" "expanded"
else
    text="$zero_width_space"
    tooltip="${status_line}"$'\n'"Left-click: expand | Middle-click: mute"$'\n'"Right-click: pavucontrol | Scroll: ±5%"
    emit_json "$text" "$tooltip" "$level"
fi
