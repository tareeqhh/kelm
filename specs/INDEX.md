# kelm — Architecture & Specification Index

**Repository:** `tareeqhh/kelm` (`D:\Projects\kelM`)
**Specification Status:** **ALL 4 DESIGN PASSES LOCKED** (`v1.4-pass4-spec`) — Ready for Pre-Build 0 & Phase 1 Implementation

| Pass | Spec File | Tag / Commit | Scope | Status |
|---|---|---|---|---|
| **Pass 1** | `specs/pass-1-foundation.md` | `v1.1-pass1-spec` (`8769eef`) | Pure obsidian palette, fonts, entry face, modular `hyprland.lua` baseline | **LOCKED** *(wallpaper extractor superseded by Pass 4)* |
| **Pass 2** | `specs/pass-2-shell-chrome.md` | `v1.2-pass2-spec` (`50846d5`) | Single-process Quickshell runtime, `LazyLoader`, blur rules, Top Bar, Control Center | **LOCKED** *(`kelm:wallpaper` superseded by Pass 4 `skwd-wall-v2`)* |
| **Pass 3** | `specs/pass-3-interaction.md` | `v1.3-pass3-spec` (`8331b1f`) | `ModalController`, `kelm` launcher, `cliphist`, Notifications, OSD, `PowerView`, `ActionReceipt` | **LOCKED** *(Wallpaper Island Carousel superseded by Pass 4 `skwd-wall-v2`)* |
| **Pass 4** | `specs/pass-4-unification.md` | `v1.4-pass4-spec` | `kelm-theme` + `matugen`, `skwd-wall-v2-bin` iGPU lock, 6 bundled cursors, `kelm-minimal` rEFInd, 2026 GPU drivers, standalone Bash `install.sh`, `kelm-doctor`, 10-chat build plan | **LOCKED** |

## Open Implementation Gates (Resolved During Respective Build Chats)
1. `LUMEN_RELEASE_GATE` -> **Pre-Build 0** (static idle cursor optimization + 5 stripped cursor `.tar.xz` bundles)
2. `REFIND_THEME_SLOT` -> **Pre-Build 0 / Chat 9** (inverted `#000000` + sharp white `kelm-minimal` asset build)
3. `HYPRLAND_057_VERIFY` -> **Chat 1** (`hyprland.lua` syntax, live border IPC command, startup bind check)
4. `HOSTB_D3COLD_SUSPEND_GATE` -> **Chat 1** (Acer ALG `nvidia-open >= 620.85.02` RTD3 `D3cold` + `s2idle` suspend/resume test; fallback to `nvidia-580xx-dkms` only on GSP `Xid 120` failure)
5. `QUICKSHELL_032_VERIFY` -> **Chat 2** (`FileView` + `JsonAdapter` + `IpcHandler` reload with `Quickshell.watchFiles = false`)
6. `BAR_STYLES_EXTENSIBLE` & `CLOCK_STYLE_GATE` -> **Chat 3** (Top Bar layout + clock typography check)
7. `LAUNCHER_UI_MERGE_GATE` -> **Chat 5** (reference launcher UI inspection & merge)
8. `WALLPAPER_THEME_GATE` -> **Chat 6** (`skwd-wall-v2-bin` Host B `VK_DRIVER_FILES` D3cold test + `matugen` fixed-obsidian template verification)
