#!/usr/bin/env bash
# ~/.config/hypr/scripts/apply_host_theme.sh
# Detects current machine hostname and configures matching theme colors
# for Hyprland (window active border), Waybar (active workspace button),
# and Rofi (launcher accent palette).

HOST=$(hostname -s)

HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
WAYBAR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
ROFI_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rofi"

mkdir -p "$HYPR_DIR" "$WAYBAR_DIR" "$ROFI_DIR"

# Determine host config to use (fallback to default if unknown host)
if [ ! -f "$HYPR_DIR/hosts/${HOST}.conf" ]; then
    HOST="default"
fi

# 1. Update Hyprland host config symlink (~/.config/hypr/host.conf)
ln -snf "hosts/${HOST}.conf" "$HYPR_DIR/host.conf"

# 2. Update Waybar host stylesheet symlink (~/.config/waybar/host.css)
ln -snf "hosts/${HOST}.css" "$WAYBAR_DIR/host.css"

# 3. Update Rofi host theme symlink (~/.config/rofi/host.rasi)
ROFI_HOST="$HOST"
if [ ! -f "$ROFI_DIR/hosts/${ROFI_HOST}.rasi" ]; then
    ROFI_HOST="default"
fi
if [ -f "$ROFI_DIR/hosts/${ROFI_HOST}.rasi" ]; then
    ln -snf "hosts/${ROFI_HOST}.rasi" "$ROFI_DIR/host.rasi"
else
    # No host palette deployed yet; remove any stale symlink so rofi
    # falls back to the base palette in config.rasi without a dangling
    # import.
    rm -f "$ROFI_DIR/host.rasi"
fi

# 4. Apply live if Hyprland is currently running
if [ -f "$HYPR_DIR/hosts/${HOST}.conf" ]; then
    ACTIVE_BORDER=$(awk -F'= *' '/col.active_border/ {print $2}' "$HYPR_DIR/hosts/${HOST}.conf" | head -n1)
    if [ -n "$ACTIVE_BORDER" ] && command -v hyprctl >/dev/null 2>&1; then
        hyprctl keyword general:col.active_border "$ACTIVE_BORDER" 2>/dev/null || true
    fi
fi

# 5. Refresh Waybar styles if Waybar is running
if pgrep -x waybar >/dev/null 2>&1; then
    pkill -SIGUSR2 waybar 2>/dev/null || true
fi
