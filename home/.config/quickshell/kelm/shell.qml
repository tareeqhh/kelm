//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "bar"

ShellRoot {
    id: root

    property bool _pendingThemeReceipt: false

    Component.onCompleted: {
        // Strict zero-inotify contract: reloads happen strictly via IPC.
        Quickshell.watchFiles = false;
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

        function status(): string {
            return JSON.stringify({
                style: BarState.barStyle,
                styles_count: BarRegistry.styles.length,
                waycat_mode: BarState.waycatMode,
                dnd: BarState.dnd,
                blur_enabled: Theme.blurEnabled,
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

    // --- Reactive Blur surface hook ready for Chat 4 BlurController ---
    IpcHandler {
        target: "blur"

        function setSurface(enabled: bool): string {
            Theme.blurEnabled = enabled;
            return "ok:" + Theme.blurEnabled;
        }
    }

    // --- Clean minimal Chat 4 / 5 / 7 IPC stubs (zero crashes before those chats land) ---
    IpcHandler {
        target: "controlCenter"
        function toggle(): string { ShellHooks.openControlCenter(BarState.barStyle); return "stub:chat4"; }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): string { ShellHooks.openLauncher("apps"); return "stub:chat5"; }
        function clip(): string   { ShellHooks.openLauncher("clip"); return "stub:chat5"; }
    }

    IpcHandler {
        target: "notifications"
        function toggleHistory(): string { ShellHooks.openNotificationHistory(); return "stub:chat7"; }
    }

    IpcHandler {
        target: "power"
        function toggle(): string { ShellHooks.openPowerMenu(); return "stub:chat7"; }
    }
}
