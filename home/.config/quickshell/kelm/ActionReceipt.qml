pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string message: ""
    property string tone: "info"   // "info" | "accent" | "ok" | "warn" | "danger"
    property bool active: false
    property int sequence: 0

    readonly property color toneColor: {
        switch (root.tone) {
        case "ok":     return Theme.semanticOk;
        case "warn":   return Theme.semanticWarn;
        case "danger": return Theme.semanticDanger;
        case "accent": return Theme.accentPrimary;
        default:       return Theme.semanticInfo;
        }
    }

    function show(msg, toneName, durationMs) {
        const clean = String(msg || "").trim();
        if (clean.length === 0)
            return;
        root.message = clean;
        root.tone = toneName && toneName.length > 0 ? toneName : "info";
        root.sequence += 1;
        root.active = true;
        dismissTimer.interval = (durationMs && durationMs >= 400) ? durationMs : 1200;
        dismissTimer.restart();
    }

    function clear() {
        dismissTimer.stop();
        root.active = false;
    }

    Timer {
        id: dismissTimer
        interval: 1200
        repeat: false
        running: false
        onTriggered: {
            root.active = false;
        }
    }
}
