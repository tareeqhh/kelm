pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import ".."

Singleton {
    id: root

    // Initialized empty per Pass 2 §3.2; tile auto-hides when length === 0 (never fakes profiles)
    property var availableProfiles: []
    property bool isPlaceholderDriver: false
    property bool _probed: false

    readonly property bool available: availableProfiles.length > 0

    readonly property string activeProfile: {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver:  return "power-saver";
        case PowerProfile.Performance: return "performance";
        default:                       return "balanced";
        }
    }

    readonly property string activeLabel: {
        switch (activeProfile) {
        case "power-saver": return "Saver";
        case "performance": return "Perf";
        default:            return "Balanced";
        }
    }

    readonly property string activeIcon: {
        switch (activeProfile) {
        case "power-saver": return Icons.leaf;
        case "performance": return Icons.flame;
        default:            return Icons.gauge;
        }
    }

    Component.onCompleted: probe()

    function probe() {
        if (!probeProc.running)
            probeProc.running = true;
    }

    function setProfile(name, silent) {
        if (availableProfiles.indexOf(name) === -1)
            return false;
        if (name === "power-saver")
            PowerProfiles.profile = PowerProfile.PowerSaver;
        else if (name === "performance" && PowerProfiles.hasPerformanceProfile)
            PowerProfiles.profile = PowerProfile.Performance;
        else
            PowerProfiles.profile = PowerProfile.Balanced;

        if (!silent)
            ActionReceipt.show("Power · " + labelFor(name), name === "performance" ? "warn" : "accent");
        return true;
    }

    function cycleProfile() {
        if (!available)
            return activeProfile;
        const idx = availableProfiles.indexOf(activeProfile);
        const next = availableProfiles[(idx + 1) % availableProfiles.length];
        setProfile(next, false);
        return next;
    }

    function labelFor(name) {
        if (name === "power-saver") return "Power Saver";
        if (name === "performance") return "Performance";
        return "Balanced";
    }

    // One-shot D-Bus property check (no polling, no Python gi dependency)
    Process {
        id: probeProc
        command: [
            "sh", "-c",
            "busctl get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles Profiles 2>/dev/null || echo ''"
        ]
        stdout: SplitParser {
            onRead: data => {
                root._probed = true;
                const s = String(data || "");
                const found = [];
                if (s.indexOf("\"power-saver\"") !== -1) found.push("power-saver");
                if (s.indexOf("\"balanced\"") !== -1) found.push("balanced");
                if (s.indexOf("\"performance\"") !== -1 && PowerProfiles.hasPerformanceProfile) found.push("performance");
                root.isPlaceholderDriver = (s.indexOf("\"placeholder\"") !== -1);
                // Never fake profiles on hosts whose PPD only exposes the placeholder driver (e.g. Host A)
                root.availableProfiles = root.isPlaceholderDriver ? [] : found;
            }
        }
    }

    function statusJson() {
        return JSON.stringify({
            available: available,
            profiles: availableProfiles,
            active: activeProfile,
            has_performance: PowerProfiles.hasPerformanceProfile,
            placeholder_driver: isPlaceholderDriver
        });
    }
}
