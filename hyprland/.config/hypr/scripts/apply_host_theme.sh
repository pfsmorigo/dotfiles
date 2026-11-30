#!/usr/bin/env bash
# ~/.config/hypr/scripts/apply_host_theme.sh
# Detects current machine hostname and configures matching theme colors
# for both Hyprland (window active border) and Waybar (active workspace button).

HOST=$(hostname -s)

HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
WAYBAR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"

mkdir -p "$HYPR_DIR" "$WAYBAR_DIR"

# Determine host config to use (fallback to default if unknown host)
if [ ! -f "$HYPR_DIR/hosts/${HOST}.conf" ]; then
    HOST="default"
fi

# 1. Update Hyprland host config symlink (~/.config/hypr/host.conf)
ln -snf "hosts/${HOST}.conf" "$HYPR_DIR/host.conf"

# 2. Update Waybar host stylesheet symlink (~/.config/waybar/host.css)
ln -snf "hosts/${HOST}.css" "$WAYBAR_DIR/host.css"

# 3. Apply live if Hyprland is currently running
if [ -f "$HYPR_DIR/hosts/${HOST}.conf" ]; then
    ACTIVE_BORDER=$(awk -F'= *' '/col.active_border/ {print $2}' "$HYPR_DIR/hosts/${HOST}.conf" | head -n1)
    if [ -n "$ACTIVE_BORDER" ] && command -v hyprctl >/dev/null 2>&1; then
        hyprctl keyword general:col.active_border "$ACTIVE_BORDER" 2>/dev/null || true
    fi
fi

# 4. Refresh Waybar styles if Waybar is running
if pgrep -x waybar >/dev/null 2>&1; then
    pkill -SIGUSR2 waybar 2>/dev/null || true
fi
