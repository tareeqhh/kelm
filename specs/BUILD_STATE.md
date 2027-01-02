# kelm — Live Build State Ledger

> **Updated by:** Orchestrator v2 after each completed build chat.
> **Canonical Spec:** `specs/REDESIGN_V2_SPEC.md` (Pass 1–4 quarantined in `specs/archive/` until `6H` purge)
> **Current Active Phase:** `Chat 6B` (Bar Style 1: Orbit Trio + Music Player + Inline OSD + Notification Ticker)
> **Dev Login Bridge:** Interim `sddm` (active through `6F` only; retired in `6G` via `greetd`; excluded from `6H` `install.sh`).
> **Approved Singleton Standard:** `UiScale.*` (`singleton UiScale 1.0 Scale.qml`) across all `6B`–`6G` QML views.

## Phase Progress

| Step | Component | Status | Commit / Tag | Verified Host |
| :--- | :--- | :--- | :--- | :--- |
| **Pre-Build 0** | Static Assets (Cursors, rEFInd `kelm-minimal`, Fonts) | `DONE` | `d0bbc21` | Windows 11 |
| **Chat 1** | Base OS, GPU/DRM/RTD3, `hyprland.lua`, `hypridle`, `logind` | `DONE` | `ee6a387` | Host A (Host B static) |
| **Chat 2** | `kelm-theme` v1, `matugen`, `Theme.qml`, App Skins & XCursor | `DONE` | `32b19ba` | Host A (Host B static) |
| **Chat 3–5** | Legacy Bar, Control Center & Launcher Services *(QML being replaced in `6B`–`6F`; services reused)* | `SUPERSEDED (UI)` | `1ee7c46`–`c74103f` | Host A (Host B static) |
| **Chat 6A** | Spec Lock + Typography (`SF Compact`), `UiScale`, Hyprland `0.57.2` Lua Motion, 13-Theme Engine v2, Headless `awww`, `wallthumbs`, `120ms` Brightness Ramp | `DONE` | `19d2065` | Host A (Host B static) |
| **Chat 6B** | Bar Style 1 (`Orbit Trio`) + Dedicated Music Player + Inline OSD + Privacy Notification Ticker | `ACTIVE` | — | — |
| **Chat 6C** | Bar Style 2 (`Single Island`) + Live Bar-Style Switcher IPC | `PENDING` | — | — |
| **Chat 6D** | Bar Style 3 (`Small Notch`) + Concave Ears + Element Glide + Two-Phase Ticker | `PENDING` | — | — |
| **Chat 6E** | Unified Control Center + Inline Wi-Fi & Bluetooth Subpages (All 3 Bar Origins) | `PENDING` | — | — |
| **Chat 6F** | 1:1 Launcher (No-Prefix `qalc` + `cliphist`), Horizontal Theme Picker & 5-Card Wallpaper Picker | `PENDING` | — | — |
| **Chat 6G** | Bar-Aware Dimmed Lockscreen, `greetd` Boot Greeter (**Retire SDDM**), 1:1 Polkit Pill/Notch & Press-Hold Power Menu | `PENDING` | — | — |
| **Chat 6H** | Carryovers, Host A `~0%` CPU / 60fps Audit, Host B `D3cold` Gate, `specs/archive/` Purge, `install.sh` & `kelm-doctor` | `PENDING` | — | — |

## Build Gates Ledger

| Gate | Target Step | Status | Evidence / Notes |
| :--- | :--- | :--- | :--- |
| `LUMEN_RELEASE_GATE` | Pre-Build 0 | `PASS` | `d0bbc21` — Static idle pointer (132 targets), 9 busy preserved, 5 `.tar.xz` = 6.50 MB (`<10 MB`) |
| `REFIND_THEME_SLOT` | Pre-Build 0 | `PASS` | `d0bbc21` — 1920x1080 `#000000` bg, 5 `#FFFFFF` sharp icons, LF `theme.conf` (11.5 KB) |
| `HYPRLAND_057_VERIFY` | Chat 1 / 6A | `PASS` | `19d2065` — `luac -p` clean (9 Lua files), `configerrors` empty, `rounding=6`, `dim_around=0`, Host A blur `2/5`, native springs (`kelmWinSpring` 1.0/75/15 @ 4.5ds, `kelmWsSpring` 1.0/85/18 @ 3.8ds), `no_anim` on all 6 `kelm:*` namespaces |
| `WALLPAPER_THEME_GATE` | Chat 6A / 6F / 6H | `PARTIAL` | `19d2065` — 13-theme dark+dynamic `kelm-theme` v2 + rollback + live IPC/`hyprctl eval`, headless `awww-daemon.service` (380ms fade @ 60fps), `480x270` `ffmpeg` `wallthumbs`, `SF Compact` fonts, `120ms` `BrightnessService` ramp verified on Host A; `6F` pickers & Host B `D3cold` remain OPEN |
| `ORBIT_IDLE_CPU_GATE` | Chat 6B | `OPEN` | Replace legacy `OrbitBar.qml:422` charging-ring CPU burn (`~7.6-8.0%` QSGRenderThread) with zero-idle-CPU `QtQuick.Shapes` twin-arc battery ring (`~0.0%` idle CPU on both battery & AC charging `<100%`) |
| `QUICKSHELL_032_VERIFY` | Chat 2 / 4 / 6B / 6E | `PARTIAL` | `32b19ba` + `94820c1` PASS on `FileView`/`JsonAdapter`, IPC, `CurveRenderer`, `HyprlandFocusGrab`, PipeWire `120%` clamp; `NotificationServer` `#1398`/`#1557` burst stress test pending in `6B` |
| `BAR_STYLES_EXTENSIBLE` | Chat 6B / 6C / 6D | `PARTIAL` | Upgrading legacy `orbit`/`single` registry to 1:1 `orbit` / `island` / `notch` synced via `kelm-theme bar-style <style>` |
| `CLOCK_STYLE_GATE` | Chat 6A / 6G | `PARTIAL` | `19d2065` — `SF Compact Display` + `SF Compact Text` (`apple-fonts`) verified on Host A; frosted hero lockscreen shared-element flight pending in `6G` |
| `HOSTB_D3COLD_SUSPEND_GATE` | Chat 6H | `OPEN` | Host B udev, overlays, and `SysStats` probe committed; bare-metal Acer ALG `D3cold` + `lsof /dev/nvidia* == 0` + suspend/resume pending |

## Active Carryover Notes
- **Approved Packages Installed in `6A`:** `awww 0.12.1-1`, `brightnessctl 0.5.1-3`, AUR `apple-fonts 2026.12.15-1`.
- **Chat `6B` Mandatory Wiring:** Use `UiScale.*`, `Theme.fontDisplay`, `Theme.fontUi`, `Theme.tabularFeatures`; wire `kelm-theme bar-style <orbit|island|notch>`; prune replaced `OrbitBar` legacy aliases from `Theme.qml` only once no active file references them.
- **Deferred to `6H`:** Update `manifests/pkg-aur.txt` & `manifests/units-user.txt` (drop `skwd-wall*`, add `apple-fonts`/`awww`/`libqalculate`/`imv`), commit `cliphist.service` if local-only, verify `assets/refind/kelm-minimal/` ESP, purge `specs/archive/`, close `HOSTB_D3COLD_SUSPEND_GATE`.
- **Chat `6G` Mandatory Check:** Raise `hypridle.conf` `inhibit_sleep` from `2` to `3` once `kelm:lock` (`WlSessionLock`) is live; retire interim `sddm`.
- **External Arch Watch:** `quickshell 0.3.2-1` built against Qt `6.12.0` vs system Qt `6.12.1` — stable through `6A`.
