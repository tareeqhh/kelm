pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    property bool active: false
    property bool _savedDnd: false

    function setActive(enabled, silent) {
        const flag = Boolean(enabled);
        if (active === flag)
            return active;

        active = flag;

        if (flag) {
            _savedDnd = BarState.dnd;
            if (!BarState.dnd)
                BarState.setDnd(true, true);

            // Route blur strictly through BlurController two-phase handshake (kelm:lock untouched)
            BlurController.setGameModeOverride(true);

            // Disable compositor animations & collapse gaps via batch (never touches rounding/shadow/lock blur)
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ animations = { enabled = false }, general = { gaps_in = 0, gaps_out = 0 } })"
            ]);

            if (!silent)
                ActionReceipt.show("Game Mode · On", "warn");
        } else {
            // Restore Hyprland defaults matching lua/settings.lua
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ animations = { enabled = true }, general = { gaps_in = 4, gaps_out = 6 } })"
            ]);

            if (BarState.dnd !== _savedDnd)
                BarState.setDnd(_savedDnd, true);

            BlurController.setGameModeOverride(false);

            if (!silent)
                ActionReceipt.show("Game Mode · Off", "ok");
        }
        return active;
    }

    function toggle(silent) {
        return setActive(!active, silent);
    }

    function statusJson() {
        return JSON.stringify({
            active: active,
            effective_blur: BlurController.effectiveBlur,
            dnd: BarState.dnd
        });
    }
}
