#!/usr/bin/env bash
# ~/.config/hypr/scripts/lid_switch.sh
# Laptop lid handling with i3-like behavior:
# - Lid closed while another monitor is active: disable eDP-1. Removing it
#   from the layout makes Hyprland move its workspaces and windows to the
#   remaining monitor(s).
# - Lid open: restore eDP-1 with the settings from hyprland.conf (hyprctl
#   keyword overrides survive hyprctl reload, so restore explicitly).
# Polls the ACPI lid state, so it keeps working across suspend/resume.

set -u

laptop_output="eDP-1"
# Must match the eDP-1 monitor entry in hyprland.conf
laptop_spec="preferred,auto,1.67"
poll_interval=1

# Nothing to watch on hosts without a lid (desktops)
ls /proc/acpi/button/lid/*/state >/dev/null 2>&1 || exit 0

lid_closed() {
    local state
    for state in /proc/acpi/button/lid/*/state; do
        [ -r "$state" ] || continue
        grep -qi 'state:.*closed' "$state" && return 0
    done
    return 1
}

active_monitors() {
    if command -v jq >/dev/null 2>&1; then
        hyprctl monitors -j 2>/dev/null | jq -r '.[].name' 2>/dev/null
    else
        hyprctl monitors 2>/dev/null | awk '/^Monitor/ {print $2}'
    fi
}

while true; do
    monitors="$(active_monitors)"
    if [ -n "$monitors" ]; then
        if printf '%s\n' "$monitors" | grep -qx "$laptop_output"; then
            # Fold the laptop display away only when another screen keeps
            # the session usable
            if lid_closed && printf '%s\n' "$monitors" | grep -vx "$laptop_output" | grep -q .; then
                hyprctl keyword monitor "$laptop_output,disable" >/dev/null 2>&1
            fi
        elif ! lid_closed; then
            hyprctl keyword monitor "$laptop_output,$laptop_spec" >/dev/null 2>&1
        fi
    fi
    sleep "$poll_interval"
done
