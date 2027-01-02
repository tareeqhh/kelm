# kelm — Pass 4: Unification, Theme Engine, Drivers, Installer & Build Plan

**Status:** LOCKED (`v1.4-pass4-spec`)
**Supersedes / Refines from Passes 1–3:**
- **Wallpaper & Accent Extraction:** Replaces Pass 1's custom OKLCH script and Pass 3's Quickshell Wallpaper Island Carousel (`kelm:wallpaper`, `wall-thumbs`) with `skwd-wall-v2-bin` (Rust/Vulkan GPU picker + transitions) + official Arch Extra `matugen` (one-shot CPU CLI on wallpaper apply). Zero `qt6-multimedia`, zero `qt6-imageformats`.
- **Display Manager:** Final `install.sh` and final clean-install manifests deploy `greetd` + Quickshell login/lock directly (zero SDDM). SDDM exists only as an interim bridge on dev hosts during Phase 1 until Chat 8 completes.
- **Host B `AQ_DRM_DEVICES`:** Defaults to Intel-only (`/dev/dri/intel-igpu`) to prevent Aquamarine from holding an idle NVIDIA DRM file descriptor and blocking `D3cold`. Secondary `:/dev/dri/nvidia-dgpu` is an opt-in toggle only if an external display is physically wired to the dGPU.
- **Deployment Model:** Pure Bash standalone copy-install (`install.sh`); cloned repo can be deleted immediately after installation.

---

## 1. Theme Engine, Static Presets & App Skinning (Block A)

### 1.1 Dual-Mode Accent Pipeline (Zero Background Theme Daemon)
- **Fixed Surfaces (Never Mutated):** Pure Neutral Obsidian (`#0C0C0C`, `#141414`, `#1C1C1C`, `#242424`, `#2C2C2C`), borders (`#303030`, `#404040`, `#707070`), text (`#ECECEC`, `#C4C4C4`, `#A0A0A0`, `#6C6C6C`), semantics (`#4CCCA4`, `#E8AC4C`, `#F07070`, `#6CB4EC`).
- **Mode 1 — Static Presets / Custom Hex (`Super+Shift+T` Accent Carousel):**
  - Hardcoded hex presets (`silver` default `#D4D4D8`/`#2E2E32`/`#0C0C0C`, `ice`, `lime`, `brass`, `teal`, `violet`) + custom `#RRGGBB`.
  - Carousel previews run strictly in QML memory (`180ms` interpolation; zero disk writes on hover/arrow keys; instant revert on `Esc`).
- **Mode 2 — Wallpaper-Driven Accent (`skwd-wall-v2` -> `matugen`):**
  - Selecting a wallpaper in `skwd-wall-v2` invokes `matugen` one-shot (`--source-color-index 0`, pure-CPU Rust binary, no daemon) to extract the accent color and feed it into `kelm-theme` templates while keeping all 5 obsidian surface tokens fixed.
- **Atomic State Transactions (`$XDG_STATE_HOME/kelm/`):**
  - `kelm-theme` writes under `flock` into `$XDG_STATE_HOME/kelm/gen/<sha256-short>/`, validates outputs, `fsync`s, and atomically flips `$XDG_STATE_HOME/kelm/generated -> gen/<hash>`. Keeps current + 1 previous generation (`kelm-theme rollback`).
  - Phase 2 greeter sync: `sudo kelm-theme sync-greeter` copies a world-readable `0644` subset (`theme.json` + current wallpaper copy) into `/var/cache/kelm-greeter/` so `greetd` never requires access to `$HOME`.

### 1.2 Live Reload Contract (Honest Matrix)
| Target | Mechanism on Commit (`Enter`) | Live? | Notes |
|---|---|---|---|
| **Quickshell** | Static `Theme.qml` (`Quickshell.watchFiles = false`) + `FileView { watchChanges: false; blockLoading: true }` + `JsonAdapter` reading `generated/theme.json`, triggered via `qs -c kelm ipc call theme reload` | Yes | Zero QML codegen, zero shell restart, zero symlink-watch failure |
| **Hyprland 0.57+** | Checked-in `lua/theme.lua` (`pcall(dofile, generated/theme.lua)` with silver fallback); runtime border update via single batched IPC (`hyprctl eval 'hl.config(...)'` or `hyprctl --batch keyword` — locked in `HYPRLAND_057_VERIFY`) | Yes | Never runs `hyprctl reload` on accent change (avoids 0.57.2 layout reset & disabled-monitor flicker) |
| **Kitty** | Generated `kitty-theme.conf` included by static `kitty.conf`; `pkill -USR1 -x kitty` | Yes | Explicit ANSI 0–15 (`color0 = #1C1C1C`), `cursor_blink_interval 0`, `Monaspace Neon` Regular 400, `Ctrl+Shift+C`/`V`, zero `*-theme.auto.conf` |
| **fish / starship / fastfetch / zathura / btop** | Dedicated tiny generated accent includes (never corrupting ANSI 0–15) | Next launch/prompt (`btop` optional `SIGUSR2`) | `fish` uses `set -g` in `conf.d/kelm-colors.fish`; `btop` sets `save_config_on_exit = False` and accent on `theme[hi_fg]` (never `selected_bg`); `zathura` themes UI chrome only (neutral obsidian PDF recolor) |
| **GTK 3 & GTK 4** | `adw-gtk3-dark` via `gsettings` (never `GTK_THEME=`); generated `@define-color` overrides in `gtk-3.0/gtk.css` and `gtk-4.0/gtk.css` (no `* {}` wildcards) | Next launch | Skips light/dark `color-scheme` flip to prevent white flash |
| **Qt6 (`qt6ct`)** | `QT_QPA_PLATFORMTHEME=qt6ct` (Fusion style, no Kvantum); atomic real-file write of `~/.config/qt6ct/qt6ct.conf` with expanded absolute path to generated `kelm.conf` | Next launch | Real file (not symlink) avoids `qt6ct` dir-watch and GUI rewrite breakage |
| **Browsers (Best-Effort Bonus)** | Firefox `"System theme — auto"` + `/etc/firefox/policies/policies.json` (`widget.gtk.libadwaita-colors.enabled = false`); Chromium/Brave `"Use GTK"` | Next launch | Zero `pywalfox`, zero `userChrome.css`; chrome tinting only, page content untouched |

### 1.3 Hardware-Safe Userland Rules
- **Wallpaper Engine (`skwd-wall-v2-bin`):**
  - Host A: Uses AMD RADV Vulkan (`vulkan-radeon`); static wallpapers default.
  - Host B: Systemd user unit drop-in (`~/.config/systemd/user/skwd-walld.service.d/igpu-only.conf`) AND picker launch wrapper export:
    - `VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.x86_64.json`
    - `__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json`
    - `LIBVA_DRIVER_NAME=iHD`
    This prevents the Khronos Vulkan loader from exposing or waking the RTX 3050 (mitigates upstream `skwd-wall` issues `#172` & `#184`).
- **btop:** Both hosts set `save_config_on_exit = False`. Host A sets `shown_gpus = "amd"`. Host B sets `shown_gpus = "intel"` and `show_gpu_info = "Off"` (prevents `btop` 1.4.x from initializing NVML and waking the RTX).
- **Firefox:**
  - Host A: `/etc/firefox/policies/policies.json` sets `media.av1.enabled = false` and `media.mediasource.vp9.enabled = false` (keeps non-MSE WebM intact); requires `mesa >= 26.2.1` (Stoney Ridge HEVC decode fix).
  - Host B: `MOZ_DRM_DEVICE=/dev/dri/intel-igpu-render` + `LIBVA_DRIVER_NAME=iHD` scoped to Host B; never install `libva-nvidia-driver`. If D3cold audit shows Firefox waking RTX, wrap Firefox launcher only (never Hyprland globally) with Mesa EGL + Intel Vulkan ICD.
- **mpv:** `hwdec=vaapi`. Host A adds `profile=fast`. Host B sets `gpu-api=opengl` + `vaapi-device=/dev/dri/intel-igpu-render` (prevents mpv 0.40+ Vulkan/dmabuf from waking RTX).
- **Thunar:** On-demand only (no `thunar --daemon`).

### 1.4 Bundled Offline Assets (Cursors & rEFInd)
- **6-Cursor Lineup (`kelm` Cursor Menu):**
  - 5 stripped `.tar.xz` archives bundled in `assets/cursors/` (<10 MB total, containing **only** `index.theme` + `cursors/`, zero Windows/Right-handed/SVG/build junk, single `assets/cursors/LICENSES.md`):
    1. `Lumen` (after `LUMEN_RELEASE_GATE` static idle-pointer optimization)
    2. `Bibata-Modern-Classic` (Black, rounded)
    3. `Bibata-Modern-Ice` (White, rounded)
    4. `Bibata-Original-Classic` (Black, sharp)
    5. `Bibata-Original-Ice` (White, sharp)
  - 6. `Adwaita` (system `/usr/share/icons/Adwaita` via `adwaita-cursors`, not vendored).
  - Deployed by `install.sh` directly to `/usr/share/icons/` (`0755`/`0644`) so Hyprland and `greetd` share all 6 offline with zero AUR cursor packages or pacman conflicts.
  - XCursor-only parity: export `XCURSOR_THEME=Lumen` & `XCURSOR_SIZE=24` in `uwsm/env` + GTK `gsettings` + `/usr/share/icons/default/index.theme` (`Inherits=Lumen`). Leave `HYPRCURSOR_THEME` unset unless a genuine Hyprcursor manifest exists.
- **`rEFInd` Theme (`kelm-minimal`):**
  - Vendored at `assets/refind/kelm-minimal/` (MIT-attributed to `evanpurkhiser/rEFInd-minimal`), inverted to **solid `#000000` background + crisp pure-white sharp icons** and minimal selection boxes.
  - Stripped to only used icons (`os_arch`, `os_win`, `func_reset`, `func_shutdown`, `func_firmware`) (~150–250 KB on ESP).
  - Copied to `<ESP>/EFI/refind/themes/kelm-minimal/` only after ESP free-space check, included via relative `include themes/kelm-minimal/theme.conf`.

---

## 2. Repo Layout, GPU Driver Contract & Standalone Bash Installer (Block B)

### 2.1 Final Repository Layout (`tareeqhh/kelm`)
~~~text
kelm/
├── install.sh                    # Pure Bash standalone copy-installer (--dry-run, --host)
├── bin/                          # Copied to ~/.local/bin/
│   ├── kelm-theme                # Atomic theme/accent applier + rollback + sync-greeter
│   ├── kelm-doctor               # Zero-idle, non-waking hardware/RAM/D3cold audit
│   └── kelm-backup               # One-shot rsync backup to external drive
├── home/                         # Common user files copied individually to $HOME
│   └── .config/
│       ├── hypr/                 # hyprland.lua + lua/{theme,settings,animations,rules,binds,autostart}.lua
│       ├── quickshell/kelm/      # Static QML shell (Theme.qml + modular views)
│       ├── kitty/
│       ├── fish/
│       ├── starship.toml
│       ├── btop/
│       ├── zathura/
│       ├── mpv/
│       ├── fastfetch/
│       └── skwd-wall/
├── hosts/
│   ├── amd/                      # Host A only: host.lua, uwsm/env-hyprland, btop/mpv/firefox/refind overlays
│   └── hybrid/                   # Host B only: host.lua, uwsm/env-hyprland, skwd-walld igpu drop-in, modprobe/udev/btop/mpv/firefox/refind overlays
├── system/etc/                   # Root-owned atomic copies (never symlinked)
│   ├── systemd/
│   │   ├── zram-generator.conf
│   │   ├── journald.conf.d/90-kelm.conf
│   │   └── logind.conf.d/90-kelm.conf
│   ├── sysctl.d/99-kelm.conf
│   ├── pam.d/greetd              # pam_gnome_keyring.so auto-unlock (tested with TTY escape)
│   └── greetd/
│       ├── config.toml
│       └── hypr-greeter.lua      # Lua-only greeter compositor config (Hyprland 0.57+)
├── theme/                        # Copied to ~/.local/share/kelm/theme/
│   ├── theme.tokens.json
│   └── templates/
├── assets/
│   ├── fonts/                    # Waycat.ttf, lucide-font
│   ├── cursors/                  # 5 stripped .tar.xz archives + LICENSES.md
│   └── refind/kelm-minimal/      # Inverted black/white rEFInd theme + LICENSE
├── manifests/                    # Package & unit lists
└── specs/                        # Locked Pass 1–4 design specs + INDEX.md
~~~

### 2.2 Standalone Bash Installer Contract (`install.sh`, Built in Chat 9)
- **Zero Interactive Menus:** One command (`./install.sh`) auto-detects Host A vs Host B and deploys the exact personal stack. Written in pure Bash (`set -euo pipefail`) using `jq` for the ledger, with zero Python bootstrap dependency.
- **Standalone Copy Model:** Every user file, script, font, and theme template is copied cleanly into `$HOME` and `/etc`—zero symlinks pointing back into the cloned repository. Deleting the cloned `kelm/` directory immediately after installation leaves the desktop 100% functional.
- **Ledger & Conflict Backups:** Records deployed host profile and SHA256 hashes in `$XDG_STATE_HOME/kelm/installer/ledger.json`. Re-runs skip unchanged files, back up user-modified files to `$XDG_STATE_HOME/kelm/installer/backups/<timestamp>/` before overwriting, and never delete unmanaged files.
- **Strictly Read-Only `--dry-run`:** Zero writes, zero `sudo`, zero downloads, zero `pacman`, zero service reloads.
- **Narrow `sudo` Discipline:** Runs as normal user; invokes `sudo` only after planning completes for `pacman -Syu --needed` (never `pacman -Sy pkg`), atomic `/etc` copies (`install -Dm644`), cursor/rEFInd copies, udev reload, and `sudo systemctl reload systemd-logind.service` (systemd 256–258+ `Type=notify-reload`, verified live via `busctl get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager HandlePowerKey` -> `s "ignore"`).
- **ESP Safety Guard:** Locates the EFI System Partition by GPT type GUID (`c12a7328-f81f-11d2-ba4b-00a0c93ec93b`) + `findmnt`, verifies >= `max(100 MiB, 20% capacity)` free before touching rEFInd files, and checks early microcode CPIO via read-only `lsinitcpio --early` (`AuthenticAMD.bin` / `GenuineIntel.bin`) + `microcode` hook in `/etc/mkinitcpio.conf`.

### 2.3 Verified 2026 Arch Linux GPU Driver & Power Contract
| Layer | Host A — Lenovo 81H5 (AMD A6-9225 / Radeon R4) | Host B — Acer ALG (i5-13420H + RTX 3050 Laptop) |
|---|---|---|
| **Passive Host Detection** | `/proc/cpuinfo` `AuthenticAMD` + sysfs `0x03*` PCI vendor `0x1002` only | `GenuineIntel` + sysfs `0x03*` vendors `0x8086` + `0x10de` (never runs `lspci` or reads PCI `config`) |
| **Kernel Drivers** | Built-in `amdgpu` (no `si_support`/`cik_support`, no `radeon` blacklist) | Built-in `i915` primary (no `xe`, no `enable_guc=3`) + official Arch Extra `nvidia-open` (`>= 620.85.02`, avoids kernel 7.3+ RTD3 regression) |
| **GPU Packages** | `mesa` (includes VA-API `radeonsi`), `vulkan-radeon`, `libva`, `libva-utils` | `mesa`, `vulkan-intel`, `intel-media-driver` (`iHD`), `libva`, `libva-utils`, `nvidia-open` (`>= 620.85.02`), `nvidia-utils`, `nvidia-prime` |
| **Firmware & Microcode** | `linux-firmware` metapackage + `amd-ucode` | `linux-firmware` metapackage + `intel-ucode` (+ `sof-firmware` & `alsa-ucm-conf` if `sof-audio-pci-*` bound) |
| **`mkinitcpio`** | Default `kms` + `microcode` hooks | Default `kms` + `microcode` hooks; **NEVER** add `nvidia*` to `MODULES=()` |
| **`AQ_DRM_DEVICES`** | Auto (single AMD iGPU) | `/dev/dri/intel-igpu` (Intel-only default; `:/dev/dri/nvidia-dgpu` opt-in only for dGPU-wired external monitors) |
| **DRM udev Aliases** | Optional `/dev/dri/amd-igpu[-render]` | Installer-generated `/etc/udev/rules.d/99-kelm-drm.rules` matching discovered PCI BDF + `DRIVERS=="i915\|xe"` / `"nvidia"` + `ENV{DEVTYPE}=="drm_minor"` + separate `KERNEL=="card[0-9]*"` vs `renderD[0-9]*"` |
| **NVIDIA RTD3 / Suspend** | N/A | `/etc/udev/rules.d/80-nvidia-pm.rules` (`power/control="auto"` on `0x030000`/`0x030200` bind/add only; do not remove Audio/USB-C PCI functions); kernel suspend notifiers (default on 620.x); `nvidia_drm.modeset=1`; disable Windows 11 Fast Startup (`Hiberboot`); `NVreg_EnableS0ixPowerManagement=1` only if `[s2idle]` test needs it |
| **Ampere GSP Fallback** | N/A | Documented fallback **only** if Acer reproduces GSP freeze (`Xid 120` / heartbeat timeout): AUR `nvidia-580xx-dkms` + `nvidia-580xx-utils` + `NVreg_EnableGpuFirmware=0` + `nvidia_drm.fbdev=0` |
| **Forbidden** | `libva-mesa-driver` (obsolete/merged), `amdvlk`, `xf86-video-amdgpu` | `libva-nvidia-driver`, `libva-intel-driver`, `xf86-video-intel`, `nvidia-persistenced.service`, `tlp` |
| **Multilib (`lib32-*`)** | Skipped | Opt-in `manifests/pkg-host-hybrid-gaming.txt` only |

### 2.4 `kelm-doctor` (Zero-Idle Audit) & `kelm-backup`
- **`kelm-doctor` (on-demand CLI, 0% idle):** Runs Host B `D3cold` telemetry **first** using strictly non-waking sysfs reads (`power/control`, `power/runtime_status`, `power/runtime_active_time`, `power/runtime_suspended_time`, `power_state`) across all GPU PCI functions + `lsof` across `/dev/nvidia*` and NVIDIA `/dev/dri/*`. Never invokes `nvidia-smi`, NVML, `lspci`, `vulkaninfo`, unpinned `vainfo`, or PCI `config` space. Opt-in `--video` flag runs pinned `vainfo --display drm --device /dev/dri/<igpu>-render`. Reports `kelm-shell.service` `Private_Dirty` (`smaps_rollup`), 30s idle `CPUUsageNSec`, unit health, and SHA256 ledger drift.
- **`kelm-backup <mount-path>`:** One-shot `rsync` to external drive backing up `$XDG_STATE_HOME/kelm/`, user data, and `pacman -Qqe` snapshot while excluding caches.

---

## 3. Granular One-Component-Per-Fresh-Chat Build & Polish Plan (Block C)

Each row is built, edge-case tested, and polished in its **own fresh chat** before advancing to the next row.

| Chat | Isolated Deliverable | Open Gate(s) Closed | Mandatory Pass/Fail Verification |
|---|---|---|---|
| **Pre-0** | Optimize `tareeqhh/Lumen-Cursors` + pack 5 stripped cursor `.tar.xz` archives + invert `kelm-minimal` rEFInd assets | `LUMEN_RELEASE_GATE`, `REFIND_THEME_SLOT` | Static idle pointer (0 idle redraws on A6), <10 MB total cursors, ~200 KB rEFInd theme |
| **Chat 1** | Base OS configs, `uwsm/env`, DRM & RTD3 udev rules, `hyprland.lua` + `lua/*.lua`, `hypridle`, `logind` drop-in | `HYPRLAND_057_VERIFY`, `HOSTB_D3COLD_SUSPEND_GATE` | `luac -p` clean, `systemd-analyze`, pinned `vainfo` H.264/HEVC pass, Host B `nvidia-open >= 620.85.02` + `power_state == D3cold` + `lsof` = 0 + suspend/resume pass, `busctl HandlePowerKey == "ignore"` |
| **Chat 2** | `kelm-theme` + `matugen` templates, static `Theme.qml` + `theme.json` + IPC reload, `kitty`/`fish`/`starship`/`btop`/`zathura`/`fastfetch`/GTK/Qt/Firefox/mpv skins | `QUICKSHELL_032_VERIFY` | Live Quickshell + Hyprland border + Kitty reload (0 flicker), `btop`/Firefox/mpv keep RTX in `D3cold` |
| **Chat 3** | Quickshell Top Bar (`kelm:bar`), workspaces, center pill + `ActionReceipt` (`1.2s`), status cluster, tray | `BAR_STYLES_EXTENSIBLE`, `CLOCK_STYLE_GATE` | `0.0%` idle CPU (30s `CPUUsageNSec`), `Private_Dirty` in budget, 1366x768 & 1920x1080 zero clipping |
| **Chat 4** | Control Center & Quick Toggles (`ModalController`, shared `kelm:popup`, Wi-Fi/BT/Audio/Brightness/Night Light `hyprsunset`/DND/GameMode/PPD graceful hide on A6) | — | `LazyLoader` `185ms` teardown verified, Escape/click-outside focus races clean, zero idle timers |
| **Chat 5** | `kelm` Launcher (`620x384`/`740x448`), `kelm` keyword modes (including Cursor switcher), `cliphist` history + private preview (`0700`) | `LAUNCHER_UI_MERGE_GATE` | Spawns via `uwsm-app --` (isolated cgroup), zero keyboard focus traps, private preview wiped on close |
| **Chat 6** | `skwd-wall-v2-bin` (`Slices` picker + `matugen` hook + Host B `skwd-walld.service` & picker iGPU lock) & Accent Carousel (`Super+Shift+T`, `180ms` in-memory preview) | `WALLPAPER_THEME_GATE` | Zero disk writes on carousel preview; Host B RTX stays in `D3cold` before, during, and after 10 wallpaper switches + transitions |
| **Chat 7** | Notifications (`kelm:notif` unblurred), OSD (`kelm:osd` suppressed in GameMode), `PowerView` (hardware power button triggers menu) | — | Burst `notify-send` test, GameMode suppression, power key opens menu without shutdown |
| **Chat 8** | Unified Quickshell Lock (`kelm:lock` always blurred) & `greetd` Login (`/etc/greetd/hypr-greeter.lua`, `/etc/pam.d/greetd` keyring auto-unlock, `/var/cache/kelm-greeter/` sync, `inhibit_sleep = 3`, `allow_session_lock_restore`); retire interim SDDM | — | Suspend waits for lock, crash-recovery tested, keyring unlocks cleanly, TTY fallback tested, clean login/logout cycle |
| **Chat 9** | Final Pure-Bash `install.sh` (`--dry-run`), `kelm-doctor`, `kelm-backup`, `kelm-minimal` rEFInd copy | — | Clean VM/test-partition full install, `rm -rf kelm` standalone survival test, `kelm-doctor` 100% PASS on both Host A and Host B |
