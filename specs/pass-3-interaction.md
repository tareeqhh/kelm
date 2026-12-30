# Pass 3 — Daily Interaction Spec (`kelm` Launcher, Clipboard, Notifications, OSD & Power)

- **Baseline:** Frozen Pass 1 (`v1.1-pass1-spec` @ `8769eef`) + Pass 2 (`v1.2-pass2-spec` @ `50846d5`).
- **Scope:** Piece #8 (Unified `kelm` Launcher + Clipboard History + Wallpaper Island Carousel + Keyword Modes) and Piece #9 (Notifications, OSD Pill, Power Menu, Action Receipt & `BlurController` Namespace Matrix).
- **Runtime:** Single Quickshell 0.3.2+ process (`kelm-shell.service`) on Hyprland 0.57+ (`hyprland.lua`) + UWSM. Zero full-screen transparent `PanelWindow`s, zero full-screen click-catchers, zero animated Wayland surface resizing, `LazyLoader` `185ms` teardown grace, zero idle polling timers, zero overshoot motion tokens (`100/120/140/165/175ms`).
- **Hosts (`scale = 1` on both):**
  - **Host A:** AMD A6-9225 dual-core (`amdgpu`), 8 GB RAM, `1366x768`.
  - **Host B:** Intel i5-13420H + NVIDIA RTX 3050 hybrid (`D3cold` at idle), 16 GB RAM, `1920x1080`.

---

## Shared Modal & Surface Coordination (`ModalController`)

One singleton `ModalController` owns modal state, keyboard focus, and a single `HyprlandFocusGrab` instance across all Pass 3 keyboard modals (**Launcher**, **Wallpaper Island Carousel**, and **Power Menu**):

- **Single owner:** Opening one modal cleanly closes any other active modal before activating the new view. Never run two `HyprlandFocusGrab` instances simultaneously.
- **Disjoint drop-down topology (`kelm:popup`):** Launcher, Wallpaper Island Carousel, and Power Menu share a single fixed-bounds top-center `PanelWindow` (`WlrLayer.Overlay`, `exclusiveZone: 0`, `color: "transparent"`, `surfaceFormat.opaque: false`, namespace `kelm:popup`, wrapped in `LazyLoader` with `185ms` teardown grace).
  - Top edge sits **flush at `y = barBottom` (`0px` overlap)** with the `orbit` center island or `single` capsule — eliminating double-alpha flashes and overlapping blur passes without keeping a large permanently mapped bar surface on Host A.
  - Switching Launcher -> Wallpaper Carousel is an **internal content swap** inside `kelm:popup` (zero second window, zero focus-grab gap).
- **Synced orbit morph:** When bar style is `orbit`, `kelm:bar` satellites shift outward in sync (`animMove: 175ms`, `InOutCubic`) with `kelm:popup`'s inner `Rectangle` expansion (`animPop: 165ms` `OutQuart` open / `animClose: 120ms` `InQuad` close, integer-snapped `x`/`y`, zero `OutBack`). When bar style is `single`, `kelm:popup` expands cleanly below the capsule with identical tokens.
- **Focus & Hyprland 0.57.2 grab guard:**
  - Never mix `PopupWindow.grabFocus` with `HyprlandFocusGrab`. Keyboard modals use `HyprlandFocusGrab` + `~50ms` settle before `forceActiveFocus()` + `WlrKeyboardFocus.Exclusive` while open (`WlrKeyboardFocus.None` when closed; verify `Exclusive` vs `OnDemand` under `HYPRLAND_057_VERIFY`).
  - Passive-`cleared` workaround: ignore/re-arm `cleared` within the first `~400ms` after open (protects against Hyprland 0.57.2 clearing grabs passively when pointer is outside) and guard programmatic closes with a `closing` flag.
  - Idempotent close on outside click (`cleared` post-grace), `Hyprland.rawEvent` (`workspacev2`, `focusedmonv2`), and `Super`-tap IPC.

---

## Piece #8 — Unified `kelm` Launcher, Clipboard & Modes

### 1. Fixed Per-Host Geometry & Visual Grammar
- **Bounds (computed once from `screen.width` / `screen.height`, never animated per frame):**
  - **Host A (`1366x768`):** Launcher card `620x384` (leaves `373px`/side for shifted orbit satellites); Wallpaper strip `620x176`.
  - **Host B (`1920x1080`):** Launcher card `740x448` (leaves `590px`/side); Wallpaper strip `740x200`.
- **Fixed inner card height:** Inner card and `ListView` viewport remain fixed per host regardless of result count (no per-keystroke height resizing or `Region` churn).
- **Single-surface obsidian UI (merged reference grammar):**
  - One unified rounded obsidian surface (`16-18px` outer radius, `10-12px` inner squircles; Pass 1 tokens `#141414`-`#2C2C2C`, no `QtMultimedia`/`SoundEffect`).
  - Grouped muted section headers (`Top hit`, `Apps`, `Kelm`, `Search in apps`, `Web`), solid active-accent row pill (`#D4D4D8` default silver + `#0C0C0C` ink), single-line rows (`20px` icon + title left, subtle right-aligned category/shortcut hint). Minimal search prompt without noisy keybind hint clutter.
  - Standalone Accent Carousel (`Super+Shift+T`) remains strictly outside the launcher.

### 2. Ranking, Context Actions & Keybinds
- **App index:** `DesktopEntries.applications.values` filtered by `!a.noDisplay && !a.hidden` (plus user-hidden list).
- **Frecency & scoring (ported from archive `LauncherState` / `LauncherView`):**
  - 7-day exponential decay (`score * 0.5^((now - last) / 7d)`), persisted to `$XDG_STATE_HOME/kelm/launcher-state.json` via `FileView` (written only on launch/edit, never polled).
  - Empty query: pinned apps first, then remaining apps by `frecency DESC -> alphabetical ASC`.
  - Typed query: exact (`100`) > prefix (`90`) > word-boundary (`80`) > name substring (`70`) > metadata substring (`name`/`genericName`/`id`/`keywords`, `50`) > fuzzy subsequence (`max(1, 40 - gaps)`), tie-broken by `frecency DESC -> alphabetical ASC`. Russian layout swap dropped.
- **Right-click app context menu (all 4 actions preserved inside fixed bounds):** Pin/Unpin, Rename (with Reset), Hide/Unhide, Drag-reorder pins/menus.
- **Keyboard grammar:**
  - `Up` / `Down`: move selection.
  - `Enter`: execute primary action.
  - `Esc`: step back one level (context menu -> reorder mode -> submenu/mode -> Apps -> close).
  - `Shift+Esc`: close launcher immediately from anywhere.
  - No `Tab` autocomplete or secondary focus pane.

### 3. Auto-Matching, Offline Calc, `kelm` Keyword Registry & Prefixes
- **Smart auto fallbacks (no mandatory prefix):** Unmatched queries surface contextual `Search Files (Home)`, `Search in apps`, and `Search the web` rows automatically at the bottom (reference repo inspection deferred to build phase under `LAUNCHER_UI_MERGE_GATE`).
- **Strictly offline inline `Calc` & `Lookup`:**
  - Archive recursive-descent parser (`Calc.qml`, zero `eval()`/`Function()`): prefix-free math, constants, functions, offline units, temperature, and date math.
  - Strict full-input parse gate (requires operator, function, date expression, or valid unit pair; bare words/numbers never trigger). Appears as a selectable `Top hit` row (`Enter` copies via `wl-copy` + triggers `ActionReceipt`).
  - Offline local `TZ` world clock kept; background network `Rates.qml` and HTTP translate dropped.
- **Extensible `kelm` keyword registry (collision-safe):**
  - Typing `kelm` (hub) lists all active registered keywords with their current active state and triggers.
  - Typing any exact registered keyword pins the `Kelm` action row as `Top hit` while keeping normal app results underneath (never traps `Barrier`, `Catfish`, or `KWallet`). `Enter` on the row or trailing space (`<kw> `) enters the submenu inline with a right-aligned menu badge.
  - Locked keywords:
    - `kelm` (`tune`, `cfg`): hub listing all active registered keywords/submenus.
    - `bar` (`style`): `BAR_STYLES_EXTENSIBLE` switcher (`orbit`, `single`, future styles) with schematic QML `Rectangle` ghost previews (no `ScreencopyView`/screenshots). Direct hotkey: `Super+Ctrl+Shift+B`.
    - `cat` (`waycat`): Waycat mode (`Hover + Music` idle 0% CPU vs `Always Running`).
    - `cursor` (`cursors`): Lumen Cursors variant/size switcher.
    - `walls` (`wall`, `wallpaper`): seamless internal content swap into the **Wallpaper Island Carousel**. Direct hotkey: `Super+Shift+W`.
    - `clip`: Clipboard history. Direct hotkey: `Super+V`.
- **Last-resort explicit prefixes:** `>` (run command via UWSM), `?` (web search bangs), `:` (emoji/nerd glyph grid), `;` (unambiguous keyword/clip disambiguator, e.g. `;bar`, `;walls`), `@` (window switcher via `hyprctl dispatch focuswindow address:<addr>`), `/` (file search via `fd`, fallback `find`), `!` (safe shell toggles only: Night Light, Power Saver, Game Mode, DND, Blur, Bar Style — **no power actions, no light mode**).

### 4. UWSM App Spawning Contract
- **Forbidden:** `DesktopEntry.execute()` and `entry.execString`.
- **Client:** `uwsm-app --` (daemon client to avoid repeated Python startup on Host A; benchmark idle daemon RAM on Host A under `QUICKSHELL_032_VERIFY`).
- **Desktop Entry ID resolution:** Quickshell 0.3.2 strips `.desktop` from `DesktopEntry.id`, while some IDs legitimately contain `.desktop` (e.g., `org.telegram.desktop` -> `org.telegram.desktop.desktop`). Resolve against XDG application directories on index (`entry.id` if file exists, else `entry.id + ".desktop"`, fallback `uwsm-app -- gtk-launch <id>`).
- **Standard app:** `Quickshell.execDetached(["uwsm-app", "--", resolvedDesktopId])`.
- **Terminal app (`entry.runInTerminal === true`):** `uwsm-app -- xdg-terminal-exec ...entry.command` (fallback `uwsm-app -- kitty -e ...entry.command`; verify `uwsm-app -T` compatibility under `QUICKSHELL_032_VERIFY`).
- **Non-empty `entry.workingDirectory`:** Pass `workingDirectory: entry.workingDirectory` via `execDetached` context / short-lived `Process` (verify with a real `Path=` `.desktop` entry).
- **`>` shell command:** `["uwsm-app", "--", "/bin/sh", "-c", cmd]` (or `kitty --hold sh -c <cmd>` on `Ctrl+Enter`).

### 5. Clipboard History (`cliphist` Arch v0.7.0)
- **Watcher:** Persistent UWSM-managed user service running `wl-paste --watch cliphist store`. Arch's `cliphist 1:0.7.0-2` natively skips storage when `wl-clipboard` sets `CLIPBOARD_STATE=sensitive` (`x-kde-passwordManagerHint`); verify `wl-clipboard` version on target host.
- **Indexing:** Single `cliphist list` (capped to newest 200 lines) on Clipboard open, never per keystroke. Parse raw `<id>\t<preview>` (**do not use `-fields`**, absent in Arch v0.7.0). Validate ID against `/^\d+$/`.
- **Row rendering:** Plain text (sanitized 1-line, `Text.PlainText`), HEX color (`^#([0-9A-Fa-f]{3,8})$` with `14x14` rounded swatch, no decode), or image metadata (`Image - JPEG - 721x1280`).
- **Lazy single-selection image preview:** Decode **only the currently highlighted image row** after a `120ms` settle debounce via `cliphist decode <id>` redirected to private `$XDG_RUNTIME_DIR/kelm/clip-preview` (`0700`), rendered with `Image { asynchronous: true; cache: false; sourceSize: Qt.size(200, 140) }`, deleted immediately on row change or launcher close. Never decode in bulk and never store previews in `/tmp`.
- **Paste, copy & delete:**
  - `Enter`: decode via shell-safe `cliphist decode "$1" | wl-copy` (`--type "$2"` for images) + restore focus to `prevWindowAddr` + paste via global `Ctrl+Shift+V` (exact dispatch path `hyprctl dispatch sendshortcut` vs `wtype` verified under `HYPRLAND_057_VERIFY`) + trigger `ActionReceipt`.
  - `Alt+Enter`: copy only (no paste) + `ActionReceipt`.
  - `Del` / `Ctrl+D`: single delete via stdin `printf '%s\n' "$id" | cliphist delete` (never positional argv).
  - `Shift+Del`: 1-step inline confirm -> `cliphist wipe && wl-copy --clear`.

### 6. Wallpaper Island Carousel (Shared Morph Engine)
- Reuses Pass 2's standalone Accent Carousel horizontal morph + synced orbit-circle shift inside `kelm:popup`.
- **Lazy on-demand disk thumbnails:** Generated 1-at-a-time on first view into `$XDG_CACHE_HOME/kelm/wall-thumbs` (`~360-420px` wide JPEG/WebP, invalidated by normalized path + mtime + size; never generated at shell startup).
- Max `3-5` delegates instantiated; `Image { asynchronous: true; cache: false; sourceSize: Qt.size(...) }`.
- `Enter` applies original full-resolution wallpaper via Pass 2's native wallpaper path (optional one-shot OKLCH accent prompt; zero `ColorQuantizer`/watchers) and triggers `ActionReceipt`.

---

## Piece #9 — Notifications, OSD Pill, Power Menu & Action Receipt

### 1. Notifications (Fixed Top-Right Cards + `orbit` History)
- **`NotificationServer` locks:**
  - `imageSupported: false`, `bodyImagesSupported: false`, `bodyMarkupSupported: false`, `actionsSupported: true`, `inlineReplySupported: false`, `keepOnReload: false` (mitigates Quickshell 0.3.2 `#1398` SIGSEGV on replaced notifications and `#1557` ID reuse until patched).
  - All notification bodies rendered strictly with `textFormat: Text.PlainText`. Ignore `notification.image` and untrusted `appIcon` URLs completely.
  - Upsert live `Notification` objects by `id` (handles `replaces_id` updates without duplicate rows or stale snapshots).
  - Timeout semantics: `expireTimeout === 0` is **persistent** (no auto-expire timer); positive timeouts use `expire()` on expiry; user close uses `dismiss()`. Verify `expireTimeout` units (seconds vs ms) via `notify-send -t 5000` under `QUICKSHELL_032_VERIFY`.
  - Action buttons invoke `action.invoke()`, dismissing the toast afterward only if `!notification.resident`.
- **Toast stack geometry (`kelm:notif`, unblurred):**
  - Single compact fixed-bounds top-right `PanelWindow` (`anchors { top: true; right: true }`, `WlrLayer.Top`, `exclusiveZone: 0`, `focusable: false`, `LazyLoader` `185ms` teardown grace). Width `~320px` (Host A) / `~350px` (Host B).
  - **Fixed toast slots** (max `3` on Host A, `3-4` on Host B) — slot `y` positions never animate, avoiding Quickshell `#697` stale `Region` bugs on ancestor moves. Animate only card opacity/inner slide inside static slots; empty slots are `visible: false` and excluded from `mask: Region`.
  - **Unblurred opaque obsidian:** `#141414` fill + `1px #303030` border (`#E8AC4C` warn / `#F07070` critical accents). Zero blur pass on `kelm:notif`.
  - Default duration `4.5s` (critical persistent/explicit dismiss); hover pauses remaining milliseconds via one-shot `Timer` (resumes remainder on hover exit).
  - Event-driven low-battery alerts (`20%`, `10%`, `5%`) + Pass 2 DND / timed DND chips + "X notifications while you were away" summary toast on DND exit.
- **History access:**
  - `single` bar: existing Pass 2 `NotifPanel` inside the Wide Dashboard.
  - `orbit` bar: indicator bell/dot opens a compact lazy `NotifHistoryPopup` (`~340x400`, text-only, `PopupWindow.grabFocus: true`, namespace `kelm:popup`) reading the same shared `NotificationStore` — never instantiating `single`'s dashboard.

### 2. OSD Pill (`kelm:osd`, Unblurred & GameMode-Suppressed)
- **Position & geometry:** Single locked bottom-center horizontal pill (`248x44`, `16px` radius, `margins.bottom: 48`, `WlrLayer.Overlay`, `exclusiveZone: 0`, `focusable: false`, `mask: Region {}` full click-through).
- **Chrome:** Opaque `#141414` + `1px #303030` border (`#F07070` border/bar/readout on mute or volume overboost `> 100%`). No blur rule.
- **Map-on-demand direct-scanout safety:** Wrapped in `LazyLoader` (`185ms` teardown grace) so **zero overlay surface is mapped at idle** (preserves Hyprland `Solitary` direct scanout).
- **Suppression policy:**
  - `1.5s` startup arming delay.
  - Suppressed while Control Center / Dashboard are open.
  - **Suppressed entirely when `GameMode` is active** (protects fullscreen game direct scanout & frame pacing).
- **Event sources (zero polling):**
  - **Volume:** Native PipeWire `PwNodeAudio.volume` (`0.0-1.2`, `120%` cap, `#F07070` above `100%`), always displaying observed readback; `wpctl set-volume -l 1.2` fallback for non-compliant BT sinks.
  - **Mic mute:** Native PipeWire source mute signal.
  - **Brightness:** One-shot update via shell IPC from brightness hotkeys (`brightnessctl`). Never poll `brightnessctl`.

### 3. Power Menu (`kelm:popup`, Flush Drop-Down Icon Pill)
- **Host & geometry:** Compact horizontal `PowerView` icon-pill (`~250x48` in Phase 1 / `~308x48` in Phase 2) hosted in the shared `kelm:popup` top-center drop-down flush beneath the `orbit` center island / `single` capsule (zero full-screen dim backdrop, synced orbit-circle shift).
- **Trigger & `logind` integration:**
  - Bound to `XF86PowerOff` + shell IPC trigger.
  - Drop-in `/etc/systemd/logind.conf.d/90-kelm.conf`:
    ```ini
    [Login]
    HandlePowerKey=ignore
    ```
  - Apply strictly via `sudo systemctl reload systemd-logind.service` (or `sudo systemctl kill -s HUP systemd-logind.service`) — **never `systemctl restart systemd-logind` inside a live session**.
- **Safe keyboard model & guardrails:**
  - Shares `ModalController` + `HyprlandFocusGrab` with Launcher.
  - **Initial selection is `null`** — stray `Enter` before navigation is a no-op; first `Left`/`Right`/`H`/`L` press selects.
  - **Phase 1 (interim SDDM):** Lock icon omitted (`hyprlock` permanently dropped). Hairline divider separates `Suspend` (1-step `Enter`) from `Logout`, `Reboot`, `Shutdown` (2-step `Enter`).
  - **Phase 2 (Quickshell Lock):** Adds `Lock` left of `Suspend` (both 1-step `Enter`).
  - **2-step confirmation:** First `Enter`/click on Logout/Reboot/Shutdown arms the pill with a `ClippingRectangle` `3s` `#F07070` drain bar; second `Enter`/click executes; `Esc`, arrow movement, or timeout disarms.
- **Detached execution (mandatory so Quickshell never blocks on session teardown):**
  - Logout: `Quickshell.execDetached(["uwsm", "stop"])`
  - Suspend: `Quickshell.execDetached(["systemctl", "suspend"])`
  - Reboot: `Quickshell.execDetached(["systemctl", "reboot"])`
  - Shutdown: `Quickshell.execDetached(["systemctl", "poweroff"])`

### 4. Action Receipt (`ActionReceipt` Singleton)
- Lightweight transient state (`{ message, tone, visible }`) rendered directly inside the existing center pill (`orbit` center pill / `single` center status slot) for **`1.2s`** via a single-shot `Timer` (zero idle timers, zero extra surfaces/windows).
- Triggered by: clipboard copy/paste (`Copied`), wallpaper applied (`Wallpaper updated`), accent changed (`Accent - <name>`), DND toggle (`DND On` / `DND Off`), audio/mic mute toggle (`Muted` / `Unmuted`), and bar-style switch.

---

## `BlurController` Final 6-Namespace Matrix (Pass 2 + Pass 3)

No `kelm:.*` catch-all rule. All blurred rules require `ignore_alpha = 0.05` and `xray = true`.

| Namespace | Layer | Blur Policy | GameMode Behavior | Surfaces |
|---|---|---|---|---|
| `kelm:bar` | `Top` | `effectiveBlur` | Disabled | `orbit` / `single` bar + satellites |
| `kelm:popup` | `Overlay` / `Top` | `effectiveBlur` | Disabled | Control Center, Launcher, Wallpaper Carousel, Power Menu, `NotifHistoryPopup` |
| `kelm:notif` | `Top` | **Disabled** (opaque `#141414` + `1px #303030`) | Unchanged | Fixed-slot top-right toast stack |
| `kelm:osd` | `Overlay` | **Disabled** (opaque `#141414` + `1px #303030`) | Surface suppressed | Bottom-center OSD pill (map-on-demand) |
| `kelm:lock` | `Overlay` | **Always ON** | **Never touched** | Phase 2 Quickshell lock/login |
| `kelm:wallpaper` | `Background` | **Disabled** | Unchanged | Native wallpaper surface |

- **Serialized two-phase handshake:** `effectiveBlur = userBlurEnabled && !gameMode`. Disabling sets eligible surfaces to `1.00` opaque + `1px #303030` first, then disables layer-rule handles via `handle:set_enabled(false)`. Enabling enables handles first, then restores translucent alpha. Rapid toggles serialize so the latest requested state always wins, and mid-animation surfaces defer opacity swaps until settled.

---

## Build Gates & Verification Checklist (Added / Extended in Pass 3)

- **`LAUNCHER_UI_MERGE_GATE` (Deferred to Build Phase):** Clone and inspect the reference launcher repo during the implementation pass to finalize auto-search provider rows (`Search in apps`, `Search Home`, `Search the web`) and row spacing inside our single unified obsidian surface.
- **`HYPRLAND_057_VERIFY` (Extended):**
  - Confirm `WlrKeyboardFocus.Exclusive` vs `OnDemand` + `~400ms` passive-`cleared` grace guard on Hyprland 0.57.2 when opening Launcher/Power Menu with pointer outside the surface.
  - Confirm `hyprctl dispatch sendshortcut` vs `wtype` for Clipboard `Enter` -> global `Ctrl+Shift+V` paste into `prevWindowAddr`.
  - Confirm zero direct-scanout regression during fullscreen games with `LazyLoader`-unloaded `kelm:osd` and `GameMode` suppression.
- **`QUICKSHELL_032_VERIFY` (Extended):**
  - Stress-test `notify-send -r` burst + Chromium/Brave notification replacement for Quickshell 0.3.2 `#1398` SIGSEGV; pin patched build if reproduced.
  - Verify `Notification.expireTimeout` units (`notify-send -t 5000`), `DesktopEntry.id` resolution (including `org.telegram.desktop`), `uwsm-app -T` vs `xdg-terminal-exec`, `Path=` `.desktop` `workingDirectory`, `uwsm-app` daemon idle RAM on Host A, `wl-clipboard` `CLIPBOARD_STATE=sensitive`, and Bluetooth sink `120%` PipeWire readback vs `wpctl -l 1.2`.
- **`BAR_STYLES_EXTENSIBLE` (Hooked):** Wired into `kelm` -> `bar` submenu with schematic QML ghost previews for `orbit`, `single`, and future styles.
- **`CLOCK_STYLE_GATE` (Carried Forward):** Unchanged.