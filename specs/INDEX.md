# kelm — Architecture & Specification Index

**Repository:** `tareeqhh/kelm`
**Active Authority:** **`specs/REDESIGN_V2_SPEC.md`** (`LOCKED` — Redesign v2, Chats `6A`–`6H`)

| Document | Path | Status | Scope |
| :--- | :--- | :--- | :--- |
| **Redesign v2 (Canonical)** | `specs/REDESIGN_V2_SPEC.md` | **ACTIVE (#1 AUTHORITY)** | Unified Redesign v2 visual/motion/scaling spec + all surviving hardware, runtime, theme, and installer locks (`6A`–`6H`) |
| **Build Protocol** | `specs/BUILD_PROTOCOL.md` | **ACTIVE** | Micro-chat governance (`6A`–`6H`), guardrails, handoff format |
| **Build State Ledger** | `specs/BUILD_STATE.md` | **LIVE LEDGER** | Orchestrator-owned record of completed commits and build gates |
| **Pass 1 (Archived)** | `specs/archive/pass-1-foundation.md` | **QUARANTINED / SUPERSEDED** | Legacy Pass 1 spec (kept until `git rm -rf` in `6H`) |
| **Pass 2 (Archived)** | `specs/archive/pass-2-shell-core.md` | **QUARANTINED / SUPERSEDED** | Legacy Pass 2 spec (kept until `git rm -rf` in `6H`) |
| **Pass 3 (Archived)** | `specs/archive/pass-3-interaction.md` | **QUARANTINED / SUPERSEDED** | Legacy Pass 3 spec (kept until `git rm -rf` in `6H`) |
| **Pass 4 (Archived)** | `specs/archive/pass-4-unification.md` | **QUARANTINED / SUPERSEDED** | Legacy Pass 4 spec (kept until `git rm -rf` in `6H`) |

## Active Build Gates (`6A`–`6H`)
1. `HYPRLAND_057_VERIFY` (`6A` delta) — Native `0.57.2` Lua springs, `rounding = 6`, Host A `passes = 2` frosted blur, `noanim` on all 6 `kelm:*` namespaces.
2. `WALLPAPER_THEME_GATE` (`6A` + `6F`) — 13-theme dark+dynamic atomic engine v2, headless `awww` `380ms` uniform fade, `wallthumbs` `480x270`, Host B `D3cold` preservation.
3. `BAR_STYLES_EXTENSIBLE` (`6B`) — `Orbit Trio`, `Single Island`, `Small Notch` + responsive `1366x768` / `1920x1080` scaling.
4. `QUICKSHELL_032_VERIFY` (`6C`–`6G`) — Inline OSD, privacy Notification Ticker (`#1398`/`#1557`), Control Center, Launcher (`qalc` + `cliphist`), Lockscreen, Polkit, Power Menu.
5. `CLOCK_STYLE_GATE` (`6G`) — SF Compact Display Heavy/Black hero lockscreen/greeter clock + `greetd` cutover & SDDM retirement.
6. `HOSTB_D3COLD_SUSPEND_GATE` (`6H`) — Bare-metal Host B `D3cold` + `lsof /dev/nvidia* = 0` + suspend/resume + standalone `install.sh` E2E verification.
