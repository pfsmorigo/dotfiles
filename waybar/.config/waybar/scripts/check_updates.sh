#!/usr/bin/env bash
# ~/.config/waybar/scripts/check_updates.sh
# Checks pending APT updates and outputs Waybar JSON.
# Hidden automatically when 0 updates are pending.

set -euo pipefail

emit_json() {
    local text="$1"
    local tooltip="$2"
    local class="$3"
    if command -v jq >/dev/null 2>&1; then
        jq -nc --arg text "$text" --arg tooltip "$tooltip" --arg class "$class" \
            '{text: $text, tooltip: $tooltip, class: $class}'
    else
        python3 -c 'import json, sys; print(json.dumps({"text": sys.argv[1], "tooltip": sys.argv[2], "class": sys.argv[3]}))' \
            "$text" "$tooltip" "$class"
    fi
}

packages=()
if command -v apt >/dev/null 2>&1; then
    mapfile -t packages < <(LC_ALL=C apt list --upgradable 2>/dev/null | awk -F/ 'NR>1 && NF>1 {print $1}')
fi

count="${#packages[@]}"
security=0

if [ -x /usr/lib/update-notifier/apt-check ]; then
    check_out=$(/usr/lib/update-notifier/apt-check 2>&1 || true)
    if [[ "$check_out" =~ ^([0-9]+)\;([0-9]+)$ ]]; then
        apt_total="${BASH_REMATCH[1]}"
        security="${BASH_REMATCH[2]}"
        if [ "$count" -eq 0 ] && [ "$apt_total" -gt 0 ]; then
            count="$apt_total"
        fi
    fi
fi

if [ "$count" -eq 0 ]; then
    emit_json "" "System is up to date" "updated"
    exit 0
fi

max_preview=15
tooltip="${count} pending update(s)"
if [ "$security" -gt 0 ]; then
    tooltip="${tooltip} (${security} security)"
fi

if [ "${#packages[@]}" -gt 0 ]; then
    tooltip="${tooltip}"$'\n'
    shown=0
    for pkg in "${packages[@]}"; do
        if [ "$shown" -ge "$max_preview" ]; then
            remaining=$(( ${#packages[@]} - max_preview ))
            tooltip="${tooltip}"$'\n'"… and ${remaining} more"
            break
        fi
        tooltip="${tooltip}"$'\n'"• ${pkg}"
        shown=$((shown + 1))
    done
fi

tooltip="${tooltip}"$'\n\n'"Left-click: upgrade | Right-click: refresh"

if [ "$security" -gt 0 ]; then
    class="security"
else
    class="pending"
fi

emit_json "📦 ${count}" "$tooltip" "$class"
