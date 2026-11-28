#!/usr/bin/env bash

# Ensure local user binaries are available in PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    export PATH="$HOME/.local/bin:$PATH"
fi

# Ensure GNOME desktop utilities are listed in rofi drun/combi
export XDG_CURRENT_DESKTOP=GNOME

if [ $# -eq 0 ]; then
    exec rofi -show combi -show-icons
else
    exec rofi "$@"
fi
