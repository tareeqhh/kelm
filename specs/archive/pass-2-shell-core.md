# Pass 2 — Shell Core (`v1.2-pass2-spec`)

Locks **Piece #6 (Top Bar / Morphing Island + Native Wallpaper Layer)** and **Piece #7 (Control Center & Quick Settings)** on top of `v1.1-pass1-spec` (`8769eef`).

---

## 1. Shared Quickshell 0.3.2 Runtime & Surface Invariants

### 1.1 Memory, Windows & Geometry Rules
- **Single Process:** One `kelm-shell.service` Quickshell 0.3.2+ process (no separate top-level overlay processes, no external wallpaper daemon, no persistent `cam-watch` helper).
- **No Full-Screen Transparent Overlays:** Never allocate a full-screen transparent `PanelWindow` to host a bar or outside-click catcher.
- **No Animated Wayland Surface Resizing:** Never animate `PanelWindow` or `PopupWindow` dimensions (`implicitWidth` / `implicitHeight`). Use fixed per-state/per-page window bounds and animate only inner QML `Rectangle`s with integer-snapped translations (avoids Wayland configure jitter and 1x `Text.NativeRendering` glyph shimmer). Never set deprecated `width`/`height` directly on `QsWindow`.
- **Strict Lazy Lifecycle:** Every popup/drawer/subpage (`WeekStrip` peek, `MonthGrid`, `Media` card, `WaycatStatsPopup`, `BatteryPopup`, Control Center, `WifiPage`, `BluetoothPage`, `SoundPage`, standalone Accent Carousel) mounts via `LazyLoader` (for `PopupWindow`s) / `Loader` (for inner `Item`s) and tears down after a `185ms` grace timer (`> 175ms` max exit animation). Closed surfaces hold zero active QML trees or timers.
- **One Focus/Dismiss Mechanism Per Modal:**
  - Simple click-away popups (hover peeks, `BatteryPopup`, `WaycatStatsPopup`): `PopupWindow` with `grabFocus: true` (or hover-intent exit).
  - Keyboard modals (`WifiPage` password `TextInput`, standalone Accent Carousel search): `HyprlandFocusGrab` whitelisting participating windows; request `TextInput.forceActiveFocus()` after `~50ms` focus settle (`HyprlandFocusGrab.focused`). Never run both `grabFocus` and `HyprlandFocusGrab` on the same modal.
- **Motion Tokens (Locked to Pass 1 `100–180ms`, zero overshoot):**
  - `animMicro: 100` | `animClose: 120` | `animFast: 140` | `animPop: 165` | `animMove: 175`
  - Easings: `Easing.OutQuart` (enter), `Easing.InQuad` (exit), `Easing.InOutCubic` (move), `Easing.OutCubic` (micro).
- **Zero-Idle & D3cold Guardrails:**
  - **Forbidden:** `QtMultimedia` / `MediaPlayer` anywhere in `kelm` (opens `/dev/nvidia*` handles and breaks Host B `D3cold`), `Canvas` (replaced by pure QtQuick / `QtQuick.Shapes`), `ColorQuantizer` / wallpaper file watchers, `nvidia-smi` / NVML polling, and idle polling `Timer`s.
  - **Hover-Only System Telemetry (`SysStats`):** Refcounted `users > 0`, reads `/proc/stat` and `/proc/meminfo` via `FileView`. GPU probe selects AMD `gpu_busy_percent` on Host A and Intel `rc6_residency_ms` on Host B, checking `/sys/bus/pci/devices/<BDF>/power/runtime_status` first (`suspended` -> `D3cold`, never wakes RTX 3050).

### 1.2 Chrome Geometry & Blur ON/OFF Contract
- **Geometry Separation:** `rounding = 0` + `1px` borders apply **strictly to Hyprland app windows** (Pass 1 Piece #5). Shell chrome uses smooth rounded geometry: `28px` pill/circle resting modules, `10–12px` squircle inner cards/tiles/sliders, `16–18px` outer popups.
- **Borderless Inner Chrome:** Inner tiles, sliders, and notification cards have **no borders**—hierarchy comes from the locked +8 RGB obsidian elevation steps (`#141414` base -> `#1C1C1C` card/tile -> `#242424` sub-drawer/popup -> `#2C2C2C` hover). Accent `1px` outline is reserved strictly for active/keyboard-focused selection cards (e.g., Accent Carousel).
- **Surface Alpha & Blur-OFF Separation (6-bit LCD Safe):**
  - RGB hexes (`#141414`..`#2C2C2C`) and text (`#ECECEC` / `#C4C4C4` / `#A0A0A0`) stay 100% unchanged and opaque in both modes.

| Surface Token | Blur ON | Blur OFF |
| :--- | :--- | :--- |
| Base / Bar / Popup (`#141414`) | `alpha: 0.82` (no outer border) | `alpha: 1.00` + **`1px #303030` outer edge** (prevents bleeding into `#0C0C0C`/`#141414` terminals) |
| Card / Tile (`#1C1C1C`) | `alpha: 0.86` (borderless) | `alpha: 1.00` (borderless) |
| Sub-Drawer / Nested (`#242424`) | `alpha: 0.88` (borderless) | `alpha: 1.00` (borderless) |
| Hover (`#2C2C2C`) | `alpha: 0.92` (borderless) | `alpha: 1.00` (borderless) |

- **Blur Isolation & Two-Phase Handshake (Always-On Live Lock Blur):**
  - Hyprland global `decoration:blur:enabled = true` remains **permanently enabled** with low-pass tuning (`passes = 1`, `size = 4–5`, `noise = 0`, `vibrancy = 0`).
  - Explicit layer namespaces: `kelm:bar`, `kelm:popup`, `kelm:lock`, `kelm:wallpaper` (never blur `quickshell:.*`). In-session blur rules set `ignore_alpha = 0.05` and `xray = true` (avoids per-frame layer re-blur on Host A; syntax verified under `HYPRLAND_057_VERIFY`).
  - Effective state: `effectiveBlur = userBlurEnabled && !gameMode`. Toggles **only** named in-session window (`no_blur`) and layer (`kelm:bar`, `kelm:popup`) rules—never touches `kelm:lock`, `greetd`, or `misc.session_lock_blur` (lock/login stays 100% live spreading blur, zero pre-baked blurred wallpapers).
  - **Two-Phase Handshake:**
    - Turning OFF: set QML surface alpha -> `1.00` + outer `#303030` hairline **first**, then disable Hyprland in-session blur rules.
    - Turning ON: enable Hyprland in-session blur rules **first**, then apply frosted alpha on command exit.

---

## 2. Piece #6 — Top Bar / Morphing Island + Native Wallpaper Layer

### 2.1 Pluggable Bar Styles (`BAR_STYLES_EXTENSIBLE`)
Style switching lives inside the `kelm` unified launcher menu (ghost/dummy preview cards per style). v1 ships **2 distinct styles** sharing the exact top-center lock-continuity anchor, leaving `BAR_STYLES_EXTENSIBLE` open for additional styles later:

1. **`orbit` (Default v1 Style — 3-Module Reactive Island):**
   - **Window Envelope:** Single centered `PanelWindow` (`kelm:bar`, `implicitWidth: 520`, `implicitHeight: 28`, `topMargin: 5`, `exclusiveZone: 33`, `mask: Region` covering only the 3 active module items).
   - **Modules:**
     - **Left Circle (`28x28`):** `Waycat.ttf` icon (`G` static at rest = 0% CPU; `A–E` running strictly on hover or active MPRIS; optional `always` mode toggle). Hover (`260ms`) -> lazy `WaycatStatsPopup` (CPU/RAM/GPU). LMB -> lazy compact Music Card (`272x126` @ 1080p / scaled @ 768p); MMB -> play/pause; RMB -> `kelm` launcher; Scroll -> volume ±5% (`50ms` cooldown + OSD).
     - **Center Pill (`height: 28`):** Resting shows `HH:MM` (`Inter 500 tnum`, minute-precision `SystemClock`) + event-driven PipeWire `PrivacyDots` (red=screen-share, green=camera, amber=mic; `Loader`-gated, 0 objects idle).
       - **Workspace Switch Morph (`orbit` only):** On workspace change, clock smoothly transitions out (`120ms`) and displays animated workspace dots inside the center pill for **`1.0–1.5s`**, then transitions back to `HH:MM`. Zero workspace dots at rest.
       - **Hover (`~150ms`):** Spawns lazy `PopupWindow` with current desktop badge (`Desktop N`), `WeekStrip` (`[-2..+2]` 5-day strip), and active `SystemTray` items.
       - **LMB:** Expands to lazy full `MonthGrid` (`Esc` / outside-click dismiss). **MMB:** toggles DND (dims clock to `#A0A0A0`).
     - **Right Circle (`28x28`):** Wi-Fi glyph centered inside a **`QtQuick.Shapes` (`ShapePath` + `PathAngleArc`, `Shape.CurveRenderer`)** circular battery ring (`2px` stroke; `#ECECEC` normal, `#E8AC4C` <=20%, `#F07070` <=10%, `#4CCCA4` charging/plugged; subtle charging brightness/opacity pulse strictly while `charging && percent < 1.0 && visible`). Hover (`260ms`) -> lazy `BatteryPopup`. LMB -> Piece #7 Compact Control Center; MMB -> mute; Scroll -> volume ±5%.
   - **Synchronized Reactive Motion:** When the center expands (e.g., `420px` Accent Carousel) or a flanking module opens, outer circles translate smoothly outward (`integer-snapped x`, `140–165ms`, damped) inside the fixed `520px` envelope.
   - **Lock -> Desktop Continuity (Piece #4 Bridge):** On lock, Left & Right circles glide inward and fade out (`120ms`) as live 4-edge blur spreads; Center pill remains at identical `(x, y)` and morphs straight into Piece #4's padlock droplet. Reverses seamlessly on unlock.

2. **`single` (Secondary v1 Style — Unified Dynamic Capsule):**
   - **Window Envelope:** Single centered `PanelWindow` (`kelm:bar`, fixed max resting envelope, `implicitHeight: 28`, `topMargin: 5`, `exclusiveZone: 33`).
   - **Resting Contents:** `[Waycat] · [3+ dynamic WS dots (up to 8)] · [HH:MM + PrivacyDots] · [elided MPRIS title if playing (capped 220px @ 768p / 280px @ 1080p)] · [Wi-Fi] [Audio] [Horizontal BatteryIcon + NN%]`. **Zero `SystemTray` icons at rest.**
   - **Hover Peek (`LazyLoader` -> `PopupWindow`):** `WeekStrip`, active `SystemTray`, current desktop indicator, and compact media controls.
   - **Click:** Clock -> `MonthGrid`; Status/Peek -> Piece #7 Wide Dashboard.
   - **Lock Continuity:** Capsule contracts/morphs directly into Piece #4's top-center padlock pill.

### 2.2 Horizontal Battery Icon (`single` Bar & `BatteryPopup`)
- Pure QtQuick `Rectangle` shell (`1px` stroke + terminal nub + proportional inner fill + centered bolt/plug glyph; zero `Canvas`).
- **Charging Animation:** **macOS-style Liquid Shimmer Sweep** (`clip: true` highlight band gliding left-to-right across the filled bar, ~`2.2s` cycle), strictly gated to `charging && !full && visible` (0 frames when full or discharging).

### 2.3 Standalone Accent Carousel (1:1 Reference Style)
- **Trigger:** Dedicated keybind (`Super+Shift+T`) / IPC call (kept standalone outside the `kelm` app launcher menu so it expands directly from the center island with synchronized `orbit` flanking circle motion).
- **Layout:** Centered `LazyLoader` -> `PopupWindow` (`420x136` @ 1080p, scaled cleanly for 768p), searchable header + `N/M` counter + horizontal obsidian card carousel.
- **Scope (Pass 1 Piece #10 Lock):** Fixed obsidian surfaces (no light mode). Cards represent the 6 presets (`silver`, `ice`, `lime`, `brass`, `teal`, `violet`), custom `#RRGGBB`, and `Wallpaper (one-shot)` OKLCH-clamped extractor. Focused card gets a `1px` accent outline; live debounced preview (`180ms`), `Enter` commits, `Esc` reverts.

### 2.4 Native Wallpaper Layer
- One `WlrLayer.Background` `PanelWindow` per screen (`kelm:wallpaper`), single `Image` (`fillMode: Image.PreserveAspectCrop`, `asynchronous: true`, `cache: false`, `sourceSize` clamped to `min(screenSize, nativeSize)`).
- Static images only (zero GIF/video). Freezing idle redraws (`QsWindow.updatesEnabled = false` after first paint, re-enabled on wallpaper/screen change) gated behind hotplug verification at build time.

---

## 3. Piece #7 — Control Center & Quick Settings

### 3.1 Dual Style-Matched Layouts (Shared Components & Services)
Mounted via `LazyLoader` -> fixed-bounds `PopupWindow` (`kelm:popup`), animating only the inner `Rectangle` (`140–165ms` enter / `120ms` exit, `185ms` teardown grace):

- **`orbit` -> Compact Vertical Drawer (Right-Anchored under Right Circle):**
  - Bounds: `360x448` @ 1366x768 | `384x480` @ 1080p.
  - Structure: Rich tiles row (`Wi-Fi`, `Bluetooth`, `Power` [auto-hides if unsupported]) -> 5 circular icon toggles (`Blur`, `DND`, `Caffeine`, `Game Mode`, `Night Light`) -> 3 stacked squircle sliders (Volume + `%` + inline App Audio drawer chevron, Brightness + `%`, Night Light warmth `K`) -> Lower zone (`NotifPanel` swapping inline to `ControlDrawer` for App Audio / paired BT devices).
- **`single` -> Centered Wide Dashboard (Anchored under Center Capsule):**
  - Bounds: `760x308` @ 1366x768 | `840x328` @ 1080p (fits 768p vertically at ~40% screen height).
  - Structure: Left `MusicCard` (`160x160` cover `sourceSize`, `RotationAnimator` gated to `playing && visible`) · Center top (Rich tiles + 5 circular toggles — zero hidden swipe pager) · Center middle (3 sliders) · Center bottom (`MonthGrid` + compact `NotifPanel`, swapping inline to `ControlDrawer`) · Right vertical meters (`CPU`, `RAM`, `GPU`, `BAT`, strictly refcounted to `visible`).
- **Shared Lazy Subpages (Fixed `360x440` Bounds):** `WifiPage`, `BluetoothPage`, `SoundPage` (per-app mixer + `120%` boost cap turning `#F07070` >100% + mic volume/source picker).
- **Dismiss & Navigation:** `Esc` backs out of inline drawer/subpage first, second `Esc` closes Control Center; outside click dismisses; `Tab`/Arrows/`Enter` keyboard nav; scroll over sliders steps value ±2–5%.

### 3.2 Control-to-Service Contract (Quickshell 0.3.2)

| Control | Backend / Service | 0.3.2 Guardrails & Fallbacks |
| :--- | :--- | :--- |
| **In-Session Blur** | Shared `BlurController` (named Hyprland rules) | Two-phase handshake; never touches `kelm:lock` or global `decoration:blur:enabled`. |
| **Game Mode** | `GameMode` -> `BlurController` + `NotifCenter` + Hyprland batch | Routes blur strictly through `BlurController` (`effectiveBlur = userBlurEnabled && !gameMode`); saves/restores DND, animations, gaps, VFR. Never touches `shadow`/`rounding`/lock blur. |
| **Wi-Fi** | Hybrid: `Quickshell.Networking` (read) + `nmcli` (connect/disconnect/password) | Instant reactive bar status at 0% polling; `nmcli` avoids #802 disconnect-reconnect loop. `WifiDevice.scannerEnabled` strictly gated to `WifiPage.visible` and cleared on close/destruction. |
| **Bluetooth** | `Quickshell.Bluetooth` + `rfkill unblock bluetooth` | `adapter.discovering` strictly gated to `BluetoothPage.visible && powered` and cleared on close/destruction. |
| **Audio / Mixer** | `Quickshell.Services.Pipewire` (`PwObjectTracker`) | Native `PwNodeAudio.volume` writes confirmed fixed in 0.3.2 for BT `volumeStep == -1` (keep `wpctl` fallback if node unavailable). Per-app `streamUsers` refcounted to open audio drawer/`SoundPage` only. Pure event-driven PipeWire privacy tracking (`cam-watch` dropped). |
| **Brightness** | `brightnessctl -c backlight` (one-shot `Process`) | `70ms` debounce; zero idle polling; hides/disables cleanly if no backlight exists. |
| **Power Profiles** | `Quickshell.Services.UPower` `PowerProfiles` / `powerprofilesctl` | Initialize `availableProfiles = []`; expose `available = length > 0`. Auto-hides tile on Host A if `power-profiles-daemon` is absent or unsupported (never fakes profiles). |
| **Night Light** | `hyprsunset` IPC (`hyprctl hyprsunset temperature` / `identity`) | `90ms` debounce; disable calls `identity` (zero gamma flash); persist state via `FileView.setText()`. |
| **Caffeine** | Managed `systemd-inhibit --what=idle` hold process | Replaces unreliable Hyprland layer-shell `IdleInhibitor`; verify interaction with `hypridle` under `HYPRLAND_057_VERIFY`. |
| **DND & Notifications** | `Quickshell.Services.Notifications` (`NotificationServer`) | Shell-owned `dnd` boolean + optional timed chips (`30m`/`1h`/`2h`/`inf`); `imageSupported: false`; critical urgency bypasses DND; notification body rendered with **`Text.PlainText`** (prevents markup injection). |
| **MPRIS Media** | `Quickshell.Services.Mpris` (`MprisPlayer`) | Refcounted `progressUsers` drives `1s` `player.positionChanged()` timer strictly while `visible && playing && positionSupported`. Zero `QtMultimedia`. |

---

## 4. Open Build Verification Gates (Carried Forward + New)
- `HYPRLAND_057_VERIFY` (Pass 1, extended): Verify Hyprland 0.57 named window/layer rule `set_enabled` IPC syntax, `xray = true` on `kelm:bar`/`kelm:popup`, `GameMode` batch syntax, and `systemd-inhibit` vs `hypridle` (`ignore_wayland_inhibit = false`).
- `QUICKSHELL_032_VERIFY` (New): Verify `Shape.CurveRenderer` availability on Arch Qt6/Quickshell 0.3.2, `HyprlandFocusGrab` + `TextInput` focus reliability, `QsWindow.updatesEnabled = false` monitor-hotplug safety on `kelm:wallpaper`, and `lsof -p $(pidof quickshell) /dev/nvidia*` returning zero handles on Host B.
- `BAR_STYLES_EXTENSIBLE` (Open): Plugin slot in `kelm` bar-style loader reserved for future rail/notch/classic styles without refactoring Pass 2 core services.