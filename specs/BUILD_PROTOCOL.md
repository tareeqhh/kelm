# kelm — Strict Build Protocol & Chat Governance

Every implementation chat (`6A` through `6H`) **must** follow this protocol. No build chat may improvise architecture, re-open locked spec decisions, edit `specs/BUILD_STATE.md`, or install/remove packages without explicit user approval.

---

## 1. Source-of-Truth Hierarchy

1. **`specs/REDESIGN_V2_SPEC.md`** — **#1 Canonical Authority** (supersedes all prior passes).
2. `specs/INDEX.md` & `specs/BUILD_PROTOCOL.md`
3. `specs/BUILD_STATE.md` — Live ledger owned exclusively by Orchestrator v2.
4. `specs/archive/pass-{1..4}*.md` — **Quarantined / Superseded** historical reference only (scheduled for `git rm -rf` in Chat `6H`).

---

## 2. Interim SDDM vs Final `greetd` Rule (Strict)

- **Chats `6A`–`6F` (Development Bridge Only):** Untouched interim `sddm` remains on dev hosts only for login. Never theme `sddm` or add it to `manifests/`.
- **Chat `6G` (Cutover):** Implement and verify bar-aware dimmed Lockscreen (`kelm:lock`), `greetd` greeter (`Ctrl+S` session / `Ctrl+U` user, zero power buttons, `/var/cache/kelm-greeter/` `0644` sync), Polkit pill/notch, Poka-Yoke Power Menu, and `hypridle` `inhibit_sleep = 3`. Retire interim `sddm` once verified.
- **Chat `6H` (`install.sh`):** Clean-install manifests and `install.sh` deploy `greetd` directly with zero `sddm` or `skwd-wall` references.

---

## 3. Non-Negotiable Guardrails

- **Permanently Dropped / Forbidden:** `sddm` (in final manifests/installer), `hyprlock`, `skwd-wall-v2-bin` / `skwd-walld.service`, `satty`, `yazi`, scratchpad, `HJKL` resize, `Canvas`, `QtMultimedia` / `MediaPlayer`, `qt6-imageformats`, `Kvantum`, light mode, `nvidia-smi` / NVML polling, `nvidia-persistenced.service`, `tlp`, `libva-nvidia-driver`, `libva-intel-driver`, `xf86-video-intel`, `xf86-video-amdgpu`, `amdvlk`, `nvidia*` in `mkinitcpio` `MODULES=()`, idle polling timers, full-screen transparent click-catchers, animated Wayland surface resizing, `DesktopEntry.execute()`, `execString`, `hyprctl reload` in Lua mode, `systemctl restart systemd-logind`.
- **Locked Invariants:**
  - Strictly dark obsidian surfaces + opaque 6-digit `#RRGGBB` tokens + fixed semantic colors (`#4CCCA4`, `#E8AC4C`, `#F07070`, `#6CB4EC`).
  - Single `kelm-shell.service` (`80–100 MB` RAM ceiling, `~0%` idle CPU), `LazyLoader` `185ms` teardown grace, `Quickshell.watchFiles = false`, `ModalController` + single `HyprlandFocusGrab`, two-phase `BlurController` handshake (`1px #303030` blur-off edge).
  - `uwsm` session lifecycle, `uwsm-app --` spawning, logout via `uwsm stop`, live Hyprland updates via `hyprctl eval 'hl.config(...)'`.
  - Repo hygiene: 100% LF line endings (UTF-8 without BOM), standalone copy deployment (zero symlinks from `$HOME`/`/etc` into `~/kelm`), wallpaper images strictly outside git (`~/Pictures/Wallpapers/<theme>/`).

---

## 4. Active Micro-Chat Build Route (`6A`–`6H`)

*(Completed prior baseline: `Pre-Build 0` `d0bbc21`, `Chat 1` `ee6a387`, `Chat 2` `32b19ba`, `Chat 3` `1ee7c46`/`7755817`, `Chat 4` `94820c1`, `Chat 5` `c74103f`, repo anchor `8dca948`.)*

| Chat | Micro-Scoped Deliverable | Primary Gates |
| :--- | :--- | :--- |
| **`6A`** | Spec lock + Pass 1–4 quarantine, SF Compact typography, `Scale.qml` responsive tokens, Hyprland `0.57.2` Lua springs/`rounding = 6`/host-adaptive blur/`noanim` layers, 13-theme dark+dynamic atomic engine v2, headless `awww` + `wallthumbs`, smooth `120ms` `BrightnessService` ramp | `HYPRLAND_057_VERIFY`, `WALLPAPER_THEME_GATE` (core) |
| **`6B`** | Top Bar v2: `Orbit Trio`, `Single Island`, `Small Notch` + responsive scaling (System Tray deferred) | `BAR_STYLES_EXTENSIBLE` |
| **`6C`** | Bar-inline OSD + Privacy-first masked vertical odometer Notification Ticker | `QUICKSHELL_032_VERIFY` (OSD/notif) |
| **`6D`** | Unified Control Center (`350x375` / `400x430`) + inline Wi-Fi & BT subpages | `QUICKSHELL_032_VERIFY` (CC) |
| **`6E`** | 1:1 Launcher (`440x380` / `500x440`) with no-prefix `qalc`, `cliphist` v0.7.0 + private preview, `uwsm-app --` | `LAUNCHER_UI_MERGE_GATE` |
| **`6F`** | Horizontal 13-Theme Picker + 5-Card Hybrid `16:9` Wallpaper Picker (`awww` `380ms` fade + `wallthumbs`) | `WALLPAPER_THEME_GATE` |
| **`6G`** | Bar-aware dimmed Lockscreen (`inhibit_sleep = 3`) + `greetd` greeter (`Ctrl+S`/`Ctrl+U`, zero power buttons, retire `sddm`) + 1:1 Polkit pill/notch + Poka-Yoke press-and-hold Power Menu | `CLOCK_STYLE_GATE` |
| **`6H`** | `git rm -rf specs/archive/`, manifest finalization, pure-Bash standalone `install.sh`, `kelm-doctor`, `kelm-backup`, Host A + Host B E2E audit | `HOSTB_D3COLD_SUSPEND_GATE` |

---

## 5. Mandatory End-of-Chat Handoff Block

Every build chat **must** end with this exact block for Orchestrator v2:

~~~text
KELM BUILD HANDOFF — Chat <6X> (<Short Title>)
- Repo Commit & Tag: <hash> / <tag or none>
- Files Added / Modified / Archived: <exact paths>
- Packages Installed / Pending Approval: <exact list>
- Verified On: Host A (AMD A6-9225 / 1366x768) | Host B static-checked
- Build Gates Updated: <GATE_NAME: + 1-line PASS/PARTIAL/OPEN evidence>
- Spec Deviations: NONE (or exact reason + requires Orchestrator approval)
- Carryover Notes for Chat <Next>: <max 3 bullet lines>
~~~
