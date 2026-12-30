# kelm — Locked Universal Build Plan (`v1.0-spec`)

This document is the frozen, dependency-ordered build timeline for **kelm**. Every stage depends only on the stages above it. Do not skip verification checkpoints between stages.

---

## Stage 0: Firmware, Dual-Boot Hygiene, Bootloader & Kernel

- **Windows dual-boot prep:** Disable Fast Startup and Hibernation, set hardware clock to UTC (`RealTimeIsUniversal=1`), record BitLocker recovery key, and disable Secure Boot (intentional simplicity trade-off; re-enable only with `sbctl` signing).
- **ESP sizing:** Ensure adequate `/boot` capacity before installing kernels and initramfs images (do not crowd Arch + NVIDIA images into a stock 100 MB Windows ESP).
- **Bootloader & Kernel:** `rEFInd`, `linux` (+ optional `linux-lts` rollback), host microcode (`amd-ucode` or `intel-ucode` embedded automatically via `mkinitcpio`'s `microcode` hook).
- **Firmware:** Start with `linux-firmware` or trim to hardware-matched `linux-firmware-*` packages after confirming `lspci`/`lsusb` Wi-Fi/BT/GPU chipsets.
- **Initramfs & Kernel Cmdline:** Default `zstd` compression in `mkinitcpio.conf` (test `lz4` only if ESP headroom and `systemd-analyze` justify it). Kernel parameters:
  - `zswap.enabled=0` (prevents kernel `zswap` from competing with `zram0`)
  - `systemd.tpm2_wait=0` (eliminates 90-second `/dev/tpmrm0` boot hang)
  - `quiet`
- **Filesystems & Base Admin:** `e2fsprogs`, `dosfstools`, `exfatprogs`, kernel native `ntfs3`, `sudo` (`wheel` drop-in), `nano`, `git`, `openssh`, `man-db`, `wireless-regdb` (`/etc/conf.d/wireless-regdom` set to region), `systemd-timesyncd.service`.
- **Pacman:** Enable `ParallelDownloads` and `Color`; enable `[multilib]` only on hybrid/gaming hosts.

**Checkpoint 0:** `timedatectl status` shows NTP active + RTC in UTC; `cat /proc/cmdline` includes `zswap.enabled=0`.

---

## Stage 1: Invisible System Services, Swap & Hygiene ("Set & Forget")

- **ZRAM:** Configure `/etc/systemd/zram-generator.conf` with `[zram0]`, `compression-algorithm = lz4`, and per-host `zram-size`. Without this config file, no swap device is created.
- **Sysctl (`/etc/sysctl.d/99-kelm.conf`):** `kernel.printk = 3 3 3 3`, `vm.swappiness=180`, `vm.page-cluster=0`.
- **Disk & Cache Timers:** Explicitly enable `fstrim.timer` and `paccache.timer`.
- **Journal Cap (`/etc/systemd/journald.conf.d/size.conf`):** `SystemMaxUse=100M`.
- **Network & Firewall:** Enable `NetworkManager.service`, mask `NetworkManager-wait-online.service`, enable `ufw.service`, and run `sudo ufw enable` once to activate deny-incoming rules.
- **Hardware Daemons:** Enable `bluetooth.service` (`bluez`) and `power-profiles-daemon.service` (keep on low-end AMD only if `powerprofilesctl list` exposes usable profiles; never install `tlp` alongside it). `upower`, `rtkit`, and `dbus-broker` are D-Bus/default managed.
- **Logind (`/etc/systemd/logind.conf.d/kelm.conf`):** Configure lid-close suspend policy. Do **not** set `HandlePowerKey=ignore` until Stage 5 binds `XF86PowerOff` to the power menu.
- **OOM Policy:** Omit `systemd-oomd` from baseline (avoids PSI polling without slice rules). Add only with explicit `ManagedOOMMemoryPressure=` drop-ins if an 8 GB host ever freezes under load.

**Checkpoint 1:** `zramctl` and `swapon --show` show active `lz4` zram0; `sudo ufw status` is active; `systemctl list-timers` lists `fstrim` and `paccache`.

---

## Stage 2: Per-Host Hardware Drivers & GPU Power Topology

Keep host manifests strictly isolated so one host never receives another host's GPU configuration.

- **Host Profile A (`host-amd.txt`):** `amd-ucode`, `mesa` (includes VA-API), `libva-utils` (+ optional `vulkan-radeon`). Note: older AMD APUs decode H.264/HEVC only (no VP9/AV1) — force H.264 in browsers.
- **Host Profile B (`host-hybrid.txt`):** `intel-ucode`, `mesa`, `intel-media-driver`, `nvidia-open`, `nvidia-utils`, `libva-utils`, `sof-firmware`, `alsa-ucm-conf` (+ optional `vulkan-intel`, `nvidia-open-lts`).
  - Create udev symlinks `/dev/dri/intel-igpu` and `/dev/dri/nvidia-dgpu` (raw `by-path` strings contain colons that break `AQ_DRM_DEVICES`).
  - Verify NVIDIA driver 595+ reports `UseKernelSuspendNotifiers: 1` before skipping legacy `nvidia-suspend`/`-resume` units. Never enable `nvidia-persistenced`.
  - Rebuild initramfs after any early KMS or `/etc/modprobe.d/nvidia.conf` changes.
  - Note: an external monitor physically wired to the dGPU keeps it awake while attached.

**Checkpoint 2:** `vainfo` reports expected decode profiles; on hybrid hosts (no dGPU-wired display), `/sys/bus/pci/devices/.../power/runtime_status` reads `suspended` and `power_state` reads `D3cold`.

---

## Stage 3: SDDM, UWSM, Hyprland, Audio, Portals & Idle/Lock

- **Login & Session:** Enable `sddm.service` (ensure no conflicting `display-manager.service` symlink exists; `sddm` pulls `xorg-server` automatically for its greeter). Select **`Hyprland (uwsm-managed)`** (`hyprland-uwsm.desktop`) at login. Do not add TTY autostart hooks. Exit sessions strictly via `uwsm stop`.
- **UWSM Environment Split:**
  - `~/.config/uwsm/env` (shared): `XCURSOR_*`, `QT_QPA_PLATFORM=wayland;xcb`, `QT_QPA_PLATFORMTHEME=qt6ct`, `SSH_AUTH_SOCK`.
  - `~/.config/uwsm/env-hyprland` (per-host): `HYPRCURSOR_*`, plus **Host B only**: `AQ_DRM_DEVICES=/dev/dri/intel-igpu:/dev/dri/nvidia-dgpu`.
- **Compositor:** `hyprland` (0.57+ pure `hyprland.lua`). `hypridle` and `hyprlock` remain on their native `.conf` formats.
- **Audio:** `pipewire`, `pipewire-audio`, `pipewire-alsa`, `pipewire-pulse`, `wireplumber` (user units).
- **Portals (`~/.config/xdg-desktop-portal/hyprland-portals.conf`):** Must define `[preferred]`, `default=hyprland;gtk`, AND `org.freedesktop.impl.portal.FileChooser=gtk` so screen sharing and GTK file dialogs both work.
- **Auth & Secrets:** `hyprpolkitagent.service` (standalone so shell restarts never break auth prompts) and `ssh-agent.service` (single SSH agent). If optional `gnome-keyring` is added later, configure PAM in `/etc/pam.d/sddm`.
- **Idle & Lock (`hypridle.conf`):** Bind `hypridle.service` with `PartOf=`, `After=`, and `WantedBy=graphical-session.target`. Must include:
  - `lock_cmd = pidof hyprlock || hyprlock`
  - `before_sleep_cmd = loginctl lock-session`
  - Hyprland 0.57 Lua DPMS syntax (`hl.dsp.dpms` disable/enable)
- **Clipboard & Utilities:** `wl-clipboard` + custom `cliphist.service` (`PartOf=`, `After=`, `WantedBy=graphical-session.target`). Treat clipboard history carefully around passwords. On-demand tools: `grim`, `slurp`, `satty`, `hyprpicker`, `brightnessctl`, `jq`.

**Checkpoint 3:** `systemctl --user status graphical-session.target` is active; `loginctl lock-session` triggers `hyprlock`; screen sharing and GTK file picker both work.

---

## Stage 4: Design Tokens, Typography, Cursors & Toolkit Parity

- **Tokens:** Fixed dark obsidian `theme.tokens.json` (single source of truth; no wallpaper-driven color generator).
- **Fonts:** `inter-font`, one monospace font (`ttf-iosevka`, swappable for `otf-monaspace`), `noto-fonts`, `noto-fonts-emoji` (+ optional `noto-fonts-cjk`), plus bundled `lucide-font` and `hicolor-icon-theme`.
- **Cursors:** **Lumen Cursors** configured via `XCURSOR_*` (`uwsm/env`) and `HYPRCURSOR_*` (`uwsm/env-hyprland`).
- **Toolkit Dark Parity:** `adw-gtk-theme` + `dconf` (`prefer-dark`) for GTK3/GTK4; `qt6ct` for Qt6.

**Checkpoint 4:** GTK file picker, Thunar, and Qt6 apps all render dark with Lumen Cursors and zero tofu glyphs.

---

## Stage 5: Unified Desktop Shell — Quickshell (`kelm`)

- **Service (`kelm-shell.service`):** `PartOf=`, `After=`, `WantedBy=graphical-session.target`, `Restart=on-failure`.
- **Modules:** Native wallpaper layer (pre-scale wallpapers to display resolution), Top Bar/Island, **Zap** launcher, Notifications, OSD, Control Center, and Power Menu.
- **Native Event Bridges:** `Hyprland`, `Pipewire`, `UPower`, `Mpris`, `Bluetooth`, `Networking`, `SystemTray`, `Notifications`, `DesktopEntries`.
- **Strict Launcher Isolation Rule:** Zap **must** launch apps via `uwsm app -- <desktop-id>` (never raw `DesktopEntry.execute()`) so apps land in their own systemd scopes and survive shell restarts.
- **Power Key:** Bind `XF86PowerOff` to the power menu, then enable `HandlePowerKey=ignore` in logind.

**Checkpoint 5:** Restarting `kelm-shell.service` leaves open apps running; `smaps_rollup` confirms `Private_Dirty` stays within RAM budget and idle CPU stays near 0%.

---

## Stage 6: Lean Terminal-First Userland

- **Terminal & Shell:** `kitty`, `fish`, `starship`, `fastfetch` (`Ctrl+Shift+C`/`V` copy/paste).
- **CLI Core:** `fd`, `ripgrep`, `fzf`, `zoxide`, `bat`, `eza`, `btop` (disable NVIDIA GPU widget on Host B), `unzip`, `7zip`, `rsync`, `curl`.
- **File Managers:** `yazi` (`ffmpegthumbnailer`, `poppler`, `resvg`) + `thunar` (no autostart daemon; add `udisks2`/`gvfs`/`gvfs-mtp`/`tumbler` from `pkg-optional.txt` only if needed).
- **Media, Docs & Web:** `mpv` (`hwdec=auto-safe`), `imv`, `zathura`, `zathura-pdf-mupdf`, `firefox` (Wayland + VA-API), `neovim`.

---

## Stage 7: Drift Auditing & Offline Backups

- Diff `pacman -Qqe` against `manifests/pkg-*.txt` + active `host-*.txt` to prevent package drift.
- Diff `systemctl list-unit-files --state=enabled` against `manifests/units-*.txt`.
- Inspect `systemd-analyze`, `smaps_rollup`, `vainfo`, and sysfs GPU `power_state` strictly on-demand (never via background monitors).
- Back up `~/kelm` and `/etc` custom drop-ins offline via `rsync`.
