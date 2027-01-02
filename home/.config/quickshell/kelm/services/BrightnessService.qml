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
    property bool ramping: false
    property bool _probed: false

    // Smooth ~120ms ramp state (6 steps x 20ms = 120ms; zero idle timers when settled)
    readonly property int rampSteps: 6
    readonly property int rampStepIntervalMs: 20
    property real _rampStartPct: 100
    property real _rampCurrentPct: 100
    property real _rampTargetPct: 100
    property int  _rampStepIndex: 0
    property int  _lastWrittenPct: -1
    property int  _queuedPct: -1

    Component.onCompleted: {
        // Single one-shot probe at startup (zero idle polling) so first hotkey ramps from live hardware %
        refresh();
    }

    function refresh() {
        if (!probeProc.running)
            probeProc.running = true;
    }

    function setPercent(pct) {
        const clamped = Math.max(2, Math.min(100, Math.round(Number(pct) || 2)));
        percent = clamped;
        if (!available || !writable)
            return clamped;

        if (!_probed) {
            _rampCurrentPct = clamped;
            _rampTargetPct = clamped;
            _dispatchWrite(clamped);
            return clamped;
        }

        const startVal = ramping ? _rampCurrentPct : (_lastWrittenPct >= 0 ? _lastWrittenPct : _rampCurrentPct);
        if (Math.round(startVal) === clamped) {
            rampTimer.stop();
            ramping = false;
            _rampCurrentPct = clamped;
            _rampTargetPct = clamped;
            _dispatchWrite(clamped);
            return clamped;
        }

        // Clean cancellation & retargeting on rapid key holds / slider drags
        _rampStartPct = startVal;
        _rampTargetPct = clamped;
        _rampStepIndex = 0;
        ramping = true;
        rampTimer.restart();
        _advanceRampStep();
        return clamped;
    }

    function stepPercent(delta) {
        const base = available ? (ramping ? Math.round(_rampTargetPct) : percent) : percent;
        return setPercent(base + Number(delta || 0));
    }

    function _advanceRampStep() {
        if (!ramping)
            return;

        _rampStepIndex += 1;
        const t = Math.min(1.0, _rampStepIndex / rampSteps);
        // Smooth ease-out quadratic interpolation over ~120ms
        const eased = 1.0 - (1.0 - t) * (1.0 - t);
        const nextFloat = _rampStartPct + (_rampTargetPct - _rampStartPct) * eased;
        const nextInt = Math.max(2, Math.min(100, Math.round(nextFloat)));
        _rampCurrentPct = nextFloat;

        if (nextInt !== _lastWrittenPct || t >= 1.0)
            _dispatchWrite(nextInt);

        if (_rampStepIndex >= rampSteps) {
            rampTimer.stop();
            ramping = false;
            _rampCurrentPct = _rampTargetPct;
            if (Math.round(_rampTargetPct) !== _lastWrittenPct)
                _dispatchWrite(Math.round(_rampTargetPct));
        }
    }

    function _dispatchWrite(targetPct) {
        const val = Math.max(2, Math.min(100, Math.round(targetPct)));
        if (writeProc.running) {
            _queuedPct = val;
            return;
        }
        _lastWrittenPct = val;
        if (root.hasBrightnessctl) {
            writeProc.command = ["brightnessctl", "-c", "backlight", "-e4", "-n2", "-q", "set", val + "%"];
            writeProc.running = true;
        } else if (root.writable && root.deviceName.length > 0 && root.maxRaw > 0) {
            const rawVal = Math.max(1, Math.round((val / 100.0) * root.maxRaw));
            writeProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"/sys/class/backlight/$2/brightness\"", "--", String(rawVal), root.deviceName];
            writeProc.running = true;
        }
    }

    Timer {
        id: rampTimer
        interval: root.rampStepIntervalMs
        repeat: true
        running: false
        onTriggered: root._advanceRampStep()
    }

    Process {
        id: writeProc
        onExited: (exitCode, exitStatus) => {
            if (root._queuedPct >= 0) {
                const next = root._queuedPct;
                root._queuedPct = -1;
                if (next !== root._lastWrittenPct)
                    root._dispatchWrite(next);
            }
        }
    }

    // One-shot backlight probe (zero idle polling)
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
                    rampTimer.stop();
                    root.ramping = false;
                    return;
                }
                root.deviceName = parts[0];
                root.currentRaw = Math.max(0, Number(parts[1]) || 0);
                root.maxRaw = Math.max(1, Number(parts[2]) || 1);
                root.hasBrightnessctl = (parts[3] === "1");
                root.writable = (parts[4] === "1");
                root.available = true;
                const observed = Math.max(2, Math.min(100, Math.round((root.currentRaw / root.maxRaw) * 100)));
                if (!root.ramping) {
                    root.percent = observed;
                    root._rampCurrentPct = observed;
                    root._rampTargetPct = observed;
                    root._lastWrittenPct = observed;
                }
            }
        }
    }

    function statusJson() {
        return JSON.stringify({
            available: available,
            writable: writable,
            has_brightnessctl: hasBrightnessctl,
            device: deviceName,
            percent: percent,
            ramping: ramping,
            ramp_ms: rampSteps * rampStepIntervalMs
        });
    }
}
