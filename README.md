# kelm

A minimal, event-driven **Arch Linux + Hyprland (Lua) + UWSM + SDDM + Quickshell** desktop blueprint designed to run from a single Git repository across both low-power iGPU laptops and hybrid Intel/NVIDIA laptops.

> **Status:** Spec Frozen (`v1.0-spec`) — Architecture, package boundaries, and service ownership are locked before implementation.

## Core Philosophy

- **Single-process desktop shell:** One `quickshell` instance replaces separate bar, wallpaper, launcher, notification, OSD, control-center, and power-menu daemons.
- **Zero-polling by default:** System state comes from native D-Bus/Wayland event signals (`Hyprland`, `Pipewire`, `UPower`, `Mpris`, `Bluetooth`, `Networking`, `SystemTray`, `Notifications`). Non-event stats update coarsely only while a drawer is visible.
- **Proper systemd session ownership:** `SDDM` launches `hyprland-uwsm.desktop`; `UWSM` owns `graphical-session.target`; launcher entries spawn via `uwsm app --` so restarting the shell never kills open apps.
- **Dual-host separation:** Shared desktop manifests stay universal; GPU drivers, microcode, audio firmware, and DRM device ordering live strictly in per-host manifests (`host-amd` vs `host-hybrid`).
- **Fixed dark obsidian aesthetic:** Dark-only design tokens, zero background blur, no dynamic wallpaper-color daemons, and toolkit parity across Hyprland, Quickshell, GTK, and Qt6.

## Locked Stack Decisions (`v1.0`)

| Layer | Locked Choice | Why |
| :--- | :--- | :--- |
| **Bootloader** | `rEFInd` | Clean Windows 11 dual-boot without GRUB clutter |
| **Login Manager** | `SDDM` -> `hyprland-uwsm.desktop` | Clean graphical login feeding directly into UWSM session management |
| **Session Manager** | `UWSM` | Native `systemd` lifecycle, env splitting, and app cgroup isolation |
| **Compositor** | `Hyprland 0.57+` (`hyprland.lua`) | Pure Lua config, zero blur, damped animations |
| **Idle & Lock** | `hypridle` + `hyprlock` | Reliable `before_sleep_cmd` + `lock_cmd` lid-close locking |
| **Desktop Shell & Wallpaper** | `Quickshell 0.3.2+` | Single-process UI + native wallpaper layer (zero extra wallpaper daemon) |
| **Qt6 Theming** | `qt6ct` | Official Arch Extra repo; avoids AUR ABI breakage |
| **File Managers** | `yazi` (TUI) + `thunar` (GUI, no daemon) | Fast terminal-first workflow with lightweight GUI fallback |
| **SSH Agent** | `openssh` (`ssh-agent.service`) | Single agent; no `gcr` conflict |
| **Swap** | `zram-generator` (`lz4`) + `zswap.enabled=0` | Predictable compressed RAM swap on 8 GB and 16 GB hosts |

## Repository Layout

```text
kelm/
├── README.md                  # Project overview and locked decisions
├── PLAN.md                    # Complete Stage 0-7 dependency-ordered build timeline
├── .gitattributes             # Enforces LF line endings across Windows/Linux
└── manifests/
    ├── pkg-base.txt           # Stage 0-1 universal base, hygiene, and system daemons
    ├── pkg-desktop.txt        # Stage 3-5 SDDM, UWSM, Hyprland, PipeWire, portals, Quickshell, fonts
    ├── pkg-apps.txt           # Stage 6 terminal-first daily userland
    ├── pkg-optional.txt       # Opt-in modules (keyring, GVFS/MTP, CJK fonts, AUR toolchain)
    ├── host-amd.txt           # Host Profile A: AMD iGPU drivers & microcode
    ├── host-hybrid.txt        # Host Profile B: Intel iGPU + NVIDIA RTX offload drivers & microcode
    ├── units-system.txt       # Exact system-level systemd services, timers, and masks
    └── units-user.txt         # Exact user-level systemd services bound to graphical-session.target
```

## How to Use These Manifests on Arch Linux

Every manifest strips comments cleanly with `grep`:

```bash
# Example: install universal base + desktop + AMD host packages
grep -vE '^\s*(#|$)' manifests/pkg-base.txt manifests/pkg-desktop.txt manifests/host-amd.txt \
  | sudo pacman -S --needed -
```

Read **[PLAN.md](PLAN.md)** for the full stage-by-stage build order, required config files, dual-boot rules, and empirical verification commands.

## Specifications & Pass Progress

Start here for the complete locked architecture, token contracts, keybinds, and open build gates:

- **[`specs/INDEX.md`](specs/INDEX.md)** - Master architecture & Pass 1-4 tracker
- **[`specs/pass-1-foundation.md`](specs/pass-1-foundation.md)** - Pass 1 LOCKED (`#10` Palette & Fonts, `#4` Entry Face, `#5` `hyprland.lua`)
