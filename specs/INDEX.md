# `kelm` - Specifications Index

> Single entry point for the `kelm` desktop architecture, locked design decisions, open build gates, and pass-by-pass progress.
> Baseline tag: `v1.0-spec` | Current lock: **Pass 1 (`v1.1-pass1-spec`)**

## System Baseline

- **OS & Boot:** Minimal Arch Linux, `rEFInd`, `UWSM` session management
- **Compositor:** Hyprland `0.57+` (pure modular `hyprland.lua`; legacy `.conf` removed)
- **Shell & UI:** Quickshell `0.3.2+` (single-process shell + native wallpaper layer), `qt6ct`, `adw-gtk-theme`, Lumen Cursors
- **Visual Direction:** Pure Neutral Obsidian (`#0C0C0C` -> `#2C2C2C`), sharp `0px` window corners, `1px` borders, fast damped motion (`100-180ms`, zero bounce), live blur + animations across all hosts with one session blur toggle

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
| **Pass 2** | Pending | Planned | `pass-2-*.md` |
| **Pass 3** | Pending | Planned | `pass-3-*.md` |
| **Pass 4** | Pending (+ Final Auto-Detect Installer) | Planned | `pass-4-*.md` |

## Active Build Gates (Do Not Skip Before Coding)

| Gate ID | Location | Action Required |
|---|---|---|
| `CLOCK_STYLE_GATE` | Pass 1 - Piece `#4` | Hunt standout lock/login clock styles and fonts from `r/unixporn` and GitHub before writing `OdometerClock.qml` |
| `HYPRLAND_057_VERIFY` | Pass 1 - Piece `#5` | Verify exact 0.57 Lua keys on first live boot (`debug.vfr` vs `misc.vfr`, `background_color` literal, `tap_to_click`, docked lid disable, Host B HDMI/D3cold wiring) |
