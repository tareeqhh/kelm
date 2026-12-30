# `kelm` - Specifications Index

> Single entry point for the `kelm` desktop architecture, locked design decisions, open build gates, and pass-by-pass progress.
> Baseline tag: `v1.0-spec` | Current lock: **Pass 2 (`v1.2-pass2-spec`)**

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
| **Pass 3** | Pending | Planned | `pass-3-*.md` |
| **Pass 4** | Pending (+ Final Auto-Detect Installer) | Planned | `pass-4-*.md` |

## Active Build Gates (Do Not Skip Before Coding)

| Gate ID | Location | Action Required |
|---|---|---|
| `CLOCK_STYLE_GATE` | Pass 1 - Piece `#4` | Hunt standout lock/login clock styles and fonts from `r/unixporn` and GitHub before writing `OdometerClock.qml` |
| `HYPRLAND_057_VERIFY` | Pass 1 (`#5`) & Pass 2 (`#6`, `#7`) | Verify exact 0.57 Lua keys on first live boot (`debug.vfr` vs `misc.vfr`, `background_color` literal, `tap_to_click`, docked lid disable, Host B HDMI/D3cold wiring, named window/layer rule `set_enabled` IPC, `xray = true` on `kelm:bar`/`kelm:popup`, `GameMode` batch syntax, `systemd-inhibit` vs `hypridle`) |
| `QUICKSHELL_032_VERIFY` | Pass 2 - Pieces `#6` & `#7` | Verify `Shape.CurveRenderer` on Arch Qt6/Quickshell 0.3.2, `HyprlandFocusGrab` + `TextInput` focus settle, `QsWindow.updatesEnabled = false` hotplug safety on `kelm:wallpaper`, and `lsof -p $(pidof quickshell) /dev/nvidia*` returning zero handles on Host B |
| `BAR_STYLES_EXTENSIBLE` | Pass 2 - Piece `#6` | Keep bar-style loader pluggable via `kelm` menu ghost previews for adding future rail/notch/classic styles without refactoring core services |