# kelm — Live Build State Ledger

> **Updated by:** Orchestrator Chat after each completed build chat.
> **Baseline Spec:** `v1.4-pass4-spec` (`1c5f379`)
> **Current Active Phase:** `Chat 6` (Paused — Ready when resumed)
> **Dev Login Bridge:** Interim `sddm` (active for Chats 1–7 only; retired in Chat 8; excluded from Chat 9 `install.sh`).

## Phase Progress

| Step | Component | Status | Commit / Tag | Verified Host |
| :--- | :--- | :--- | :--- | :--- |
| **Pass 1–4** | Architecture & Specifications | `LOCKED` | `1c5f379` (`v1.4-pass4-spec`) | Spec Complete |
| **Pre-Build 0** | Static Assets (Cursors, rEFInd `kelm-minimal`, Fonts) | `DONE` | `d0bbc21` | Windows 11 |
| **Chat 1** | Base OS, GPU/DRM/RTD3, `hyprland.lua`, `hypridle`, `logind` | `DONE` | `ee6a387` | Host A (Host B static) |
| **Chat 2** | `kelm-theme`, `matugen`, `Theme.qml`, App Skins & XCursor | `DONE` | `32b19ba` | Host A (Host B static) |
| **Chat 3** | Quickshell Top Bar (`orbit` / `single`, `ActionReceipt`) | `DONE` | `1ee7c46` / `7755817` | Host A (Host B static) |
| **Chat 4** | Control Center, Quick Toggles & `BlurController` | `DONE` | `94820c1` | Host A (Host B static) |
| **Chat 5** | `kelm` Launcher, Keyword Modes & `cliphist` | `DONE` | `c74103f` | Host A (Host B static) |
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
| `HOSTB_D3COLD_SUSPEND_GATE` | Chat 1 / 6 | `OPEN` | `ee6a387` / `32b19ba` / `1ee7c46` — Host B udev, app overlays, and `SysStats.qml` D3cold probe committed; bare-metal Acer ALG D3cold + `lsof /dev/nvidia*` = 0 + suspend/resume pending |
| `QUICKSHELL_032_VERIFY` | Chat 2 / 4 / 7 | `PARTIAL` | `32b19ba` + `94820c1` — Chat 2 (`FileView`/`JsonAdapter`, IPC reload, `CurveRenderer`) & Chat 4 (`HyprlandFocusGrab`, PipeWire `120%` clamp + `wpctl -l 1.2` fallback) PASS; Chat 7 (`#1398` notif) remains OPEN |
| `BAR_STYLES_EXTENSIBLE` | Chat 3 / 5 | `PASS` | `1ee7c46` + `c74103f` — Pluggable `BarRegistry.qml` loader, procedural `BarSchematicPreview.qml` ghost previews in `kelm -> bar`, and live `orbit`/`single` switch with `ActionReceipt` verified |
| `CLOCK_STYLE_GATE` | Chat 3 / 8 | `PARTIAL` | `1ee7c46` — Reusable `OdometerClock.qml` (`Inter 500` `tnum`) verified on Host A bar; Chat 8 lock-screen display typeface hunt & visual sign-off OPEN |
| `LAUNCHER_UI_MERGE_GATE` | Chat 5 | `PASS` | `c74103f` — User-approved `620x384` obsidian single-surface on `kelm:popup`, fixed bounds, `BlurController` `1px #303030` border, right-aligned mode badge, keyboard nav & inline context menu |
| `WALLPAPER_THEME_GATE` | Chat 6 | `OPEN` | `skwd-walld` iGPU lock + `matugen --source-color-index 0` + `xray = true` compositing |

## Active Carryover Notes
- **Repo Hygiene Check (Chat 5):** Verify whether `cliphist.service` is package-owned or local-only; if local-only, commit `home/.config/systemd/user/cliphist.service` so Chat 9 `install.sh` deploys it.
- **IPC & Lua Contracts (Chats 6–8):** `ActionReceipt` IPC is `qs -c kelm ipc call receipt trigger <message> <tone>`. Hyprland `0.57.2` Lua mode ignores `hyprctl --batch "keyword ..."` for animations/gaps — always use `hyprctl eval 'hl.config(...)'`.
- **Minor Bar Geometry / Charging Note:** `kelm:bar` `margins.top: 5` + `exclusiveZone: 33` yields `reserved=[0,38,0,0]` (`exclusiveZone: 28` if exact `33px` wanted later). `OrbitBar.qml:422` `ringPulseActive` draws ~7.6–8.0% QSGRenderThread while actively AC charging `<100%` (`0.019%` on battery).
- **Watch (External Arch Packaging):** `quickshell 0.3.2-1` is built against Qt `6.12.0` while system Qt is `6.12.1`; stable through Chat 5, monitor until upstream rebuild.
- **Hardware / Manifest Re-checks (Chat 9 / Post-Install):** Re-verify `BrightnessService`, `NightLightService`, `fd`/`xdg-terminal-exec` upgrades, and a physical paired BT audio sink (`120%`) once packages/hardware are present; add `imv` to `manifests/pkg-common.txt`; verify `assets/refind/kelm-minimal/` ESP rendering on Host A & Host B; close `HOSTB_D3COLD_SUSPEND_GATE` on bare-metal Host B.
- **Chat 6 check:** Verify `xray = true` on `kelm:bar` / `kelm:popup` composites cleanly against `skwd-walld.service`'s background layer on Hyprland 0.57.
- **Chat 8 check (MANDATORY):** Raise `hypridle.conf` `inhibit_sleep` from `2` (Phase 1 safe temporary value) to `3` once `kelm:lock` (`WlSessionLock`) is live.
