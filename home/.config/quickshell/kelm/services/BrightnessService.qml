pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    property bool available: false
    property bool writable: false
    property bool hasBrightnessctl: false
    property string deviceName: ""
    property int currentRaw: 0
    property int maxRaw: 100
    property int percent: 100
    property int _pendingPct: -1
    property bool _probed: false

    function refresh() {
        if (!probeProc.running)
            probeProc.running = true;
    }

    function setPercent(pct) {
        const clamped = Math.max(2, Math.min(100, Math.round(Number(pct) || 2)));
        percent = clamped;
        _pendingPct = clamped;
        if (!writable) {
            return clamped;
        }
        writeDebounce.restart();
        return clamped;
    }

    function stepPercent(delta) {
        return setPercent(percent + delta);
    }

    Timer {
        id: writeDebounce
        interval: 70
        repeat: false
        running: false
        onTriggered: {
            if (root._pendingPct < 0)
                return;
            const target = root._pendingPct;
            root._pendingPct = -1;
            if (root.hasBrightnessctl) {
                Quickshell.execDetached(["brightnessctl", "-c", "backlight", "-e4", "-n2", "set", target + "%"]);
            } else if (root.writable && root.deviceName.length > 0 && root.maxRaw > 0) {
                const rawVal = Math.max(1, Math.round((target / 100.0) * root.maxRaw));
                Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" > \"/sys/class/backlight/$2/brightness\"", "--", String(rawVal), root.deviceName]);
            }
        }
    }

    // One-shot backlight probe (triggered on Control Center open or hotkey IPC; zero idle polling)
    Process {
        id: probeProc
        command: [
            "sh", "-c",
            "has_bc=0; command -v brightnessctl >/dev/null 2>&1 && has_bc=1; " +
            "for d in /sys/class/backlight/*; do [ -d \"$d\" ] || continue; " +
            "name=$(basename \"$d\"); cur=$(cat \"$d/brightness\" 2>/dev/null || echo 0); max=$(cat \"$d/max_brightness\" 2>/dev/null || echo 0); " +
            "w=0; if [ \"$has_bc\" = 1 ] || [ -w \"$d/brightness\" ]; then w=1; fi; " +
            "printf '%s|%s|%s|%s|%s\n' \"$name\" \"$cur\" \"$max\" \"$has_bc\" \"$w\"; exit 0; done; " +
            "echo 'NONE|0|0|0|0'"
        ]
        stdout: SplitParser {
            onRead: data => {
                const parts = String(data || "").trim().split("|");
                if (parts.length < 5)
                    return;
                root._probed = true;
                if (parts[0] === "NONE") {
                    root.available = false;
                    root.writable = false;
                    root.deviceName = "";
                    return;
                }
                root.deviceName = parts[0];
                root.currentRaw = Math.max(0, Number(parts[1]) || 0);
                root.maxRaw = Math.max(1, Number(parts[2]) || 1);
                root.hasBrightnessctl = (parts[3] === "1");
                root.writable = (parts[4] === "1");
                root.available = true;
                root.percent = Math.max(1, Math.min(100, Math.round((root.currentRaw / root.maxRaw) * 100)));
            }
        }
    }

    function statusJson() {
        return JSON.stringify({
            available: available,
            writable: writable,
            has_brightnessctl: hasBrightnessctl,
            device: deviceName,
            percent: percent
        });
    }
}
