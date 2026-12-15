#!/usr/bin/env bash
# ~/.config/hypr/scripts/power_menu.sh
# Rofi power & session menu for Hyprland (bound to Super + Delete).
# Destructive actions ask for confirmation before running.

set -u -o pipefail

# Ensure local user binaries are available in PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    export PATH="$HOME/.local/bin:$PATH"
fi

rofi_menu() {
    local prompt="$1"
    shift
    rofi -dmenu -i -p "$prompt" "$@"
}

menu() {
    printf '%s\n' \
        '🔒 Lock' \
        '💤 Suspend' \
        '🛌 Hibernate' \
        '🚪 Logout' \
        '🔁 Reload Hyprland & Waybar' \
        '🔄 Reboot' \
        '⚙️ Reboot to UEFI/BIOS' \
        '🛑 Halt' \
        '⏻ Power off'
}

confirm() {
    printf '%s\n' '❌ No' '✅ Yes' | rofi_menu "Confirm $1"
}

confirm_and_run() {
    local action=$1
    shift
    [[ $(confirm "$action") == '✅ Yes' ]] || exit 0
    "$@"
}

logout_hyprland() {
    if command -v hyprshutdown >/dev/null 2>&1; then
        hyprshutdown
    else
        hyprctl dispatch exit
    fi
}

reload_desktop() {
    hyprctl reload >/dev/null 2>&1 || true
    if [ -x "$HOME/.config/hypr/scripts/apply_host_theme.sh" ]; then
        "$HOME/.config/hypr/scripts/apply_host_theme.sh"
    fi
    # Restart waybar through the monitor-aware launcher, which supervises it
    # and revives it with the layout matching the active monitors
    if pgrep -f 'waybar/scripts/launch\.sh' >/dev/null 2>&1; then
        pkill -x waybar 2>/dev/null || true
    elif [ -x "$HOME/.config/waybar/scripts/launch.sh" ]; then
        pkill -x waybar 2>/dev/null || true
        nohup "$HOME/.config/waybar/scripts/launch.sh" >/dev/null 2>&1 &
    elif pgrep -x waybar >/dev/null 2>&1; then
        pkill -SIGUSR2 waybar
    else
        nohup waybar >/dev/null 2>&1 &
    fi
}

chosen=$(menu | rofi_menu 'Power Menu') || exit 0
[[ -n $chosen ]] || exit 0

case $chosen in
    '🔒 Lock')
        # Avoid stacking multiple hyprlock instances (mirrors hypridle.conf)
        pidof hyprlock >/dev/null 2>&1 || hyprlock
        ;;
    '💤 Suspend')
        systemctl suspend
        ;;
    '🛌 Hibernate')
        confirm_and_run 'Hibernate' systemctl hibernate
        ;;
    '🚪 Logout')
        confirm_and_run 'Logout' logout_hyprland
        ;;
    '🔁 Reload Hyprland & Waybar')
        reload_desktop
        ;;
    '🔄 Reboot')
        confirm_and_run 'Reboot' systemctl reboot
        ;;
    '⚙️ Reboot to UEFI/BIOS')
        confirm_and_run 'Reboot to UEFI/BIOS' systemctl reboot --firmware-setup
        ;;
    '🛑 Halt')
        confirm_and_run 'Halt' systemctl halt
        ;;
    '⏻ Power off')
        confirm_and_run 'Power off' systemctl poweroff
        ;;
esac
