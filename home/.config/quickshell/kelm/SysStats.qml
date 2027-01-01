pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Strictly refcounted: 0 timers and 0 reads while users === 0
    property int users: 0

    property int cpuPercent: 0
    property int ramPercent: 0
    property string ramText: "—"
    property string gpuText: "—"

    property double _prevTotal: 0
    property double _prevIdle: 0

    function acquire() {
        users += 1;
        if (users === 1)
            sampleNow();
    }

    function release() {
        users = Math.max(0, users - 1);
    }

    function sampleNow() {
        statFile.reload();
        memFile.reload();
        if (!gpuProbe.running)
            gpuProbe.running = true;
    }

    Timer {
        id: pollTimer
        interval: 1500
        repeat: true
        running: root.users > 0
        onTriggered: root.sampleNow()
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        watchChanges: false
        printErrors: false
        onLoaded: {
            const firstLine = (statFile.text() || "").split("\n")[0] || "";
            const parts = firstLine.trim().split(/\s+/);
            if (parts.length >= 5 && parts[0] === "cpu") {
                const user = Number(parts[1]) || 0;
                const nice = Number(parts[2]) || 0;
                const sys  = Number(parts[3]) || 0;
                const idle = Number(parts[4]) || 0;
                const iow  = Number(parts[5]) || 0;
                const irq  = Number(parts[6]) || 0;
                const sirq = Number(parts[7]) || 0;
                const steal = Number(parts[8]) || 0;
                const idleAll = idle + iow;
                const total = user + nice + sys + idleAll + irq + sirq + steal;
                if (root._prevTotal > 0 && total > root._prevTotal) {
                    const dt = total - root._prevTotal;
                    const di = idleAll - root._prevIdle;
                    root.cpuPercent = Math.max(0, Math.min(100, Math.round(((dt - di) / dt) * 100)));
                }
                root._prevTotal = total;
                root._prevIdle = idleAll;
            }
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        watchChanges: false
        printErrors: false
        onLoaded: {
            const txt = memFile.text() || "";
            const mTot = txt.match(/^MemTotal:\s+(\d+)/m);
            const mAvail = txt.match(/^MemAvailable:\s+(\d+)/m);
            if (mTot && mAvail) {
                const totKb = Number(mTot[1]) || 1;
                const availKb = Number(mAvail[1]) || 0;
                const usedKb = Math.max(0, totKb - availKb);
                root.ramPercent = Math.max(0, Math.min(100, Math.round((usedKb / totKb) * 100)));
                const usedGb = (usedKb / 1048576.0).toFixed(1);
                const totGb = (totKb / 1048576.0).toFixed(1);
                root.ramText = usedGb + " / " + totGb + "G";
            }
        }
    }

    // Passive sysfs-only GPU probe: reads AMD gpu_busy_percent or Intel/NVIDIA runtime_status (never wakes D3cold RTX)
    Process {
        id: gpuProbe
        command: [
            "sh", "-c",
            "for p in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r $p ] && { printf '%s%%\n' $(cat $p); exit 0; }; done; " +
            "for d in /sys/class/drm/card*/device; do [ -r $d/vendor ] || continue; v=$(cat $d/vendor 2>/dev/null); " +
            "if [ $v = 0x10de ] && [ -r $d/power/runtime_status ]; then s=$(cat $d/power/runtime_status 2>/dev/null); [ $s = suspended ] && echo D3cold && exit 0; fi; done; echo iGPU"
        ]
        stdout: SplitParser {
            onRead: data => {
                const s = String(data || "").trim();
                if (s.length > 0)
                    root.gpuText = s;
            }
        }
    }
}
