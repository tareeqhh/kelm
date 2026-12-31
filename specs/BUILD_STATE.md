# kelm — Live Build State Ledger

> **Updated by:** Orchestrator Chat after each completed build chat.
> **Baseline Spec:** `v1.4-pass4-spec` (`1c5f379`)
> **Current Active Phase:** `Chat 2` (Ready to start)
> **Dev Login Bridge:** Interim `sddm` (active for Chats 1–7 only; retired in Chat 8; excluded from Chat 9 `install.sh`).

## Phase Progress

| Step | Component | Status | Commit / Tag | Verified Host |
| :--- | :--- | :--- | :--- | :--- |
| **Pass 1–4** | Architecture & Specifications | `LOCKED` | `1c5f379` (`v1.4-pass4-spec`) | Spec Complete |
| **Pre-Build 0** | Static Assets (Cursors, rEFInd `kelm-minimal`, Fonts) | `DONE` | `d0bbc21` | Windows 11 |
| **Chat 1** | Base OS, GPU/DRM/RTD3, `hyprland.lua`, `hypridle`, `logind` | `DONE` | `ee6a387` | Host A (Host B static) |
| **Chat 2** | `kelm-theme`, `matugen`, `Theme.qml`, App Skins & XCursor | `PENDING` | — | — |
| **Chat 3** | Quickshell Top Bar (`orbit` / `single`, `ActionReceipt`) | `PENDING` | — | — |
| **Chat 4** | Control Center, Quick Toggles & `BlurController` | `PENDING` | — | — |
| **Chat 5** | `kelm` Launcher, Keyword Modes & `cliphist` | `PENDING` | — | — |
| **Chat 6** | `skwd-wall-v2-bin` (iGPU lock + `matugen`) & Accent Carousel | `PENDING` | — | — |
| **Chat 7** | Notifications (`kelm:notif`), OSD (`kelm:osd`) & `PowerView` | `PENDING` | — | — |
| **Chat 8** | Unified Quickshell Lock (`kelm:lock`) & `greetd` (**Retire SDDM**) | `PENDING` | — | — |
| **Chat 9** | Pure-Bash `install.sh`, `kelm-doctor`, `kelm-backup`, ESP Install | `PENDING` | — | — |

## Build Gates Ledger

| Gate | Target Step | Status | Evidence / Notes |
| :--- | :--- | :--- | :--- |
| `LUMEN_RELEASE_GATE` | Pre-Build 0 | `PASS` | `d0bbc21` — 1 frame/size (0ms delay) on 132 non-busy targets; 9 busy preserved; 5 `.tar.xz` = 6.50 MB (`<10 MB`) |
| `REFIND_THEME_SLOT` | Pre-Build 0 | `PASS` | `d0bbc21` — 1920x1080 `#000000` bg, 5 `#FFFFFF` sharp icons (incl. synthesized `func_firmware.png`), LF `theme.conf` (11.5 KB) |
| `HYPRLAND_057_VERIFY` | Chat 1 | `PASS` | `ee6a387` — Hyprland `0.57.2`: `vfr`, `background_color`, `tap_to_click`, lid switch, `set_enabled`, `xray`, `sendshortcut` all verified; `configerrors` empty; 6 layer rules live |
| `HOSTB_D3COLD_SUSPEND_GATE` | Chat 1 / 6 | `OPEN` | `ee6a387` — Host B udev rules passed `udevadm verify` + `kelm-nvidia.conf`/UWSM env committed; bare-metal Acer ALG D3cold + `lsof /dev/nvidia*` = 0 + suspend/resume pending |
| `QUICKSHELL_032_VERIFY` | Chat 2 / 4 / 7 | `OPEN` | `FileView`/`JsonAdapter`, `CurveRenderer`, `HyprlandFocusGrab`, `#1398` notif test, BT `120%` |
| `BAR_STYLES_EXTENSIBLE` | Chat 3 / 5 | `OPEN` | Pluggable bar loader + `kelm` -> `bar` schematic ghost previews |
| `CLOCK_STYLE_GATE` | Chat 3 / 8 | `OPEN` | Hunt standout rolling odometer clock font/style before coding lock |
| `LAUNCHER_UI_MERGE_GATE` | Chat 5 | `OPEN` | Reference launcher UI inspection & merge during build phase |
| `WALLPAPER_THEME_GATE` | Chat 6 | `OPEN` | `skwd-walld` iGPU lock + `matugen --source-color-index 0` + `xray = true` compositing |

## Active Carryover Notes
- **Chat 2 check:** Extract/install bundled `Lumen` + 4 `Bibata` cursors & fonts on Host A, verify live `XCURSOR_THEME=Lumen` after UWSM relogin + zero idle compositor redraws, and verify `vainfo` (install `libva-utils` if needed).
- **Chat 6 check:** Verify `xray = true` on `kelm:bar` / `kelm:popup` composites cleanly against `skwd-walld.service`'s background layer on Hyprland 0.57.
- **Chat 8 check (MANDATORY):** Raise `hypridle.conf` `inhibit_sleep` from `2` (Phase 1 safe temporary value) to `3` once `kelm:lock` (`WlSessionLock`) is live.
- **Chat 9 check:** Verify `assets/refind/kelm-minimal/` ESP visual rendering on bare-metal Host A (1366x768) and Host B (1920x1080), and close `HOSTB_D3COLD_SUSPEND_GATE` on bare-metal Host B.
