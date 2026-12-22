# pfsmorigo's Dotfiles

Personal dotfiles and configuration ecosystem for Linux workstations, curated and maintained by [Paulo Flabiano Smorigo](https://github.com/pfsmorigo).

This repository organizes configuration files into modular packages managed with [GNU Stow](https://www.gnu.org/software/stow/). It enables consistent, reproducible environments across physical and virtual machines, covering modern Wayland compositors, X11 tiling window managers, terminal environments, Neovim/Vim setups, systemd user services, and hardware integrations (such as Elgato Stream Deck with Home Assistant).

---

## Table of Contents

- [Overview & Philosophy](#overview--philosophy)
- [Prerequisites](#prerequisites)
- [Installation & Usage](#installation--usage)
  - [1. Clone Repository](#1-clone-repository)
  - [2. Deploying User Configurations with GNU Stow](#2-deploying-user-configurations-with-gnu-stow)
  - [3. Deploying System Configurations](#3-deploying-system-configurations)
  - [4. Managing Changes (Restow / Unstow)](#4-managing-changes-restow--unstow)
- [Module Catalog](#module-catalog)
  - [Desktop & Window Management](#desktop--window-management)
  - [Shells & Terminal Emulators](#shells--terminal-emulators)
  - [Editors & Development](#editors--development)
  - [Hardware & Smart Home Integrations](#hardware--smart-home-integrations)
  - [Productivity & Utilities](#productivity--utilities)
  - [System Services & Daemons](#system-services--daemons)
- [Customization & Host-Specific Overrides](#customization--host-specific-overrides)
- [AI Agent Guidelines](#ai-agent-guidelines)
- [License](#license)

---

## Overview & Philosophy

- **Modular Packages**: Every application or domain has its own directory tree designed to be stowed independently. You only install what you need on any given system.
- **XDG Base Directory Compliance**: Configs and shell startup scripts enforce clean `$HOME` hygiene by directing caches, histories, and data files to standard XDG directories (`~/.config`, `~/.cache`, `~/.local/share`).
- **Dual Desktop Paradigms**: Complete configurations for both modern Wayland ([Hyprland](https://hyprland.org/) + [Waybar](https://github.com/Alexays/Waybar)) and battle-tested X11 ([i3](https://i3wm.org/) + [i3blocks](https://github.com/vivien/i3blocks)).
- **Hardware Integration**: Includes home automation dashboards, 3D printer monitoring, and hardware triggers tailored for Stream Deck via Snakedeck.

---

## Prerequisites

- **Git**
- **GNU Stow** (version 2.x+)
- Target tools depending on which packages you deploy (`fish`, `nvim`, `tmux`, `kitty`, `hyprland`, `i3`, etc.)

On Debian/Ubuntu-based distributions:

```bash
sudo apt update
sudo apt install git stow
```

---

## Installation & Usage

### 1. Clone Repository

Clone the repository to your `$HOME` directory (the default Stow target assumes `~/dotfiles`):

```bash
git clone https://github.com/pfsmorigo/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. Deploying User Configurations with GNU Stow

GNU Stow creates relative symlinks from the package folder into the target directory (defaulting to the parent directory, `$HOME`):

```bash
cd ~/dotfiles

# Core Shell & CLI
stow bash
stow fish
stow git
stow tmux
stow kitty

# Editors
stow nvim      # Modern Neovim (lazy.nvim, Lua)
# OR
stow vim       # Classic Vim (vim-plug, templates, custom syntax)

# Wayland Desktop
stow hyprland  # Hyprland compositor
stow waybar    # Waybar status bar
stow swaync    # SwayNotificationCenter notification daemon & control center
stow rofi      # App launcher & menus

# X11 Desktop (Alternative)
stow i3        # i3 window manager & i3blocks
stow x11       # .Xresources & .XCompose
stow gtk       # GTK 2/3 settings

# Productivity & Hardware
stow snakedeck # Stream Deck configuration
stow logitech-flow-kvm # Logitech Flow KVM service & runner
stow taskwarrior
stow enchant   # Custom dictionaries
```

### 3. Deploying System Configurations

Some packages target system-wide paths (`/etc/` or `/usr/share/`) and include Makefiles or need elevated permissions:

- **Firewall Rules (`firewalld`)**:
  ```bash
  cd ~/dotfiles/firewalld
  sudo make install
  sudo firewall-cmd --reload
  ```
  *(Installs custom service definitions for Mosh, Minecraft, Leapcast, Garry's Mod).*

- **NetworkManager Dispatcher (`NetworkManager`)**:
  ```bash
  cd ~/dotfiles/NetworkManager
  sudo make install
  ```
  *(Installs VPN connection trigger script in `/etc/NetworkManager/dispatcher.d/`).*

- **LXDM Greeter Theme (`lxdm`)**:
  ```bash
  cd ~/dotfiles/lxdm
  sudo make install
  ```
  *(Installs the custom `LinuxLogo` theme and `lxdm.conf`).*

- **System-level Stow Packages (e.g. `apt-mirror`, `bluetooth`)**:
  ```bash
  sudo stow -t / apt-mirror
  sudo stow -t / bluetooth
  ```

### 4. Managing Changes (Restow / Unstow)

- **Re-link / Update symlinks after adding new files**:
  ```bash
  stow -R <package-name>
  ```
- **Remove symlinks**:
  ```bash
  stow -D <package-name>
  ```

---

## Module Catalog

### Desktop & Window Management

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`hyprland`** | [Hyprland](https://hyprland.org/) dynamic tiling Wayland compositor setup with environment exports (`~/.local/bin` in `PATH`), per-host color theming (`apply_host_theme.sh`), application workspace assignments and tiling rules (Roman numerals `Ⅰ`–`Ⅹ` for standard workspaces 1–10; Chrome on 501, Nautilus on 502 (kept translucent even when focused), Obsidian on 503, Creality on 504, Steam on 505, virt-manager/virt-viewer on 506), launch shortcuts (`Super + Ctrl + W/E/O/P/G/V`), input configuration with `mouse_refocus = false` for popup compatibility, multi-monitor configuration, laptop lid handling script (`lid_switch.sh`) that disables `eDP-1` while the lid is closed and another monitor is active so its workspaces move to the remaining display (i3-like), restoring it when the lid reopens, headset microphone port auto-switching (`headset_port.sh`) that moves the built-in source to the `Headset Microphone` port whenever the 3.5mm combo jack reports a headset plugged in and back to the `Internal Microphone` when unplugged, keeping manual port choices while the plug state stays the same, keybindings, workspace navigation (`Super + Ctrl + Left/Right/H/L`, `Super + Shift + Left/Right` to move windows), dynamic border/gap toggle script (`Super + B`), persistent floating rule generator script (`Super + Alt + V`, `Super + Alt + Shift + V`), screenshot script using `grim` + `slurp` (`Super + \` / `Print`, `Super + Shift + \` / `Shift + Print`), workspace labeling script using rofi and Pango markup (`Super + T`), rofi power and session menu (`Super + Delete`, `power_menu.sh`), rofi launcher wrapper script (`rofi_launcher.sh`), lock screen ([hyprlock](https://wiki.hyprland.org/Hypr-Ecosystem/hyprlock/)), and screen lock / DPMS display idle management ([hypridle](https://wiki.hyprland.org/Hypr-Ecosystem/hypridle/)). | `~/.config/hypr/hyprland.conf`, `~/.config/hypr/hyprlock.conf`, `~/.config/hypr/hypridle.conf`, `~/.config/hypr/rules-floating.conf`, `~/.config/hypr/host.conf`, `~/.config/hypr/hosts/`, `~/.config/hypr/scripts/` |
| **`waybar`** | Custom Wayland status bar featuring workspaces, CPU load with 5-level CPU chip SVG icons (`icons/load-*.svg`) and hover-to-expand load average (`load.sh`), RAM and swap usage with 5-level DIMM and swap-arrow SVG icons (`icons/ram-*.svg`, `icons/swap-*.svg`) and hover-to-expand percentage (`memory.sh`, `swap.sh`), free disk space with 5-level fill drive SVG icons (`icons/disk-*.svg`) and hover-to-expand free-space readout (`disk.sh`), network status, pending APT updates (`check_updates.sh`), running libvirt VMs with a click-to-expand name list (`vms.sh`), temperature with 5-level thermometer SVG icons (`icons/temp-*.svg`) and hover-to-expand readout (`temperature.sh`), battery/power status with 5-level progressive-fill battery SVG icons (`icons/bat-*.svg`) and hover-to-expand percentage and charge/discharge-time readout (`battery.sh`), separate audio output and input volume blocks with 5-level speaker/microphone SVG icons (`icons/vol-out-*.svg`, `icons/vol-in-*.svg`), hover-to-expand percentage, middle-click mute, right-click `pavucontrol`, and scroll adjustment (`volume.sh`), system tray (with the autostarted `blueman-applet` for Bluetooth), color emoji module icons (`Noto Color Emoji`), per-host active workspace button theming (`host.css`, `hosts/`), window overlay mode (`layer: top`, `exclusive: false` so the bar floats over Hyprland windows without reserving screen space), and monitor-aware per-monitor named bars (`laptop` full bar on `eDP-1`, `external` slim workspaces/window/clock bar on `DP-1` selected by output, with the standalone external clock pill-styled like the grouped modules, all module texts (clock, workspace names, window title) pinned to the same 12px bold font against GTK theme label styles; shared bar definitions under `bars/`, with the monitor-aware launcher `launch.sh` started by Hyprland picking `config.jsonc` whenever `eDP-1` is in use, alone or with external displays (the laptop bar on `eDP-1` plus the slim external bar), and `config-single.jsonc` — the full bar on every output except `eDP-1` — when the only active screen is not the laptop panel, e.g. a laptop with the lid closed on an external display or single-screen hosts, and restarting Waybar whenever the active monitors change so docking/undocking or lid open/close switches layouts automatically). | `~/.config/waybar/config.jsonc`, `~/.config/waybar/config-single.jsonc`, `~/.config/waybar/bars/`, `~/.config/waybar/icons/`, `~/.config/waybar/style.css`, `~/.config/waybar/host.css`, `~/.config/waybar/hosts/`, `~/.config/waybar/scripts/` |
| **`swaync`** | [SwayNotificationCenter](https://github.com/ErikReider/SwayNotificationCenter) notification daemon and interactive slide-out control center widget with MPRIS player, DND toggle, and Waybar integration. | `~/.config/swaync/config.json`, `~/.config/swaync/style.css` |
| **`i3`** | [i3-gaps/i3wm](https://i3wm.org/) tiling window manager configuration with emoji workspace identifiers, Yaru orange/purple accents, and hostname-tailored `i3blocks` status bars (`reno`, `oslo`, `pisa`, `rome`). | `~/.config/i3/`, `~/.config/i3blocks/` |
| **`rofi`** | Application launcher, window switcher, and SSH target launcher configured with combi mode (`drun,run`) to search desktop applications and `$PATH` binaries simultaneously, with per-host color palette theming (`host.rasi`, `hosts/`). | `~/.config/rofi/config.rasi`, `~/.config/rofi/host.rasi`, `~/.config/rofi/hosts/` |
| **`kitty`** | GPU-accelerated terminal emulator configuration with custom fonts, keybindings, scrollback settings, and direct tmux shell execution. | `~/.config/kitty/kitty.conf` |
| **`gtk`** | GTK 2.0, 3.0, and 4.0 dark theme configurations (`Adwaita-dark`), Vi key themes, primary selection middle-click paste, and widget styling. | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/`, `~/.gtkrc-2.0` |
| **`x11`** | X11 resources configuration (`.Xresources`) and custom Compose key combinations (`.XCompose`). | `~/.Xresources`, `~/.XCompose` |
| **`xdg`** | Standard XDG user directory mappings, locales, and systemd user session environment configuration (`environment.d`). | `~/.config/user-dirs.*`, `~/.config/environment.d/` |
| **`xfce`** | GTK 3.0 custom CSS overrides for XFCE desktop components. | `~/.config/gtk-3.0/gtk.css` |
| **`lxdm`** | LXDM display manager configuration and custom `LinuxLogo` greeter theme. | `/etc/lxdm/`, `/usr/share/lxdm/` |

### Shells & Terminal Emulators

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`fish`** | Primary interactive shell environment powered by [Fisher](https://github.com/jorgebucaran/fisher), the `bobthefish` prompt theme, git helper aliases, kitty image protocol integration (`icat`), a `toggle_simple_prompt` function that swaps the themed prompt for a plain `host:~/path$ ` prompt in the current session for clean terminal copy/paste, and a `t` tmux session group manager that anchors every new window to the directory where the session was created, even when joining from elsewhere. | `~/.config/fish/` |
| **`bash`** | Interactive and fallback shell with strict XDG Base Directory variable exports, SSH agent socket discovery, quilt aliases, application wrappers (`steam`), and automatic alias synchronization to `~/.bash_aliases`. | `~/.bashrc`, `~/.bash_profile`, `~/.inputrc` |
| **`tmux`** | Terminal multiplexer configuration supporting true-color (24-bit), mouse support (`set -g mouse on`), Powerline symbols, status bar styling, direct window/console switching via `Alt+<0-9>`, Vim-style navigation (`Alt+h`/`Alt+l`), and new windows opening in the directory where the session was created (tracked via the `@start_dir` session option set by the fish `t` function), and terminal window title updates (`set -g set-titles on`) showing the session name, window number and name (`#S — #I:#W`). | `~/.config/tmux/tmux.conf` |
| **`screen`** | GNU Screen multiplexer configuration. | `~/.config/screenrc` |
| **`ranger`** | Console file manager keybindings and previews. | `~/.config/ranger/rc.conf` |
| **`tig`** | Text-mode interface for Git. | `~/.tigrc` |

### Editors & Development

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`nvim`** | Modern [Neovim](https://neovim.io/) configuration in Lua using [lazy.nvim](https://github.com/folke/lazy.nvim). Configured with OneDark, Treesitter, Telescope, Lualine, Gitsigns, Vimwiki (Obsidian vault integration), Ledger, and Vimspector debugging. | `~/.config/nvim/init.lua` |
| **`vim`** | Classic Vim setup featuring [vim-plug](https://github.com/junegunn/vim-plug), code skeleton templates (`skeleton.c`, `skeleton.py`, `skeleton.scad`), spell dictionaries, and specialized syntax files (AppArmor, CVEs, Jinja, Nginx). | `~/.vim/`, `~/.vimrc` |
| **`git`** | Git configuration with curated shortcuts (`st`, `ci`, `br`, `co`, `lg`, `lola`, `vanish`), whitespace normalization, and Launchpad SSH rewrite rules. | `~/.config/git/config`, `~/.config/git/ignore` |
| **`gdb`** | Custom GDB initialization and Python debugging scripts for cryptographic algorithms (Go crypto, AES, ChaCha, Elliptic curves, OpenSSL EVP) and PowerPC architectures. | `~/.gdbinit`, `~/.config/gdb/` |
| **`ansible`** | Ansible configuration file. | `~/.config/ansible.cfg` |

### Hardware & Smart Home Integrations

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`snakedeck`** | Multi-page configuration for [Snakedeck](https://github.com/pfsmorigo/snakedeck) (Stream Deck controller). Controls Home Assistant smart lights and climate, Zigbee2MQTT, Creality K1 Max 3D printer status, TrueNAS Glances, Nvidia GPU metrics, and live ADS-B flight alerts for cargo and oversized aircraft (Antonov An-124, BelugaXL, A380, Boeing 747s). | `~/.config/snakedeck/` |
| **`cura`** | Slicing engine profiles and configuration files for Ultimaker Cura (versions 3.1 through 4.3). | `~/.config/cura/` |

### Productivity & Utilities

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`taskwarrior`** | CLI task management configuration and data paths. | `~/.config/task` |
| **`enchant`** | Multilingual custom spelling dictionaries and exclusion lists (`en`, `en_US`, `pt_BR`). | `~/.config/enchant/` |
| **`newsbeuter`** | Text-mode RSS/Atom feed reader configuration. | `~/.config/newsbeuter/config` |
| **`muttator`** | Mutt-like keybindings and behavior for Thunderbird via Muttator. | `~/.muttatorrc` |
| **`weechat`** | WeeChat IRC client configuration. | `~/.config/weechat/` |
| **`synergy`** | Synergy KVM client/server configuration for sharing mouse and keyboard across hosts. | `~/.config/synergy.conf` |

### System Services & Daemons

| Package | Description | Target Paths |
| :--- | :--- | :--- |
| **`ssh-agent`** | Systemd user service unit for managing `ssh-agent`. | `~/.config/systemd/user/ssh-agent.service` |
| **`offlineimap`** | Systemd user service for background IMAP synchronization. | `~/.config/systemd/user/offlineimap.service` |
| **`secure-tunner`** | Parameterized systemd user service for persistent SSH tunnels (`secure-tunnel@.service`). | `~/.config/systemd/user/secure-tunnel@.service` |
| **`deckmaster`** | Systemd user service and path units for Stream Deck daemons. | `~/.config/systemd/user/streamdeck.*` |
| **`logitech-flow-kvm`** | Systemd user service and runner script for [logitech-flow-kvm](https://github.com/coddingtonbear/logitech-flow-kvm) with automatic virtualenv deployment. | `~/.config/systemd/user/logitech-flow-kvm.service`, `~/.local/bin/logitech-flow-kvm-service`, `~/.config/logitech-flow-kvm/` |
| **`firewalld`** | Custom firewalld XML service definitions (Mosh, Minecraft, Leapcast, Garry's Mod) with Makefile. | `/etc/firewalld/services/` |
| **`NetworkManager`** | NetworkManager dispatcher scripts with Makefile installer. | `/etc/NetworkManager/dispatcher.d/` |
| **`lsyncd`** | Live syncing daemon configuration for virtual machine storage. | `lsyncd/sid-vms.conf` |
| **`bluetooth`** | Udev rules for Bluetooth subsystem handling. | `/etc/udev/rules.d/` |
| **`apt-mirror`** | Configuration for local APT repository mirroring. | `/etc/apt/mirror.list` |

---

## Customization & Host-Specific Overrides

- **Git Local Includes**:
  `git/.config/git/config` automatically includes a local file named `local` if present:
  ```gitconfig
  [include]
      path = local
  ```
  Create `~/.config/git/local` on a given machine to set machine-specific identities (name, work email, signing keys) without polluting the tracked repository.

- **Per-Host i3blocks**:
  The `i3` package includes dedicated status configurations for different machines (e.g. `config-oslo`, `config-pisa`, `config-reno`, `config-rome`). The main `i3` config links or references the appropriate bar configuration according to the host system.

- **Per-Host Hyprland, Waybar & Rofi Color Themes**:
  Hyprland active window borders (`col.active_border`), Waybar active workspace buttons (`#workspaces button.active`), and Rofi accent colors (`border-color`, highlights, scrollbar, selected/active entries) automatically match the host color identity via `$(hostname -s)`:
  - Configuration files are maintained under `hyprland/.config/hypr/hosts/<hostname>.conf`, `waybar/.config/waybar/hosts/<hostname>.css`, and `rofi/.config/rofi/hosts/<hostname>.rasi` for `pisa` (Cyan/Mint, plus `AQ_DRM_DEVICES` multi-GPU routing with Intel iGPU primary and NVIDIA dGPU secondary), `reno` (Yaru Orange/Aubergine), `oslo` (Nordic Violet/Blue), and `rome` (Emerald/Green), with `default` fallback.
  - Sourced natively via `source = ~/.config/hypr/host.conf` in `hyprland.conf`, `@import "host.css";` in `waybar/style.css`, and `@import "host.rasi"` in `rofi/config.rasi`.
  - The startup script `~/.config/hypr/scripts/apply_host_theme.sh` runs automatically on session launch (`exec-once`) to symlink `host.conf`, `host.css`, and `host.rasi` to the detected host and apply styling live.

- **Bash Local Extensions**:
  `bash/.bashrc` automatically sources any files found under `~/.config/bash/` or `~/.bash_ubuntusec`:
  ```bash
  for FILE in $(find ~/.config/bash/ -type f,l) ~/.bash_ubuntusec; do
      test -f "$FILE" && source "$FILE"
  done
  ```

- **Logitech Flow KVM Configuration (Per-Host & Roles)**:
  `logitech-flow-kvm` supports having both server and client configurations tracked in the same repository:
  - **Per-Host Auto-Discovery** (recommended, matching `i3blocks` convention): Name your configuration files `config-<hostname>` under `logitech-flow-kvm/.config/logitech-flow-kvm/` (e.g. `config-pisa` for server, `config-reno` for client). The runner script and systemd unit auto-detect `$(hostname -s)` / `%H` and source the appropriate file on each machine.
  - **Automatic Device Discovery**: Use `auto-devices` in `LOGITECH_FLOW_KVM_ARGS` (or run `logitech-flow-kvm auto-config`) to automatically scan paired devices and assign your keyboard as leader and mouse as follower without manual hex serial lookups.
  - **Local Override (`config`)**: An untracked `~/.config/logitech-flow-kvm/config` file or symlink takes precedence over per-host files if present. Sourced from `config.example`.
- **Hyprland Display Scaling (Laptops vs. HiDPI Desktops)**:
  `hyprland/.config/hypr/hyprland.conf` configures 1x scale for built-in laptop displays (`eDP-1`) and a 2x scale fallback for external or desktop 4K monitors:
  ```ini
  monitor = eDP-1, preferred, auto, 1
  monitor = , preferred, auto, 2
  ```
  Run `hyprctl monitors` on your notebook to confirm the internal panel connector name (e.g., `eDP-1`), or adjust the scale to `1.25` / `1.5` for higher-resolution laptop screens.

- **Electron & Wayland Fractional Scaling (Obsidian)**:
  When running Electron apps (such as Obsidian) on Wayland with fractional monitor scaling (e.g. 1.5x, 1.67x), Chromium's native Wayland fractional scale protocol (`WaylandFractionalScaleV1`) can cause the inner viewport to shrink smaller than the window frame with misaligned click hitboxes, while Vulkan initialization triggers an Ozone platform error (`'--ozone-platform=wayland' is not compatible with Vulkan`).
  A unified wrapper script managed by Ansible at `~/.local/bin/obsidian` wraps the versioned AppImage (`Obsidian.AppImage`) with the necessary flags:
  ```bash
  obsidian --ozone-platform-hint=auto --enable-features=UseOzonePlatform,WaylandWindowDecorations --disable-features=WaylandFractionalScaleV1,Vulkan
  ```
  This single wrapper script is called uniformly by terminal shells (Bash/Fish), the desktop application entry (`Obsidian.desktop`), and Hyprland launch shortcuts (`Super + Ctrl + O`). Additionally, `hyprland.conf` assigns Obsidian to workspace 503 (📝) borderless and tiled.

---

## AI Agent Guidelines

If using AI coding agents or assistants in this repository, please review [AGENTS.md](AGENTS.md) for required operational patterns and strict security directives against committing sensitive data to this public repository.

---

## License

This project is licensed under the **GNU General Public License v2.0 (GPL-2.0)** - see the [LICENSE](LICENSE) file for details.
