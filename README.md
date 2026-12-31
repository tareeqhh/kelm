# kelm

A minimal, event-driven **Arch Linux + Hyprland 0.57+ (Lua) + UWSM + Quickshell 0.3.2+ + greetd** desktop environment designed to deploy cleanly from a single standalone installer across both low-power AMD iGPU laptops and hybrid Intel/NVIDIA laptops.

> **Spec Status:** All 4 design passes **LOCKED** (`v1.4-pass4-spec`).
> **Build Governance:** Every implementation chat must follow [`specs/BUILD_PROTOCOL.md`](specs/BUILD_PROTOCOL.md) and [`specs/BUILD_STATE.md`](specs/BUILD_STATE.md).

## Core Architecture (`v1.4-pass4-spec`)

| Layer | Locked Choice | Notes |
| :--- | :--- | :--- |
| **Bootloader** | `rEFInd` (`assets/refind/kelm-minimal/`) | Inverted `#000000` bg + crisp white icons (`os_arch`, `os_win`, `func_*`) |
| **Login & Lock** | `greetd` + Unified Quickshell (`kelm:lock`) | Always-on live 4-edge blur wave; SDDM is strictly interim-only during Chats 1–7 and excluded from `install.sh` |
| **Session Manager** | `UWSM` | Owns `graphical-session.target`; launcher spawns via `uwsm-app --`; logout via `uwsm stop` |
| **Compositor** | `Hyprland 0.57+` (`hyprland.lua` + `lua/*.lua`) | Pure Lua config, `rounding = 0` windows, `1px` borders, live in-session blur toggle (`BlurController`) |
| **Desktop Shell** | `Quickshell 0.3.2+` (`kelm-shell.service`) | Single process (`orbit` + `single` bars, Control Center, `kelm` launcher, `cliphist`, Notifications, OSD, `PowerView`) |
| **Wallpaper & Accent** | `skwd-wall-v2-bin` (`skwd-walld.service`) + `matugen` | Slices GPU picker pinned to iGPU on Host B + one-shot CPU `matugen` (`kelm-theme` atomic state + rollback) |
| **Theme Palette** | Pure Neutral Obsidian (`#0C0C0C`..`#2C2C2C`) | 5 opaque surfaces never mutated; static presets + custom hex (`Super+Shift+T`) + wallpaper-driven accent |
| **Fonts & Cursors** | `Inter`, `Monaspace Neon`, `Waycat.ttf`, `lucide-font` | 6 offline cursors (5 bundled `.tar.xz`: `Lumen` + 4 `Bibata` variants + system `adwaita-cursors`) |
| **Deployment** | Pure-Bash standalone copy-installer (`install.sh`) | Zero interactive prompts, `jq` SHA256 ledger, passive sysfs hardware detection (`Host A` AMD / `Host B` Hybrid) |

## Specifications & Governance

- **[`specs/INDEX.md`](specs/INDEX.md)** — Master specification index, hardware contract, and build gates
- **[`specs/pass-1-foundation.md`](specs/pass-1-foundation.md)** — Piece `#10` palette/fonts, `#4` entry face, `#5` `hyprland.lua`
- **[`specs/pass-2-shell-core.md`](specs/pass-2-shell-core.md)** — Piece `#6` Top Bar/Island, `#7` Control Center, blur & runtime invariants
- **[`specs/pass-3-interaction.md`](specs/pass-3-interaction.md)** — Piece `#8` `kelm` launcher/clipboard, `#9` Notifications/OSD/`PowerView`/`ActionReceipt`
- **[`specs/pass-4-unification.md`](specs/pass-4-unification.md)** — Final unification (supersedes Passes 1–3 on any conflict): `kelm-theme`, `skwd-wall-v2-bin`, `greetd`, `D3cold` fixes, manifests, and `install.sh`
- **[`specs/BUILD_PROTOCOL.md`](specs/BUILD_PROTOCOL.md)** — Non-negotiable build rules, chat route (`Pre-Build 0` -> `Chat 9`), and handoff format
- **[`specs/BUILD_STATE.md`](specs/BUILD_STATE.md)** — Live phase completion ledger and build-gate status

## Manifests (`manifests/`)

Package and systemd unit manifests are split by role (`pkg-common.txt`, `pkg-aur.txt`, per-host GPU/firmware manifests, optional hybrid gaming packages, and system/user systemd units) and consumed directly by `install.sh` and `kelm-doctor`.
