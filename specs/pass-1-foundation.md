# Pass 1 - Core Foundation (`#10`, `#4`, `#5`)

- **Status:** `LOCKED`
- **Tag:** `v1.1-pass1-spec`
- **Pieces Covered:** `#10` Obsidian Palette & Typography | `#4` Entry Face | `#5` Hyprland `0.57+` `hyprland.lua` Core

---

## Piece #10 - Obsidian Palette, Typography & Token Contract

### 1. Fixed Pure Neutral Obsidian Base (`theme.tokens.json`)

All canonical color tokens are stored strictly as **opaque 6-digit `#RRGGBB`** (never `#RRGGBBAA` or `#AARRGGBB`, because Qt/QML reads ARGB while CSS/Hyprland read RGBA). Surface tiers step by `+8` RGB per level (exact multiples of 4) so nothing crushes on 6-bit `1366x768` LCD panels.

| Role | Token | Hex | Usage |
|---|---|---|---|
| Void | `surface.void` | `#0C0C0C` | Continuous black: rEFInd -> SDDM -> Hyprland `background_color` -> Quickshell |
| Base | `surface.base` | `#141414` | App windows, Kitty background, top lock/login island |
| Card | `surface.card` | `#1C1C1C` | Bars, panels, Kitty ANSI `color0` (prevents vanished black text) |
| Popup | `surface.popup` | `#242424` | Menus, modals, launcher |
| Hover | `surface.hover` | `#2C2C2C` | Hover and selected rows |
| Border subtle | `border.subtle` | `#303030` | Dividers on `void` / `base` / `card` only |
| Border default | `border.default` | `#404040` | Panel/popup outlines, `1px` inactive window border |
| Border strong | `border.strong` | `#707070` | High-contrast outlines, input focus fallback |
| Text primary | `text.primary` | `#ECECEC` | Primary readable text (avoids `#FFFFFF` halation) |
| Text secondary | `text.secondary` | `#C4C4C4` | Subtitles, secondary labels |
| Text muted | `text.muted` | `#A0A0A0` | Metadata (`>= 5.3:1` contrast even on `surface.hover`) |
| Text disabled | `text.disabled` | `#6C6C6C` | Disabled controls only (never essential info) |
| Semantic OK | `semantic.ok` | `#4CCCA4` | Success / healthy state (teal-green, distinct from lime) |
| Semantic Warn | `semantic.warn` | `#E8AC4C` | Battery / thermal warnings |
| Semantic Danger | `semantic.danger` | `#F07070` | Errors, failed auth, destructive actions |
| Semantic Info | `semantic.info` | `#6CB4EC` | Neutral informational state |

### 2. Accents (Static Presets + Custom Hex + One-Shot Wallpaper Mode)

Zero background theming daemon (`0%` idle CPU/RAM). All theming updates run one-shot on explicit preset change, custom hex edit, or wallpaper change.

- **Default static accent (also SDDM default):** `silver` (`#D4D4D8` primary, `#2E2E32` muted fill, `#0C0C0C` on-accent)
- **Editable preset map inside `theme.tokens.json`** (single-line add/remove/replace):
  - `silver`: `#D4D4D8` *(default)*
  - `ice`: `#80A8F8`
  - `lime`: `#B4D45C`
  - `brass`: `#C9A86A`
  - `teal`: `#6FA8B8`
  - `violet`: `#A78BFA`
- **Custom hex mode:** Directly accepts any `#RRGGBB`, auto-deriving opaque `accent.muted` (pre-composited tint over `surface.card`) and contrast-checked `accent.on`.
- **Wallpaper-driven mode:** Runs once on wallpaper change; extracts a dominant hue clamped in OKLCH (`L ~ 0.72-0.78`, `C <= 0.12`) so accents never turn neon or crush. **Never modifies the 5 obsidian surfaces, borders, or text ladder.**
- **Root boundary:** User-space apps update live without `sudo`; SDDM stays on `silver` unless explicitly synced via root helper.

### 3. Typography & Generator Targets

| Role | Font / Package | Weight & Rules |
|---|---|---|
| UI Sans | `Inter` | `400` Regular / `500` Medium (`13px` at 768p, `14px` at 1080p) |
| Telemetry & Numbers | `Inter` + `tnum` | Tabular numerals (`font.features: ({ "tnum": 1 })`) in fixed-width right-aligned boxes |
| Monospace | `Monaspace Neon` static (`otf-monaspace`) | Starts at `Regular (400)` (bump to `500` if 768p strokes feel light); avoids Argon Pango/Kitty issues |
| Icons | `ttf-nerd-fonts-symbols-mono` | Explicitly declared symbol fallback (no 400MB-1GB patched font packs) |

- **Units & Scale:** Canonical `px` in `theme.tokens.json` (`pt = px * 0.75` at 96 DPI); both hosts locked to `scale = 1`.
- **Static generator outputs:** `Theme.qml`, `theme.lua`, `kitty.conf` (explicit ANSI `0..15`), `qt6ct` 22-color positional palette, and separate `gtk-3.0/gtk.css` + `gtk-4.0/gtk.css`.

---

## Piece #4 - Entry Face (Interim SDDM -> Target Quickshell Lock & Login Manager)

### 1. Phased Rollout Rule

- **Phase 1 (Until Quickshell lock & login manager are built and polished):**
  - **Login Manager:** Stock untouched SDDM.
  - **Lock Screen:** **None** (`hyprlock` removed; no placeholder lock screen).
- **Phase 2 (Final `kelm` Entry Face - Unified Quickshell Lock, Logout & Login):**
  - One shared Quickshell visual and motion language across Lock (`WlSessionLock` + PAM), Logout, and Login (`greetd` replacing SDDM).

### 2. Locked Motion & Visual Spec (Phase 2)

1. **Feathered Blur Wave (ALWAYS ON - Immune to Session Blur Toggle):**
   - **Lock / Logout:** Softly feathered atmospheric blur sweeps inward equally from all four edges toward screen center (wide seamless gradient fade - **no** harsh circle ring).
   - **Unlock:** Faster exact reverse clearing outward equally from center to edges straight into the live desktop with **zero** extra Hyprland window animations.
2. **Center Clock (`CLOCK_STYLE_GATE: TBD_HUNT_BEFORE_BUILD`):**
   - Starts fading in mid-wave so it completes right before the blur fully meets the center.
   - Time ticks use a synchronized attached upward rolling odometer animation (old digit slides up while the new digit slides up attached directly beneath it, changed digits only).
   - **Build Gate:** Before coding `OdometerClock.qml`, hunt standout clock styles and typography from `r/unixporn` and GitHub (do not ship a plain default clock).
3. **Top-Center Island (1:1 visual match with compact dark obsidian padlock pill):**
   - **Spawn:** Drops smoothly from the top-center screen edge as a small solid black circle, then expands into the compact `#141414` rounded pill with centered white padlock once it reaches its resting coordinates.
   - **Password Typing:** The white padlock **never disappears** - it stays permanently pinned at the left end of the pill while the island expands smoothly rightward as characters are entered.
   - **Unlock:** Reverse collapse back to top edge.
4. **Login Mode Controls (Strictly Login/Greeter Only):**
   - **Top Island:** Pressing `Tab` or clicking expands the island strictly for **Session** selection; typing snaps straight back to password dots. Nothing else lives in the island.
   - **Bottom-Right Corner:** `[UserCircle]   [Reboot] [Shutdown]`
     - **Hover User circle:** Small popup above the icon shows the currently selected username.
     - **Click User circle:** Cycles registered human users from `/etc/passwd` (no manual username typing) and re-initializes auth session.
     - **Power icons:** Only **Reboot** and **Shutdown**, separated by a wider visual gap from the User circle.

---

## Piece #5 - Hyprland `0.57+` `hyprland.lua` Core

### 1. Clean Modular Directory Layout (No Micro-Splitting)

```text
~/.config/hypr/
|-- hyprland.lua        # Entry point: explicit require() of core modules + single host.lua
`-- lua/
    |-- theme.lua       # Generated from theme.tokens.json (1px borders, #0C0C0C void bg)
    |-- settings.lua    # Universal monitor rule, geometry, blur, misc, dwindle, input
    |-- animations.lua  # Fast damped bezier curves + animation tree
    |-- rules.lua       # hl.window_rule definitions
    |-- binds.lua       # Keybinds, grim/slurp screenshots, global Ctrl+Shift+C/V
    |-- autostart.lua   # uwsm-managed startup apps
    `-- host.lua        # Single installed file for THIS machine hardware deltas only
```

### 2. Universal Monitor, Geometry, Blur & Motion Contract

- **Universal Monitor Rule (`settings.lua`):** `hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })` - native resolution at `scale = 1` on any display, cleanly editable when needed.
- **Geometry:** `rounding = 0` (strictly sharp flat window corners), `border_size = 1` (`accent.primary` active, `border.default` inactive), `shadow.enabled = false`, `disable_hyprland_logo = true`, `disable_splash_rendering = true`, `force_default_wallpaper = 0`, `background_color = #0C0C0C`, `vfr = true`, `dwindle` (`preserve_split = true`, `pseudotile = true`).
- **Blur & Toggle Contract (Identical Across Every Host):**
  - Live compositor blur + smooth animations are enabled identically on **every host**.
  - **One single live toggle** switches session blur (`decoration:blur:enabled`) ON/OFF **strictly for in-session apps, bars, and menus**.
  - **Lock screen & Login manager blur is isolated and ALWAYS ON** regardless of the session blur toggle.
- **Fast Smooth Damped Motion (`animations.lua` - Snappy, Zero Lag, Zero Overshoot):**
  - Curves (`y <= 1.0`): `out` `{0.22, 1}, {0.36, 1}` | `exit` `{0.40, 0}, {1, 1}`
  - Durations: `windowsIn` `150ms` (`popin 96%`), `windowsOut` `100ms` (`fade`), `windowsMove` `150ms`, `workspaces` `180ms` (`slidefade 10%`), `layersIn` `140ms`, `layersOut` `100ms`, `fade` `120ms`.
  - `border` and `borderangle` animations **disabled** (eliminates idle GPU redraw loop).
  - Same `100-180ms` damped timing budget applies across all Quickshell UI transitions.

### 3. Window Rules (`rules.lua` - `hl.window_rule`)

- Polkit authentication agent -> `float = true`, `center = true`
- XDG desktop portal file pickers -> `float = true`, `center = true`
- Thunar `File Operation Progress` -> `float = true`, `center = true`
- Global (`class = ".*"`) -> `suppress_event = "maximize"`
- *(No Satty rules - Satty removed.)*

### 4. Keybinds (`binds.lua`)

| Action | Keybind | Mechanism |
|---|---|---|
| Terminal (`kitty`) | `Super + Q` | `uwsm app -- kitty` |
| File Manager (`thunar`, no `yazi`) | `Super + E` | `uwsm app -- thunar` |
| Browser (`firefox`) | `Super + B` | `uwsm app -- firefox` |
| Clipboard History | `Super + V` | `uwsm app --` clipboard UI |
| Close Window (graceful) | `Super + C` | `killactive` |
| Force Kill Window | `Super + Shift + Q` | `forcekillactive` |
| True Fullscreen (covers bars/islands) | `Super + F` | `fullscreen, 0` |
| Move Focus | `Super + Arrows` and `Super + H/J/K/L` | `movefocus` |
| Resize Focused Window | `Super + Shift + Arrows` *(no `HJKL` resize)* | `resizeactive` |
| Mouse Drag / Resize | `Super + LMB` / `Super + RMB` | `movewindow` / `resizewindow` |
| Switch Workspace *(no scratchpad)* | `Super + 1-9` | `workspace` |
| Move Window to Workspace | `Super + Shift + 1-9` | `movetoworkspace` |
| Fullscreen Screenshot (no annotate) | `Print` | Plain `exec_cmd`: `grim` -> save + `wl-copy` |
| Region Screenshot (no annotate) | `Super + Shift + S` | Plain `exec_cmd`: `slurp` + `grim` -> save + `wl-copy` |
| Global Copy / Paste | `Ctrl + Shift + C` / `Ctrl + Shift + V` | Native in `kitty`; `sendshortcut` -> `Ctrl+C/V` in GUI apps |
| Session Blur Toggle | Dedicated toggle (bar + bind) | Toggles `decoration:blur:enabled` (session only) |
| Logout | Session logout action | `uwsm stop` *(never `hyprctl dispatch exit`)* |

### 5. Live-Build Verification Checklist (`HYPRLAND_057_VERIFY`)

Verify directly on first live Hyprland `0.57+` boot (do not guess):
1. `vfr` path (`debug.vfr` vs `misc.vfr`) via `hyprctl getoption`.
2. `misc.background_color` exact Lua literal (`0xff0c0c0c` vs `0x0C0C0C` vs `"rgb(0C0C0C)"`).
3. Touchpad key spelling (`input.touchpad.tap_to_click`).
4. Docked lid switch (`switch:on:Lid Switch` disabling `eDP-1` only when `#hl.get_monitors() > 1`) + `systemd-logind` inhibit coordination.
5. Host B (Acer ALG) HDMI port GPU wiring vs `AQ_DRM_DEVICES` and RTX 3050 `D3cold` `power_state`.

---

## Manifest Deltas Applied From `v1.0-spec`

- **Removed:** `hyprlock`, `satty`, `yazi`, `ttf-iosevka`, `ttc-iosevka`
- **Required (Pass 1):** `otf-monaspace` (`Monaspace Neon` static), `ttf-nerd-fonts-symbols-mono`, `grim`, `slurp`, `wl-clipboard`
