#!/usr/bin/env bash
# ~/.config/waybar/scripts/launch.sh
# Monitor-aware waybar launcher for Hyprland.
#
# Layout selection:
# - One screen in use (laptop lid closed on an external display, or
#   single-screen hosts): full bar on every output except eDP-1
#   (config-single.jsonc)
# - Otherwise: full bar on eDP-1 plus the slim bar on the external display
#   (config.jsonc)
#
# Stays running for the whole session and restarts waybar whenever the active
# monitors change, so docking/undocking or opening/closing the lid switches
# layouts on the fly. Falls back to config.jsonc when Hyprland is unreachable
# (e.g. during session shutdown).

set -u

waybar_dir="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
laptop_output="eDP-1"
poll_interval=2

active_monitors() {
    if command -v jq >/dev/null 2>&1; then
        hyprctl monitors -j 2>/dev/null | jq -r '.[].name' 2>/dev/null
    else
        hyprctl monitors 2>/dev/null | awk '/^Monitor/ {print $2}'
    fi
}

lid_closed() {
    local state
    for state in /proc/acpi/button/lid/*/state; do
        [ -r "$state" ] || continue
        grep -qi 'state:[[:space:]]*closed' "$state" && return 0
    done
    return 1
}

select_config() {
    local monitors visible
    monitors="$(active_monitors)"
    [ -n "$monitors" ] || return 1

    # Screens actually in use: eDP-1 does not count while the lid is closed,
    # since Hyprland may keep it enabled even when it is off
    if lid_closed; then
        visible="$(printf '%s\n' "$monitors" | grep -vx "$laptop_output" || true)"
    else
        visible="$monitors"
    fi

    if [ "$(printf '%s\n' "$visible" | grep -c .)" -eq 1 ]; then
        printf '%s\n' "$waybar_dir/config-single.jsonc"
    else
        printf '%s\n' "$waybar_dir/config.jsonc"
    fi
}

current_config=""

while true; do
    if config="$(select_config)"; then
        if [ "$config" != "$current_config" ] || ! pgrep -x waybar >/dev/null 2>&1; then
            pkill -x waybar 2>/dev/null || true
            # Wait for the old instance to release its layer surfaces and tray
            for _ in {1..20}; do
                pgrep -x waybar >/dev/null 2>&1 || break
                sleep 0.1
            done
            nohup waybar -c "$config" -s "$waybar_dir/style.css" >/dev/null 2>&1 &
            current_config="$config"
        fi
    fi
    sleep "$poll_interval"
done
