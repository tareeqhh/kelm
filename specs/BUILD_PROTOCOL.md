# kelm — Strict Build Protocol & Chat Governance

Every implementation chat (`Pre-Build 0` through `Chat 9`) **must** follow this protocol. No build chat may improvise architecture, re-open locked spec decisions, or add unapproved dependencies.

---

## 1. Source-of-Truth Hierarchy

If any older note conflicts with a newer locked spec, precedence is strictly:
1. `specs/pass-4-unification.md` (`v1.4-pass4-spec`) — **Highest authority** (supersedes Passes 1–3 where explicitly noted).
2. `specs/pass-3-interaction.md` (`v1.3-pass3-spec`)
3. `specs/pass-2-shell-core.md` (`v1.2-pass2-spec`)
4. `specs/pass-1-foundation.md` (`v1.1-pass1-spec`)
5. `specs/INDEX.md` & `manifests/*`
6. `specs/BUILD_STATE.md` — Live record of completed phases, commits, and cleared gates.

---

## 2. Interim SDDM vs Final `greetd` Rule (Strict)

- **Chats 1–7 (Development Bridge Only):** The dev machine may continue using its existing untouched `sddm` installation solely so the developer can log into Hyprland while building the desktop. **Do not** theme SDDM, write SDDM configs into the repo, or add `sddm` back into `manifests/`.
- **Chat 8 (Cutover):** Implement and verify the unified Quickshell lock (`kelm:lock`) + `greetd` login (`/etc/greetd/hypr-greeter.lua`, `/etc/pam.d/greetd`, `/var/cache/kelm-greeter/`). Once verified on hardware, disable/remove interim `sddm`.
- **Chat 9 (`install.sh`):** Clean-install manifests and `install.sh` enable `greetd` directly and contain **zero** references to `sddm`.

---

## 3. Non-Negotiable Guardrails (Never Violate / Never Reintroduce)

- **Permanently Dropped / Forbidden:** `sddm` (in final manifests/installer), `hyprlock`, `satty`, `yazi`, `ttf-iosevka`/`ttc-iosevka`, `zap` naming, scratchpad, `Canvas`, `QtMultimedia`/`MediaPlayer`, `qt6-imageformats`, `SoundEffect`, light mode, `ColorQuantizer`/wallpaper watchers, `cam-watch`, pre-baked blurred wallpapers, swipe pagers, full-screen transparent `PanelWindow`/click-catchers, animated Wayland surface resizing (`implicitWidth`/`implicitHeight`), `DesktopEntry.execute()`, `execString`, `hyprctl reload` for live theme swaps, `systemctl restart systemd-logind`, `nvidia-smi`/NVML polling, `nvidia-persistenced.service`, `tlp`, `libva-nvidia-driver`, `libva-intel-driver`, `xf86-video-intel`, `nvidia*` in `mkinitcpio` `MODULES=()`, idle polling timers.
- **Locked Invariants:**
  - 5 Pure Neutral Obsidian surfaces (`#0C0C0C`, `#141414`, `#1C1C1C`, `#242424`, `#2C2C2C`) are **never** mutated by accent changes.
  - Hyprland windows stay `rounding = 0` + `1px` border; shell chrome is rounded (`28px` bar modules, `10–12px` inner squircles, `16–18px` outer popups), borderless inside, `1px #303030` outer edge only when Blur OFF.
  - Single `kelm-shell.service`, `LazyLoader` `185ms` teardown grace, single `ModalController` + `HyprlandFocusGrab` (never mixed with `PopupWindow.grabFocus`), apps spawned strictly via `uwsm-app --`, logout via `uwsm stop`.
  - Host B defaults to Intel-only `AQ_DRM_DEVICES=/dev/dri/intel-igpu` (`:/dev/dri/nvidia-dgpu` opt-in only); `skwd-walld.service` + picker pinned to Intel Vulkan/EGL/VA-API; `btop` GPU info off; `kelm-doctor` strictly passive sysfs-only.
  - Repo stays 100% LF line endings (UTF-8 without BOM). Final `install.sh` is a pure-Bash standalone copy-installer with `jq` SHA256 ledger.

---

## 4. Locked 10-Step Build Route (One Phase Per Fresh Chat)

| Step | Scope | Build Gates Owned |
| :--- | :--- | :--- |
| **Pre-Build 0** | Optimize `Lumen` static idle pointer; pack 5 stripped cursor `.tar.xz` (`assets/cursors/`, `<10 MB`); vendor inverted `kelm-minimal` rEFInd (`assets/refind/kelm-minimal/`); stage `Waycat.ttf` & `lucide-font` (`assets/fonts/`). | `LUMEN_RELEASE_GATE`, `REFIND_THEME_SLOT` |
| **Chat 1** | Base OS configs, per-host GPU/driver rules, DRM & RTD3 udev (`99-kelm-drm.rules`, `80-nvidia-pm.rules`), `hyprland.lua` + `lua/*.lua`, `hypridle`, `90-kelm.conf` (`systemctl reload systemd-logind`). *(Interim SDDM stays dev-only).* | `HYPRLAND_057_VERIFY`, `HOSTB_D3COLD_SUSPEND_GATE` |
| **Chat 2** | `kelm-theme` (atomic `flock` state + rollback + `sync-greeter`), `matugen` templates, static `Theme.qml` + `FileView`/`JsonAdapter` + IPC reload, `lua/theme.lua`, Kitty/CLI/GTK3-4/Qt6/Firefox/mpv skins, XCursor parity. | `QUICKSHELL_032_VERIFY` (theme/IPC core) |
| **Chat 3** | Quickshell Top Bar (`kelm:bar`): `orbit` & `single`, `Waycat`, `PrivacyDots`, `WeekStrip`/`MonthGrid`, `SystemTray`, `BatteryPopup`, `ActionReceipt`. | `BAR_STYLES_EXTENSIBLE`, `CLOCK_STYLE_GATE` |
| **Chat 4** | Control Center & Quick Toggles (`ModalController`, `kelm:popup`): Compact Vertical Drawer (`orbit`) + Wide Dashboard (`single`), `WifiPage`, `BluetoothPage`, `SoundPage`, `BlurController`, `GameMode`, `Caffeine`, `Night Light`, `SysStats`. | `QUICKSHELL_032_VERIFY` (services/focus) |
| **Chat 5** | Unified `kelm` Launcher, collision-safe keyword registry (incl. `bar`, `cat`, `cursor`, `walls`, `clip`), frecency/context menu, `uwsm-app --` spawning, `cliphist` private preview. | `LAUNCHER_UI_MERGE_GATE` |
| **Chat 6** | `skwd-wall-v2-bin` (`skwd-walld.service` + `igpu-only.conf` + `matugen --source-color-index 0` hook + `xray = true` verification) & Standalone Accent Carousel (`Super+Shift+T`). | `WALLPAPER_THEME_GATE` |
| **Chat 7** | Notifications (`kelm:notif` unblurred, static slots, `NotifHistoryPopup`), OSD (`kelm:osd` unblurred, suppressed in GameMode), & `PowerView`. | `QUICKSHELL_032_VERIFY` (notif/OSD) |
| **Chat 8** | Unified Quickshell Lock (`kelm:lock` always-on live blur wave, rolling odometer clock, droplet-to-island padlock pill) & `greetd` Login (`/etc/greetd/hypr-greeter.lua`, `/etc/pam.d/greetd`, `/var/cache/kelm-greeter/`). **Retire interim SDDM.** | `CLOCK_STYLE_GATE` (final verify) |
| **Chat 9** | Final pure-Bash standalone `install.sh` (`--dry-run`, `jq` SHA256 ledger, zero prompts, **zero SDDM**), `kelm-doctor`, `kelm-backup`, and `kelm-minimal` ESP install. | Full E2E Host A + Host B audit |

---

## 5. Mandatory End-of-Chat Handoff Block

Every build chat **must** end by printing this exact block for the Orchestrator Chat:

```text
KELM BUILD HANDOFF — [Phase Name, e.g., Pre-Build 0]
- Repo Commit & Tag: <hash> / <tag or none>
- Files Added / Modified: <exact paths>
- Verified On: <Windows (AMD) (Hybrid) / 11 A B Host Not hardware-tested yet>
- Build Gates Updated: <GATE_NAME: + 1-line OPEN PARTIAL PASSED evidence |>
- Spec Deviations: NONE (or exact reason + requires Orchestrator approval)
- Carryover Notes for Next Chat: <max 3 bullet lines>
```
