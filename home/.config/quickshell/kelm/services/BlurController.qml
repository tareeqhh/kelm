pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    readonly property string statePath: {
        const stateHome = Quickshell.env("XDG_STATE_HOME");
        const base = (stateHome && stateHome.length > 0)
            ? stateHome
            : (Quickshell.env("HOME") + "/.local/state");
        return base + "/kelm/shell-state.json";
    }

    // Persisted user preference + runtime GameMode override
    readonly property bool userBlurEnabled: stateData.user_blur_enabled
    property bool gameMode: false
    readonly property bool effectiveBlur: userBlurEnabled && !gameMode

    property bool busy: false
    property bool _hasPending: false
    property bool _pendingTarget: true
    property bool _lastApplied: true
    property bool _initialized: false
    property int handshakeCount: 0

    signal effectiveBlurApplied(bool enabled)

    Component.onCompleted: {
        _initialized = true;
        // Sync runtime Theme & Hyprland named rules on startup if persisted state is OFF
        if (!effectiveBlur) {
            _enqueueHandshake(false);
        } else {
            Theme.blurEnabled = true;
            _lastApplied = true;
        }
    }

    function setUserBlur(enabled, silent) {
        const flag = Boolean(enabled);
        if (stateData.user_blur_enabled !== flag) {
            stateData.user_blur_enabled = flag;
            stateFile.writeAdapter();
        }
        _enqueueHandshake(effectiveBlur);
        if (!silent) {
            if (gameMode && flag)
                ActionReceipt.show("Blur · Queued (Game Mode)", "info");
            else
                ActionReceipt.show(effectiveBlur ? "Blur · On" : "Blur · Off", effectiveBlur ? "accent" : "info");
        }
        return effectiveBlur;
    }

    function toggleUserBlur(silent) {
        return setUserBlur(!stateData.user_blur_enabled, silent);
    }

    function setGameModeOverride(active) {
        const flag = Boolean(active);
        if (gameMode === flag)
            return effectiveBlur;
        gameMode = flag;
        _enqueueHandshake(effectiveBlur);
        return effectiveBlur;
    }

    function _enqueueHandshake(target) {
        if (busy) {
            _hasPending = true;
            _pendingTarget = target;
            return;
        }
        _startHandshake(target);
    }

    function _startHandshake(target) {
        busy = true;
        _hasPending = false;
        _pendingTarget = target;

        if (!target) {
            // Two-phase OFF:
            // Phase 1: Immediately switch QML surfaces to 1.00 opaque + 1px #303030 outer border.
            Theme.blurEnabled = false;
            // Phase 2: Wait ~2 frames for Wayland commit, then disable named Hyprland rules
            // (_G.kelm_set_session_blur ONLY toggles kelm:bar & kelm:popup; kelm:lock stays ON).
            offPhaseTimer.restart();
        } else {
            // Two-phase ON:
            // Phase 1: Enable named Hyprland layer rules FIRST via _G.kelm_set_session_blur(true).
            // Phase 2: Restore frosted QML alpha on command exit (zero transparent unblurred flash).
            _runHyprBlurEval(true);
        }
    }

    function _runHyprBlurEval(enableFlag) {
        hyprBlurProc.targetState = enableFlag;
        hyprBlurProc.command = [
            "hyprctl", "eval",
            "if type(_G.kelm_set_session_blur)=='function' then _G.kelm_set_session_blur(" + (enableFlag ? "true" : "false") + ") end"
        ];
        hyprBlurProc.running = true;
    }

    function _finishHandshake(appliedState) {
        _lastApplied = appliedState;
        handshakeCount += 1;
        busy = false;
        effectiveBlurApplied(appliedState);

        if (_hasPending) {
            const next = _pendingTarget;
            _hasPending = false;
            if (next !== _lastApplied || Theme.blurEnabled !== next) {
                _startHandshake(next);
            }
        }
    }

    Timer {
        id: offPhaseTimer
        interval: 34
        repeat: false
        running: false
        onTriggered: root._runHyprBlurEval(false)
    }

    Process {
        id: hyprBlurProc
        property bool targetState: true
        onExited: (exitCode, exitStatus) => {
            if (targetState) {
                // Phase 2 ON: Hyprland blur rule is now active; apply frosted QML alpha.
                Theme.blurEnabled = true;
            }
            root._finishHandshake(targetState);
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: false
        blockLoading: true
        atomicWrites: true
        printErrors: false

        adapter: JsonAdapter {
            id: stateData
            property bool user_blur_enabled: true
        }
    }

    function statusJson() {
        return JSON.stringify({
            user_blur: userBlurEnabled,
            game_mode: gameMode,
            effective_blur: effectiveBlur,
            theme_blur: Theme.blurEnabled,
            outer_border_px: Theme.outerBorderWidth,
            busy: busy,
            handshakes: handshakeCount
        });
    }
}
