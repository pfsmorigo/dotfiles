#!/usr/bin/env bash
# ~/.config/waybar/scripts/vms.sh
# Lists running libvirt (QEMU/KVM) VMs and outputs Waybar JSON.
# Hidden automatically when no VMs are running.
# With --toggle, flips the expanded/collapsed state used by the module
# and signals Waybar to re-run the script.

set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/waybar-vms-expanded"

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

if [ "${1:-}" = "--toggle" ]; then
    if [ -f "$state_file" ]; then
        rm -f "$state_file"
    else
        : > "$state_file"
    fi
    pkill -RTMIN+9 waybar 2>/dev/null || true
    exit 0
fi

mapfile -t running < <(virsh list --state-running --name 2>/dev/null | sed '/^$/d')

if [ "${#running[@]}" -eq 0 ]; then
    rm -f "$state_file"
    emit_json "" "No VMs running" "none"
    exit 0
fi

tooltip="${#running[@]} running VM(s)"
for name in "${running[@]}"; do
    tooltip="${tooltip}"$'\n'"• ${name}"
done

if [ -f "$state_file" ]; then
    text="🖥️ ${running[*]}"
    tooltip="${tooltip}"$'\n\n'"Left-click: collapse | Right-click: virt-manager"
else
    text="🖥️ ${#running[@]}"
    tooltip="${tooltip}"$'\n\n'"Left-click: expand | Right-click: virt-manager"
fi

emit_json "$text" "$tooltip" "running"
