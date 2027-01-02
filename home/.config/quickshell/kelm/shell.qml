//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "bar"
import "cc"
import "launcher"

ShellRoot {
    id: root

    property bool _pendingThemeReceipt: false

    Component.onCompleted: {
        // Strict zero-inotify contract: reloads happen strictly via IPC.
        Quickshell.watchFiles = false;
        BrightnessService.refresh();
    }

    Connections {
        target: Theme
        function onThemeReloaded() {
            if (root._pendingThemeReceipt) {
                root._pendingThemeReceipt = false;
                ActionReceipt.show("Accent · " + Theme.accentName, "accent");
            }
        }
    }

    // Mount pluggable top bar on every active screen
    Variants {
        model: Quickshell.screens
        delegate: BarHost {
            required property var modelData
            screen: modelData
        }
    }

    // Mount lazy Control Center host (kelm:popup, 185ms teardown grace, HyprlandFocusGrab)
    ControlCenterHost {
        id: controlCenterHost
    }

    // Mount lazy Unified Launcher host (kelm:popup, 185ms teardown grace, HyprlandFocusGrab)
    LauncherHost {
        id: launcherHost
    }

    // --- Theme IPC (Chat 2 + Chat 3 ActionReceipt feedback) ---
    IpcHandler {
        target: "theme"

        function reload(): string {
            root._pendingThemeReceipt = true;
            Theme.reload();
            return "ok";
        }

        function status(): string {
            return Theme.statusJson();
        }
    }

    // --- Pluggable Bar IPC (BAR_STYLES_EXTENSIBLE) ---
    IpcHandler {
        target: "bar"

        function setStyle(styleId: string): string {
            if (!BarState.setStyle(styleId, false))
                return "err:unknown_style";
            return "ok:" + BarState.barStyle;
        }

        function toggleStyle(): string {
            const nextId = BarState.toggleStyle();
            return "ok:" + nextId;
        }

        function style(): string {
            return BarState.barStyle;
        }

        function listStyles(): string {
            return BarRegistry.listJson();
        }

        function setExpansion(px: int): string {
            BarState.expansionPx = Math.max(0, Math.min(460, px));
            return "ok:" + BarState.expansionPx;
        }

        function setClockOverride(hhmm: string): string {
            BarState.clockTestOverride = String(hhmm || "");
            return "ok:" + (BarState.clockTestOverride || "live");
        }

        function openPopup(popupName: string): string {
            ModalController.requestBarPopup(popupName);
            return "ok:" + popupName;
        }

        function closePopups(): string {
            ModalController.requestBarPopup("");
            return "ok";
        }

        function status(): string {
            return JSON.stringify({
                style: BarState.barStyle,
                styles_count: BarRegistry.styles.length,
                waycat_mode: BarState.waycatMode,
                dnd: BarState.dnd,
                blur_enabled: Theme.blurEnabled,
                effective_blur: BlurController.effectiveBlur,
                game_mode: GameModeService.active,
                active_modal: ModalController.activeModal,
                active_bar_popup: ModalController.activeBarPopup,
                expansion_px: BarState.expansionPx,
                workspace: ShellHooks.activeWorkspaceId,
                battery_pct: ShellHooks.batteryInt,
                wifi_connected: ShellHooks.networkInfo.connected,
                receipt_active: ActionReceipt.active,
                sysstats_users: SysStats.users
            });
        }
    }

    // --- ActionReceipt IPC (shared across Chats 3-7) ---
    IpcHandler {
        target: "receipt"

        function trigger(message: string, tone: string): string {
            ActionReceipt.show(message, tone || "info");
            return "ok";
        }

        function clear(): string {
            ActionReceipt.clear();
            return "ok";
        }
    }

    // --- Waycat IPC ---
    IpcHandler {
        target: "waycat"

        function setMode(mode: string): string {
            return BarState.setWaycatMode(mode, false) ? ("ok:" + BarState.waycatMode) : "err:invalid_mode";
        }

        function toggleMode(): string {
            return "ok:" + BarState.toggleWaycatMode();
        }
    }

    // --- DND IPC ---
    IpcHandler {
        target: "dnd"

        function toggle(): string {
            return "ok:" + BarState.toggleDnd();
        }

        function set(enabled: bool): string {
            return "ok:" + BarState.setDnd(enabled, false);
        }

        function status(): string {
            return BarState.dnd ? "on" : "off";
        }
    }

    // --- Chat 4: ModalController IPC ---
    IpcHandler {
        target: "modal"

        function close(): string {
            return ModalController.close("ipc") ? "ok:closed" : "ok:none";
        }

        function status(): string {
            return ModalController.statusJson();
        }
    }

    // --- Chat 4: Control Center IPC ---
    IpcHandler {
        target: "controlCenter"

        function toggle(): string {
            const opened = ModalController.toggleControlCenter(BarState.barStyle);
            return opened ? ("ok:open:" + ModalController.activeLayout) : "ok:closed";
        }

        function open(layout: string): string {
            ModalController.openControlCenter(layout || BarState.barStyle, "main");
            return "ok:open:" + ModalController.activeLayout;
        }

        function close(): string {
            ModalController.close("ipc");
            return "ok:closed";
        }

        function setPage(page: string): string {
            return "ok:" + ModalController.setControlCenterPage(page);
        }

        function status(): string {
            return JSON.stringify({
                open: ModalController.isControlCenterOpen,
                loader_active: controlCenterHost.loaderActive,
                layout: ModalController.activeLayout,
                page: ModalController.controlCenterPage,
                wifi: JSON.parse(NetworkService.statusJson()),
                bt: JSON.parse(BluetoothService.statusJson()),
                audio: JSON.parse(AudioService.statusJson()),
                brightness: JSON.parse(BrightnessService.statusJson()),
                power: JSON.parse(PowerProfileService.statusJson()),
                nightlight: JSON.parse(NightLightService.statusJson()),
                caffeine: JSON.parse(CaffeineService.statusJson()),
                gamemode: JSON.parse(GameModeService.statusJson())
            });
        }
    }

    // --- Chat 4: BlurController Two-Phase Handshake IPC ---
    IpcHandler {
        target: "blur"

        function toggle(): string {
            return "ok:" + BlurController.toggleUserBlur(false);
        }

        function set(enabled: bool): string {
            return "ok:" + BlurController.setUserBlur(enabled, false);
        }

        function setSurface(enabled: bool): string {
            return "ok:" + BlurController.setUserBlur(enabled, true);
        }

        function status(): string {
            return BlurController.statusJson();
        }
    }

    // --- Chat 4: GameMode IPC ---
    IpcHandler {
        target: "gamemode"

        function toggle(): string {
            return "ok:" + GameModeService.toggle(false);
        }

        function set(enabled: bool): string {
            return "ok:" + GameModeService.setActive(enabled, false);
        }

        function status(): string {
            return GameModeService.statusJson();
        }
    }

    // --- Chat 4: Caffeine (systemd-inhibit) IPC ---
    IpcHandler {
        target: "caffeine"

        function toggle(): string {
            return "ok:" + CaffeineService.toggle(false);
        }

        function set(enabled: bool): string {
            return "ok:" + CaffeineService.setActive(enabled, false);
        }

        function status(): string {
            return CaffeineService.statusJson();
        }
    }

    // --- Chat 4: Audio & Brightness IPC ---
    IpcHandler {
        target: "audio"

        function setVolume(pct: int): string {
            const applied = AudioService.setVolumePercent(pct);
            return "ok:" + Math.round(applied * 100);
        }

        function status(): string {
            return AudioService.statusJson();
        }
    }

    IpcHandler {
        target: "brightness"

        function notify(): string {
            BrightnessService.refresh();
            return "ok";
        }

        function set(pct: int): string {
            return "ok:" + BrightnessService.setPercent(pct);
        }

        function step(delta: int): string {
            return "ok:" + BrightnessService.stepPercent(delta);
        }

        function status(): string {
            return BrightnessService.statusJson();
        }
    }

    IpcHandler {
        target: "scale"

        function status(): string {
            return JSON.stringify({
                screen_width: UiScale.screenWidth,
                screen_height: UiScale.screenHeight,
                compact: UiScale.isCompact,
                bar_height: UiScale.barHeight,
                collapsed_pill_width: UiScale.collapsedPillWidth,
                top_gap: UiScale.topGap,
                orbit_diameter: UiScale.orbitDiameter,
                cc_size: [UiScale.ccWidth, UiScale.ccHeight],
                launcher_size: [UiScale.launcherWidth, UiScale.launcherHeight],
                picker_size: [UiScale.pickerWidth, UiScale.pickerHeight]
            });
        }
    }

    // --- Chat 5: Unified Launcher IPC ---
    IpcHandler {
        target: "launcher"

        function toggle(): string {
            const opened = ModalController.toggleLauncher("apps");
            return opened ? ("ok:open:" + ModalController.launcherMode) : "ok:closed";
        }

        function open(mode: string): string {
            ModalController.openLauncher(mode || "apps");
            return "ok:open:" + ModalController.launcherMode;
        }

        function toggleMode(mode: string): string {
            const opened = ModalController.toggleLauncher(mode || "apps");
            return opened ? ("ok:open:" + ModalController.launcherMode) : "ok:closed";
        }

        function clip(): string {
            const opened = ModalController.toggleLauncher("clip");
            return opened ? ("ok:open:" + ModalController.launcherMode) : "ok:closed";
        }

        function bar(): string {
            const opened = ModalController.toggleLauncher("bar");
            return opened ? ("ok:open:" + ModalController.launcherMode) : "ok:closed";
        }

        function close(): string {
            if (ModalController.isLauncherOpen)
                ModalController.close("ipc");
            return "ok:closed";
        }

        function status(): string {
            return JSON.stringify({
                open: ModalController.isLauncherOpen,
                loader_active: launcherHost.loaderActive,
                mode: ModalController.launcherMode,
                expansion_px: BarState.expansionPx,
                bar_style: BarState.barStyle,
                bar_styles_count: BarRegistry.styles.length,
                clip_count: ClipboardService.items.length,
                cursor_theme: CursorService.activeTheme,
                cursor_size: CursorService.activeSize
            });
        }
    }

    // --- Clean minimal Chat 7 IPC stubs ---

    IpcHandler {
        target: "notifications"
        function toggleHistory(): string { ShellHooks.openNotificationHistory(); return "stub:chat7"; }
    }

    IpcHandler {
        target: "power"
        function toggle(): string { ShellHooks.openPowerMenu(); return "stub:chat7"; }
    }
}
