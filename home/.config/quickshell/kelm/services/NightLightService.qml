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
        return base + "/kelm/nightlight-state.json";
    }

    property bool available: false
    property bool _probed: false
    readonly property bool enabled: stateData.enabled
    readonly property int temperature: stateData.temperature // 2500..6500 K
    property int _pendingTemp: 4000

    function probe() {
        if (!_probed && !probeProc.running)
            probeProc.running = true;
    }

    function setEnabled(flag, silent) {
        const next = Boolean(flag);
        if (!available && next) {
            if (!silent)
                ActionReceipt.show("Night Light · Install hyprsunset", "warn");
            return false;
        }
        if (stateData.enabled !== next) {
            stateData.enabled = next;
            stateFile.writeAdapter();
        }
        if (next) {
            _pendingTemp = stateData.temperature;
            tempDebounce.restart();
        } else {
            tempDebounce.stop();
            // Identity avoids gamma flash on disable
            Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"]);
        }
        if (!silent)
            ActionReceipt.show(next ? ("Night Light · " + stateData.temperature + "K") : "Night Light · Off", next ? "accent" : "info");
        return stateData.enabled;
    }

    function toggle(silent) {
        return setEnabled(!stateData.enabled, silent);
    }

    function setTemperature(kelvin) {
        const clamped = Math.max(2500, Math.min(6500, Math.round((Number(kelvin) || 4000) / 100) * 100));
        if (stateData.temperature !== clamped) {
            stateData.temperature = clamped;
            stateFile.writeAdapter();
        }
        if (available && stateData.enabled) {
            _pendingTemp = clamped;
            tempDebounce.restart();
        }
        return clamped;
    }

    Timer {
        id: tempDebounce
        interval: 90
        repeat: false
        running: false
        onTriggered: {
            if (root.available && root.enabled) {
                Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root._pendingTemp)]);
            }
        }
    }

    Process {
        id: probeProc
        command: ["sh", "-c", "command -v hyprsunset >/dev/null 2>&1 && echo 1 || echo 0"]
        stdout: SplitParser {
            onRead: data => {
                root._probed = true;
                root.available = (String(data || "").trim() === "1");
                if (root.available && root.enabled) {
                    root._pendingTemp = root.temperature;
                    tempDebounce.restart();
                }
            }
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
            property bool enabled: false
            property int temperature: 4000
        }
    }

    function statusJson() {
        return JSON.stringify({
            available: available,
            enabled: enabled,
            temperature: temperature
        });
    }
}
