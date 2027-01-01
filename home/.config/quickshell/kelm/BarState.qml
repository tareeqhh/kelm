pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string statePath: {
        const stateHome = Quickshell.env("XDG_STATE_HOME");
        const base = (stateHome && stateHome.length > 0)
            ? stateHome
            : (Quickshell.env("HOME") + "/.local/state");
        return base + "/kelm/bar-state.json";
    }

    readonly property string barStyle: stateData.bar_style
    readonly property string waycatMode: stateData.waycat_mode
    readonly property bool dnd: stateData.dnd

    // Transient runtime state for synchronized orbit satellite motion (Chats 3-6)
    property int expansionPx: 0
    // Optional test override for OdometerClock verification (empty = live clock)
    property string clockTestOverride: ""

    signal styleChanged(string styleId)

    function persist() {
        stateFile.writeAdapter();
    }

    function setStyle(styleId, silent) {
        if (!BarRegistry.hasStyle(styleId))
            return false;
        if (stateData.bar_style !== styleId) {
            stateData.bar_style = styleId;
            persist();
            root.styleChanged(styleId);
        }
        if (!silent) {
            const desc = BarRegistry.descriptorFor(styleId);
            ActionReceipt.show("Bar · " + desc.label, "accent");
        }
        return true;
    }

    function toggleStyle() {
        const nextId = BarRegistry.nextStyle(stateData.bar_style);
        setStyle(nextId, false);
        return nextId;
    }

    function setWaycatMode(mode, silent) {
        if (mode !== "reactive" && mode !== "always")
            return false;
        if (stateData.waycat_mode !== mode) {
            stateData.waycat_mode = mode;
            persist();
        }
        if (!silent)
            ActionReceipt.show(mode === "always" ? "Waycat · Always" : "Waycat · Reactive", "info");
        return true;
    }

    function toggleWaycatMode() {
        const next = stateData.waycat_mode === "always" ? "reactive" : "always";
        setWaycatMode(next, false);
        return next;
    }

    function setDnd(enabled, silent) {
        const flag = Boolean(enabled);
        if (stateData.dnd !== flag) {
            stateData.dnd = flag;
            persist();
        }
        if (!silent)
            ActionReceipt.show(flag ? "DND On" : "DND Off", flag ? "warn" : "ok");
        return flag;
    }

    function toggleDnd() {
        return setDnd(!stateData.dnd, false);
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
            property string bar_style: "orbit"
            property string waycat_mode: "reactive"
            property bool dnd: false
        }

        onLoaded: {
            if (!BarRegistry.hasStyle(stateData.bar_style))
                stateData.bar_style = "orbit";
            if (stateData.waycat_mode !== "reactive" && stateData.waycat_mode !== "always")
                stateData.waycat_mode = "reactive";
        }
    }
}
