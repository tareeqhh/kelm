# kelm — Redesign v2 Canonical Specification

- **Status:** `LOCKED` (Single canonical source of truth for Chats `6A`–`6H`)
- **Supersedes:** Quarantined `specs/archive/pass-{1..4}*.md` (permanent `git rm -rf` scheduled in Chat `6H`)
- **Repository:** `tareeqhh/kelm` (`main`, LF line endings, UTF-8 without BOM, zero `$HOME`/`/etc` symlinks back into `~/kelm`)
- **Target Runtime:** Arch Linux + Hyprland `0.57.2` (Lua) + Quickshell `0.3.2` + `uwsm` + `greetd` + headless `awww`
- **Hosts (`scale = 1` on both):**
  - **Host A:** Lenovo 81H5 — AMD A6-9225 / Stoney Radeon R4 (`amdgpu`), 8 GB RAM, `1366x768 @ 60Hz`
  - **Host B:** Acer ALG `AL15G-53` — Intel Core i5-13420H + NVIDIA RTX 3050 Laptop (`i915` + `nvidia-open >= 620.85.02`, RTD3 `D3cold`), 16 GB RAM, `1920x1080`

---

## 1. Visual Language, Color Contract & 13-Theme Atomic Engine v2

### 1.1 Opaque Canonical Color Contract
- All canonical palette tokens are stored strictly as **opaque 6-digit `#RRGGBB`** (never `#RRGGBBAA` or `#AARRGGBB`; opacity/alpha is applied at render time in QML/CSS).
- **Strictly Dark Mode Only:** Zero light mode, zero light theme presets, zero `color-scheme` light flips.
- **Redesign v2 Shell Surfaces:**
  - Floating shell surface: `#0A0B0E`
  - Notch shell surface: `#08090B`
  - Elevated inner card: `#131418`
  - Hover/selection surface + `1px` subtle hairline border
  - Blur-OFF outer edge fallback: `1px #303030`
- **Fixed Semantic Tokens (Immutable across all themes):**
  - `semantic.ok`: `#4CCCA4`
  - `semantic.warn`: `#E8AC4C`
  - `semantic.danger`: `#F07070`
  - `semantic.info`: `#6CB4EC`
- **Legacy Obsidian Compatibility (CLI / Terminal / Chat 3–5 QML Aliases):**
  - Legacy 5-tier obsidian tokens (`#0C0C0C`, `#141414`, `#1C1C1C`, `#242424`, `#2C2C2C`) remain available as marked compatibility aliases in `Theme.qml` until pruned across Chats `6B`–`6G`, and keep terminal ANSI `color0 = #1C1C1C` legible on 6-bit LCD panels.

### 1.2 13 Dark + Dynamic Themes
Every theme ships with dark obsidian surfaces, 6 preview swatch dots (consumed by the `6F` Horizontal Theme Picker), primary/secondary/muted accents, and border/text tokens:
1. `dynamic` — One-shot `matugen --source-color-index 0` wallpaper-derived accents over fixed dark obsidian surfaces.
2. `anime` — Default theme (obsidian + periwinkle/sky-blue accent; supports wallpaper-adaptive accent mode).
3. `atelier`
4. `catppuccin`
5. `everblush`
6. `everforest`
7. `gruvbox`
8. `gruvbox-material`
9. `kanagawa`
10. `mono`
11. `nord`
12. `rose-pine`
13. `tokyo-night`

### 1.3 Atomic `kelm-theme` Engine & Greeter Sync
- **Transaction Model:** `kelm-theme` acquires `flock` on `$XDG_STATE_HOME/kelm/.theme.lock`, stages generated outputs into `$XDG_STATE_HOME/kelm/gen/<sha256-short>/`, validates JSON & invariants, `fsync`s files, and atomically flips `$XDG_STATE_HOME/kelm/generated -> gen/<hash>`. Retains current + 1 previous generation (`kelm-theme rollback`).
- **Persisted Theme State (`$XDG_STATE_HOME/kelm/theme-state.json`):** Stores active theme, adaptive flag, active `bar-style` (`orbit` | `island` | `notch`), and per-theme last-selected wallpaper path.
- **Live Reloads (Zero Shell Restart, Zero `hyprctl reload`):**
  - Quickshell: `qs -c kelm ipc call theme reload` (`Quickshell.watchFiles = false`, `FileView { watchChanges: false; blockLoading: true }` + `JsonAdapter`).
  - Hyprland `0.57.2`: `hyprctl eval 'hl.config(...)'` for live border/background color updates only.
  - Kitty: atomic copy to `~/.config/kitty/kitty-theme.conf` + `pkill -USR1 -x kitty`.
  - CLI/Toolkits: `fish` (`conf.d/kelm-colors.fish`), `starship`, `fastfetch`, `btop` (`save_config_on_exit = False`, optional `SIGUSR2`), `zathura`, GTK3/GTK4 (`adw-gtk3-dark` via `gsettings` + `@define-color` CSS, no wildcards), and atomic real-file `qt6ct` (`Fusion`, expanded absolute scheme path, no Kvantum, no symlinks).
- **Greeter Sync (`sudo kelm-theme sync-greeter [user]`):** Atomically copies `0644` `theme.json`, active wallpaper copy, and active `bar-style` into `/var/cache/kelm-greeter/` so `greetd` never touches `$HOME`.

---

## 2. Typography & Responsive Laptop Scaling

### 2.1 Typography Contract
- **Display (`fontDisplay`):** `"SF Compact Display"` (tight tracking; Heavy/Black weight token for hero lockscreen clock; Medium/Semibold for bar clock and headings; AUR `apple-fonts`).
- **UI Body (`fontUi`):** `"SF Compact Text"` (weight `500` Medium for crisp small-size legibility at 768p and 1080p).
- **Monospace (`fontMono`):** `"Monaspace Neon"` (`otf-monaspace`, Kitty/code) + `"Symbols Nerd Font Mono"` fallback (`ttf-nerd-fonts-symbols-mono`).
- **Icon/Mascot Fonts:** Bundled `Waycat` and `lucide` (`assets/fonts/`).
- **Tabular Numerals:** `font.features: ({ "tnum": 1 })` mandatory on all clocks, timers, and percentage readouts.

### 2.2 Live Responsive Scaling (`Scale.qml`)
Computed live from `Screen.width` / `Screen.height` so one QML codebase scales cleanly across Host A (`1366x768`) and Host B (`1920x1080`):

| Token | Host A (`1366x768`) | Host B (`1920x1080`) |
| :--- | :--- | :--- |
| `barHeight` | `27` | `29` |
| `collapsedPillWidth` | `72` | `78` |
| `topGap` | `9` | `11` |
| `notchTopGap` | `0` | `0` |
| `orbitDiameter` | `27` | `29` |
| `orbitGap` | `6` | `8` |
| `innerPadding` | `9` | `10` |
| `popoverRadius` | `14` | `16` |
| `expandedOrbitSize` | `210x76` | `240x88` |
| `musicCardSize` | `280x110` | `320x125` |
| `expandedNotchHeight` | `40` | `43` |
| `ccSize` | `350x375` | `400x430` |
| `launcherSize` | `440x380` | `500x440` |
| `pickerSize` | `1020x230` | `1160x265` |
| Wallpaper card Center (`16:9`) | `290x163` | `340x191` |
| Wallpaper card `±1` (`16:9`) | `195x110` | `225x127` |
| Wallpaper card `±2` (`16:9`) | `140x79` | `160x90` |
| Wallpaper card gap | `12` | `14` |

---

## 3. Hyprland `0.57.2` Lua Motion, Corners, Blur & Layer Rules

### 3.1 Window Corners, Borders & Frosted Blur
- **Corners:** `decoration.rounding = 6` (marked as a 1-line revert to `0` if rejected live).
- **Borders:** `border_size = 1`; theme-tinted active border, subtle inactive border; `shadow.enabled = false`; `debug.vfr = true`.
- **Frosted Translucent Blur (Host-Adaptive):**
  - Base (`lua/settings.lua`): `decoration.blur.enabled = true`, `new_optimizations = true`, `xray = true` on floating glass layers, translucent dark `kitty` terminal tuned for frost + legibility.
  - Host A (`hosts/amd/host.lua`): `passes = 2`, `size = 5` (or `6` verified smooth at 60fps on Radeon R4).
  - Host B (`hosts/hybrid/host.lua`): `passes = 3`, `size = 7`.
- **Blur Isolation & `BlurController` Two-Phase Handshake:**
  - `effectiveBlur = userBlurEnabled && !gameMode`.
  - Disabling: QML sets opaque `1.00` + `1px #303030` outer edge FIRST -> disables named Hyprland layer rules (`kelm:bar`, `kelm:popup`) via `_G.kelm_set_session_blur(false)`.
  - Enabling: enables named Hyprland layer rules FIRST -> restores translucent alpha on exit.
  - `kelm:lock` and `kelm:polkit` are never blurred/toggled by `BlurController`.

### 3.2 Native Spring Motion & `noanim` Layer Rules
- `windowsIn`, `windowsOut`, `windowsMove`: native Hyprland `spring` (`mass = 1.0`, `stiffness = 75`, `damping = 15`), speed `4.5` ds; `dimAround = false` (no popover dim-flash).
- `workspaces`, `workspacesIn`, `workspacesOut`: horizontal `slide`, critically-damped `spring` (`1.0 / 85 / 18`) or `easeOutQuint` (`0.22, 1, 0.36, 1`), speed `3.5–4.0` ds.
- `border`: `quick` / `almostLinear`, speed `3.4` ds (`borderangle` disabled).
- `layers`: explicit **`noanim` layer rule on all 6 Quickshell namespaces** (`kelm:bar`, `kelm:popup`, `kelm:lock`, `kelm:polkit`, `kelm:osd`, `kelm:notif`) so Hyprland never double-animates or flashes black boxes over Quickshell QML morphs; `fade` for standard non-shell layers.

---

## 4. Quickshell `0.3.2` Runtime, 60fps Anti-Glitch Motion & Services

### 4.1 Hard Invariants
- Single `kelm-shell.service` process; **`80–100 MB` RAM ceiling**; **`~0%` idle CPU** (zero idle polling timers).
- **Two-Phase 60fps Anti-Glitch Motion:** Never animate Wayland surface dimensions (`implicitWidth`/`implicitHeight` on `PanelWindow`/`PopupWindow`); allocate fixed per-state bounds and animate only integer-snapped inner QML items.
- **Strict Lazy Lifecycle:** Popups/drawers/pickers mount via `LazyLoader` and tear down after a **`185ms`** grace timer.
- **Config Reloads:** `Quickshell.watchFiles = false`; `FileView` + `JsonAdapter` triggered via IPC.
- **Modal & Focus Ownership:** Single `ModalController` + single `HyprlandFocusGrab` (`~50ms` focus settle before `TextInput.forceActiveFocus()`, `~400ms` passive-`cleared` grace guard for Hyprland `0.57.2`). Never mix `PopupWindow.grabFocus` with `HyprlandFocusGrab`.
- **Action Receipt IPC:** `qs -c kelm ipc call receipt trigger <message> <tone>` (`1.2s` single-shot display inside active bar center).

### 4.2 Service Contracts
- **Wi-Fi:** `Quickshell.Networking` (read) + `nmcli` (connect/disconnect/password, `#802` guard); `scannerEnabled` strictly gated to open Wi-Fi view.
- **Bluetooth:** `Quickshell.Bluetooth` + `rfkill unblock bluetooth`; `discovering` strictly gated to open BT view while powered.
- **Audio / PipeWire:** `PwObjectTracker`, `120%` volume clamp (`#F07070` indicator above `100%`), `wpctl set-volume -l 1.2` fallback; event-driven PipeWire privacy tracking.
- **Brightness (`BrightnessService`):** Smooth `~120ms` interpolated `brightnessctl` ramp (6–8 steps, clean cancellation/retargeting on rapid holds, zero idle timers, graceful auto-disable if no backlight exists).
- **Power Profiles:** `PowerProfiles` with empty-safe init and graceful Host A auto-hide when absent/unsupported.
- **Night Light:** `hyprsunset` with `90ms` debounce and `identity` reset on disable.
- **Caffeine:** Managed `systemd-inhibit --what=idle` process.
- **Notifications (`NotificationServer`):** `#1398`/`#1557` safety flags (`imageSupported: false`, `bodyImagesSupported: false`, `bodyMarkupSupported: false`, `keepOnReload: false`), `Text.PlainText`, upsert by `id`.
- **Clipboard (`cliphist` v0.7.0):** Raw `<id>\t<preview>` parsing (never `-fields`), numeric ID validation, single-selection lazy preview decoded after `120ms` debounce to private `$XDG_RUNTIME_DIR/kelm/clip-preview` (`0700`), wiped on row change/close.

---

## 5. Headless `awww` Wallpaper Pipeline & `wallthumbs`

- **External Catalog (Strictly Outside Git):** `~/Pictures/Wallpapers/{dynamic,anime,atelier,catppuccin,everblush,everforest,gruvbox,gruvbox-material,kanagawa,mono,nord,rose-pine,tokyo-night}/`. Never commit wallpaper binaries to `~/kelm/`.
- **Headless Service:** UWSM-compatible user unit `awww-daemon.service` bound to `graphical-session.target` (zero Vulkan picker overhead; replaces `skwd-wall-v2-bin` / `skwd-walld.service`).
- **Apply Command (`kelm-wall`):**
  - Runs `awww img <path> --transition-type fade --transition-duration 0.38 --transition-fps 60` (uniform `380ms` crossfade, zero directional/radial wipe).
  - Persists last-selected wallpaper for the active theme in `theme-state.json`.
  - When active theme is `dynamic` (or `anime` in adaptive mode), runs one-shot `matugen --source-color-index 0` to re-tint accents atomically while keeping dark obsidian surfaces fixed.
  - Updates `/var/cache/kelm-greeter/` when greeter sync is configured.
- **Thumbnail Pre-Cacher (`~/.cache/kelm/wallthumbs/`):** Generates `480x270` cached JPEG/WebP thumbnails keyed by normalized path + mtime + size (via `ffmpeg` already installed; never pulls `qt6-imageformats`).

---

## 6. Redesign v2 UI Modules (`6B`–`6G`)

- **Top Bar (`6B`) — 3 Pluggable Styles:**
  1. `Orbit Trio` (`orbit`, default): centered pill + flanking circular satellites (`orbitDiameter` / `orbitGap`), reactive morphing, music card (`280x110` / `320x125`), expanded orbit (`210x76` / `240x88`).
  2. `Single Island` (`island`): unified floating top-center capsule (`topGap` `9` / `11`).
  3. `Small Notch` (`notch`): flush top-edge notch (`notchTopGap: 0`, `expandedNotchHeight` `40` / `43`).
  - System Tray is explicitly **deferred**.
- **Inline OSD & Privacy-First Notification Ticker (`6C`):**
  - Bar-inline OSD (volume, mic, brightness; suppressed in `GameMode`).
  - Privacy-first masked vertical odometer Notification Ticker integrated cleanly without full-screen blur churn.
- **Unified Control Center (`6D`):**
  - `350x375` (Host A) / `400x430` (Host B), frosted glass (`kelm:popup`), quick toggles, sliders, and inline Wi-Fi & Bluetooth subpages.
- **1:1 Launcher (`6E`):**
  - `440x380` (Host A) / `500x440` (Host B), `uwsm-app --` spawning, prefix-free `qalc` calculator row, `cliphist` v0.7.0 mode with private `$XDG_RUNTIME_DIR/kelm/clip-preview`, and collision-safe `kelm` keyword modes.
- **Horizontal Theme Picker & 5-Card Wallpaper Picker (`6F`):**
  - Both hosted in `1020x230` (Host A) / `1160x265` (Host B) picker frame.
  - Theme Picker: all 13 dark+dynamic themes with 6 swatch dots each, instant preview, commit via `kelm-theme`.
  - Wallpaper Picker: 5-card `16:9` hybrid carousel (`Center`, `±1`, `±2` responsive sizes) reading `~/.cache/kelm/wallthumbs/` and applying via `380ms` headless `awww` fade.
- **Entry Face, Polkit & Power Menu (`6G`):**
  - **Bar-Aware Dimmed Lockscreen (`kelm:lock`):** `WlSessionLock` + PAM, bar-aware continuity, dimmed backdrop (no blur dependency), SF Compact Display Heavy/Black hero clock, `hypridle` `inhibit_sleep = 3`.
  - **`greetd` Greeter:** Matches dimmed Lockscreen, reads `/var/cache/kelm-greeter/` (`0644` `theme.json`, wallpaper, `bar-style`), `Ctrl+S` session cycle, `Ctrl+U` user cycle, **zero power buttons**. Retires interim `sddm`.
  - **1:1 Polkit Pill/Notch (`kelm:polkit`):** Matches active bar style (`orbit`/`island`/`notch`).
  - **Poka-Yoke Press-and-Hold Power Menu (`kelm:popup`):** Triggered by `XF86PowerOff` (`90-kelm.conf` `HandlePowerKey=ignore`), press-and-hold confirmation for destructive actions, detached `uwsm stop` / `systemctl` commands.

---

## 7. Session, Keybinds, Hardware & Deployment Locks

### 7.1 UWSM & Keybinds
- **Session & Spawning:** `uwsm` manages the session lifecycle; all apps spawn strictly via `uwsm-app --` (never `DesktopEntry.execute()` or `execString`); logout strictly via `uwsm stop`.
- **Locked Keybinds:**
  - `Super+Q` (`kitty`), `Super+E` (`thunar`), `Super+B` (`firefox`), `Super+V` (clipboard), `Super+Space` (launcher)
  - `Super+C` (close), `Super+Shift+Q` (force kill), `Super+F` (true fullscreen), `Super+1-9` / `Super+Shift+1-9` (workspaces, no scratchpad)
  - `Super+Arrows` & `Super+H/J/K/L` (move focus); `Super+Shift+Arrows` (resize; **no `HJKL` resize**)
  - `Print` (fullscreen `grim` -> save + `wl-copy`), `Super+Shift+S` (region `slurp`+`grim` -> save + `wl-copy`; no `satty`)
  - Global `Ctrl+Shift+C` / `Ctrl+Shift+V` via `sendshortcut` (native in terminals, `Ctrl+C`/`V` in GUI apps)
- **Lid & Power Key:** Docked lid-switch disables `eDP-1` only when `#hl.get_monitors() > 1`; `/etc/systemd/logind.conf.d/90-kelm.conf` sets `HandlePowerKey=ignore` and is applied strictly via `sudo systemctl reload systemd-logind.service` (never `restart`).

### 7.2 Host A & Host B Hardware Locks
- **Host A (Lenovo 81H5 — AMD A6-9225 / Radeon R4):**
  - Built-in `amdgpu`, `mesa >= 26.2.1`, `vulkan-radeon`, `amd-ucode`, `linux-firmware`.
  - Firefox policy: `media.av1.enabled = false`, `media.mediasource.vp9.enabled = false`.
  - `mpv`: `hwdec=vaapi`, `profile=fast`. `btop`: `shown_gpus = "amd"`, `save_config_on_exit = False`.
- **Host B (Acer ALG — i5-13420H + RTX 3050 Laptop):**
  - Built-in `i915` primary + `nvidia-open >= 620.85.02` (`nvidia-utils`, `nvidia-prime`, `vulkan-intel`, `intel-media-driver`, `intel-ucode`).
  - `AQ_DRM_DEVICES=/dev/dri/intel-igpu` (Intel-only default); `/etc/udev/rules.d/99-kelm-drm.rules` + `/etc/udev/rules.d/80-nvidia-pm.rules`; **never** add `nvidia*` to `mkinitcpio` `MODULES=()`.
  - `btop`: `show_gpu_info = "Off"`, `shown_gpus = "intel"`. Firefox/mpv pinned to `/dev/dri/intel-igpu-render` + `LIBVA_DRIVER_NAME=iHD` (`mpv` `gpu-api=opengl`).
  - `kelm-doctor`: strictly passive sysfs-only D3cold verification + `lsof /dev/nvidia*`.

### 7.3 Bundled Assets, App Skinning & Installer
- **Verified Assets (`d0bbc21`):** 6-cursor lineup (`Lumen`, 4 stripped Bibata `.tar.xz` archives, system `Adwaita`) deployed to `/usr/share/icons/`; `Lumen` size `24` XCursor-only (`HYPRCURSOR_THEME` unset). Inverted `#000000` + `#FFFFFF` `kelm-minimal` rEFInd theme.
- **App Skinning:** `kitty`, `fish`, `starship`, `fastfetch`, `btop`, `zathura`, `adw-gtk3-dark` via `gsettings`, atomic real-file `qt6ct` (`Fusion`), `thunar` on-demand (no daemon).
- **Standalone Installer (`install.sh`, Chat `6H`):** Pure-Bash standalone copy deployment (zero symlinks back to `~/kelm`), `jq` SHA256 ledger, read-only `--dry-run`, GPT ESP free-space guard (`>= max(100 MiB, 20%)`).

### 7.4 Permanently Banned Stack Items
`sddm` (interim dev-only until retired in `6G`), `hyprlock`, `skwd-wall-v2-bin` / `skwd-walld.service`, `yazi`, `satty`, `Canvas`, `QtMultimedia` / `MediaPlayer`, `qt6-imageformats`, `Kvantum`, `nvidia-smi` / NVML polling, `nvidia-persistenced.service`, `libva-nvidia-driver`, `libva-intel-driver`, `xf86-video-intel`, `xf86-video-amdgpu`, `amdvlk`, `tlp`, light mode, idle polling timers, full-screen transparent click-catchers, animated Wayland surface resizing.

---

## 8. Redesign v2 Micro-Chat Build Roadmap (`6A`–`6H`)

| Chat | Scope |
| :--- | :--- |
| **`6A`** | Spec lock + Pass 1–4 archive, SF Compact typography, `Scale.qml` responsive tokens, Hyprland `0.57.2` Lua springs/rounding/blur/`noanim` layer rules, 13-theme dark+dynamic atomic engine v2, headless `awww` + `wallthumbs` pre-cacher, smooth `120ms` `BrightnessService` ramp |
| **`6B`** | Top Bar v2: `Orbit Trio`, `Single Island`, `Small Notch` + bar-style switcher (System Tray deferred) |
| **`6C`** | Bar-inline OSD + Privacy-first masked vertical odometer Notification Ticker |
| **`6D`** | Unified Control Center (`350x375` / `400x430`) + inline Wi-Fi & Bluetooth subpages |
| **`6E`** | 1:1 Launcher (`440x380` / `500x440`) with no-prefix `qalc`, `cliphist` v0.7.0 + private preview, `uwsm-app --` |
| **`6F`** | Horizontal 13-Theme Picker + 5-Card Hybrid `16:9` Wallpaper Picker (`awww` `380ms` fade + `wallthumbs`) |
| **`6G`** | Bar-aware dimmed Lockscreen (`inhibit_sleep = 3`) + `greetd` greeter (`Ctrl+S`/`Ctrl+U`, zero power buttons, retire `sddm`) + 1:1 Polkit pill/notch + Poka-Yoke press-and-hold Power Menu |
| **`6H`** | Permanent `git rm -rf specs/archive/`, manifest finalization, pure-Bash standalone `install.sh`, `kelm-doctor`, `kelm-backup`, Host A + Host B audit |
