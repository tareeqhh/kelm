pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    property bool active: false

    function setActive(enabled, silent) {
        const flag = Boolean(enabled);
        if (flag === active && inhibitProc.running === flag)
            return active;

        if (flag) {
            active = true;
            if (!inhibitProc.running)
                inhibitProc.running = true;
            if (!silent)
                ActionReceipt.show("Caffeine · On", "accent");
        } else {
            active = false;
            if (inhibitProc.running)
                inhibitProc.running = false;
            if (!silent)
                ActionReceipt.show("Caffeine · Off", "info");
        }
        return active;
    }

    function toggle(silent) {
        return setActive(!active, silent);
    }

    Component.onDestruction: {
        if (inhibitProc.running)
            inhibitProc.running = false;
    }

    Process {
        id: inhibitProc
        // Managed systemd-inhibit idle hold; exits cleanly on toggle OFF or shell shutdown
        command: [
            "systemd-inhibit",
            "--what=idle",
            "--who=kelm",
            "--why=Caffeine mode active",
            "--mode=block",
            "sleep", "infinity"
        ]
        onExited: (exitCode, exitStatus) => {
            if (root.active)
                root.active = false;
        }
    }

    function statusJson() {
        return JSON.stringify({
            active: active,
            running: inhibitProc.running
        });
    }
}
