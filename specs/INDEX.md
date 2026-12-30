# `kelm` - Specifications Index

> Single entry point for the `kelm` desktop architecture, locked design decisions, open build gates, and pass-by-pass progress.
> Baseline tag: `v1.0-spec` | Current lock: **Pass 3 (`v1.3-pass3-spec`)**

## System Baseline

- **OS & Boot:** Minimal Arch Linux, `rEFInd`, `UWSM` session management
- **Compositor:** Hyprland `0.57+` (pure modular `hyprland.lua`; legacy `.conf` removed)
- **Shell & UI:** Quickshell `0.3.2+` (single-process shell + native wallpaper layer), `qt6ct`, `adw-gtk-theme`, Lumen Cursors
- **Visual Direction:** Pure Neutral Obsidian (`#0C0C0C` -> `#2C2C2C`), sharp `0px` window corners + `1px` borders on tiled windows, rounded borderless obsidian shell chrome (`1px #303030` outer edge only when blur is OFF), fast damped motion (`100-180ms`, zero bounce), live blur + animations across all hosts with one session blur toggle (lock/login blur always on)

## Hardware Targets & Future Auto-Detect Installer Contract

`kelm` targets multiple hardware combinations from one repo without installing conflicting host files onto a device:

| Reference Host | Hardware | Notes |
|---|---|---|
| **Host A** | AMD A6-9225 dual-core (amdgpu), 8 GB RAM, 1366x768, SATA SSD | 6-bit LCD contrast safety (`scale = 1`), zero idle redraw overhead |
| **Host B** | Intel i5-13420H + NVIDIA RTX 3050 hybrid, 16 GB RAM, 1080p, NVMe SSD | Intel iGPU compositor (`AQ_DRM_DEVICES`), RTX 3050 must sleep in `D3cold` |

- **Per-machine install layout:** Only **one** `~/.config/hypr/lua/host.lua` is installed per machine - never unused host configs.
- **Installer (built last, after all passes are proven):** A one-line auto-detect script reads CPU vendor, GPU(s), hybrid topology, and laptop chassis, then installs only the matching packages, udev GPU symlinks, `~/.config/uwsm/env-hyprland`, and `lua/host.lua`.

## Pass Progress (10 Pieces across 4 Passes)

| Pass | Scope | Status | Spec File |
|---|---|---|---|
| **Pass 1** | `#10` Obsidian Palette & Typography, `#4` Entry Face (SDDM -> QS Lock/Login), `#5` `hyprland.lua` Core | **LOCKED** | [`pass-1-foundation.md`](./pass-1-foundation.md) |
| **Pass 2** | `#6` Top Bar / Morphing Island (`orbit` + `single`) & Native Wallpaper, `#7` Control Center & Quick Settings | **LOCKED** | [`pass-2-shell-core.md`](./pass-2-shell-core.md) |
| **Pass 3** | `#8` Unified `kelm` Launcher, Clipboard & Modes, `#9` Notifications, OSD Pill, Power Menu & Action Receipt | **LOCKED** | [`pass-3-interaction.md`](./pass-3-interaction.md) |
| **Pass 4** | Pending (+ Final Auto-Detect Installer) | Planned | `pass-4-*.md` |

## Active Build Gates (Do Not Skip Before Coding)

| Gate ID | Location | Action Required |
|---|---|---|
| `CLOCK_STYLE_GATE` | Pass 1 - Piece `#4` | Hunt standout lock/login clock styles and fonts from `r/unixporn` and GitHub before writing `OdometerClock.qml` |
| `HYPRLAND_057_VERIFY` | Pass 1 (`#5`), Pass 2 (`#6`, `#7`) & Pass 3 (`#8`, `#9`) | Verify exact 0.57 Lua keys on first live boot (`debug.vfr` vs `misc.vfr`, `background_color` literal, `tap_to_click`, docked lid disable, Host B HDMI/D3cold wiring, named window/layer rule `set_enabled` IPC, `xray = true` on `kelm:bar`/`kelm:popup`, `GameMode` batch syntax, `systemd-inhibit` vs `hypridle`, `WlrKeyboardFocus.Exclusive` vs `OnDemand` + `~400ms` passive-`cleared` grace, `sendshortcut` vs `wtype` for Clipboard `Ctrl+Shift+V`, fullscreen direct-scanout safety with `kelm:osd` unmapped/suppressed) |
| `QUICKSHELL_032_VERIFY` | Pass 2 (`#6`, `#7`) & Pass 3 (`#8`, `#9`) | Verify `Shape.CurveRenderer` on Arch Qt6/Quickshell 0.3.2, `HyprlandFocusGrab` + `TextInput` focus settle, `QsWindow.updatesEnabled = false` hotplug safety on `kelm:wallpaper`, `lsof -p $(pidof quickshell) /dev/nvidia*` returning zero handles on Host B, `notify-send -r` / Chromium `#1398` replacement SIGSEGV test, `Notification.expireTimeout` units, `DesktopEntry.id` resolution & `uwsm-app` daemon RAM / `-T` / `workingDirectory`, `wl-clipboard` `CLIPBOARD_STATE=sensitive`, and Bluetooth `120%` volume readback vs `wpctl -l 1.2` |
| `BAR_STYLES_EXTENSIBLE` | Pass 2 (`#6`) & Pass 3 (`#8`) | Keep bar-style loader pluggable via `kelm` -> `bar` submenu schematic ghost previews (`orbit`, `single`, and future styles) without refactoring core services |
| `LAUNCHER_UI_MERGE_GATE` | Pass 3 - Piece `#8` | Clone and inspect reference launcher repo during build phase to finalize auto-search provider rows (`Search in apps`, `Search Home`, `Search the web`) and row spacing inside the single unified obsidian surface |