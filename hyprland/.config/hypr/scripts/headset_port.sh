#!/usr/bin/env bash
# ~/.config/hypr/scripts/headset_port.sh
# Headset microphone auto-switching for the 3.5mm combo jack:
# - headset plugged in -> switch the built-in source to its Headset
#   Microphone port as soon as the jack reports it available
# - headset unplugged  -> fall back to the Internal Microphone port
# Works with both PulseAudio and PipeWire (pipewire-pulse) through pactl,
# and only acts when the jack availability changes, so manual port choices
# made while the plug state stays the same are preserved.

set -u

poll_interval=1

command -v pactl >/dev/null 2>&1 || exit 0

# Print "<source> <port>" for the first port whose description matches the
# given regex and the jack reports it available; ports stuck at
# "availability unknown" are treated as unavailable
find_port() {
    pactl list sources 2>/dev/null | awk -v want="$1" '
        /^\tName:/ {
            src = $2
            skip = (src ~ /\.monitor$/)
        }
        /^\t\t[^ \t].*: / {
            line = $0
            sub(/^\t+/, "", line)
            port = line
            sub(/: .*/, "", port)
            desc = line
            sub(/^[^:]*: /, "", desc)
            if (!skip && desc ~ want &&
                line ~ /available/ &&
                line !~ /not available/ &&
                line !~ /availability unknown/) {
                print src, port
                exit
            }
        }
    '
}

current=""

while true; do
    target="$(find_port "Headset Microphone|Headphone Microphone")"
    [ -n "$target" ] || target="$(find_port "Internal Microphone")"
    if [ -n "$target" ] && [ "$target" != "$current" ]; then
        if pactl set-source-port "${target%% *}" "${target#* }" >/dev/null 2>&1; then
            current="$target"
        fi
    fi
    sleep "$poll_interval"
done
