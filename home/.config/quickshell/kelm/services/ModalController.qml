pragma Singleton

import QtQuick
import Quickshell
import ".."

Singleton {
    id: root

    // Single active modal owner across bar popups, Control Center, Launcher,
    // and future Accent Carousel / PowerView / NotifHistory.
    property string activeModal: ""           // "" | "controlCenter" | "launcher" | "accentCarousel" | "power" | "notifHistory"
    property string activeLayout: "orbit"     // "orbit" | "single"
    property string controlCenterPage: "main" // "main" | "wifi" | "bluetooth" | "sound"
    property string launcherMode: "apps"      // "apps" | "kelm" | "bar" | "cat" | "cursor" | "theme" | "clip" | "walls" | "files" | "windows" | "run" | "web" | "symbols" | "actions"
    property string activeBarPopup: ""        // "" | "waycatStats" | "centerHover" | "month" | "musicCard" | "battery" | "peek"
    property bool closing: false
    property double lastOpenMs: 0
    property var _registeredModals: ({})

    readonly property bool isControlCenterOpen: activeModal === "controlCenter"
    readonly property bool isLauncherOpen: activeModal === "launcher"
    readonly property bool anyModalOpen: activeModal.length > 0
    readonly property bool anySurfaceOpen: activeModal.length > 0 || activeBarPopup.length > 0

    signal barPopupsCloseRequested()
    signal barPopupOpenRequested(string popupName)
    signal modalOpened(string modalId, string context)
    signal modalClosed(string modalId, string reason)
    signal launcherModeChangedExternally(string mode)

    function registerModal(modalId, descriptor) {
        if (!modalId || modalId.length === 0)
            return;
        const copy = Object.assign({}, _registeredModals);
        copy[modalId] = descriptor || { id: modalId };
        _registeredModals = copy;
    }

    function _normalizeLauncherMode(modeHint) {
        const m = String(modeHint || "apps").toLowerCase().trim();
        const valid = [
            "apps", "kelm", "bar", "cat", "cursor", "theme", "clip",
            "walls", "files", "windows", "run", "web", "symbols", "actions"
        ];
        return valid.indexOf(m) !== -1 ? m : "apps";
    }

    function open(modalId, opts) {
        if (!modalId || modalId.length === 0)
            return false;

        // Always dismiss any bar popup first (strict single active popup/modal)
        if (activeBarPopup.length > 0) {
            activeBarPopup = "";
        }
        barPopupsCloseRequested();

        // Dismiss any different active shell modal before opening the next one
        if (activeModal.length > 0 && activeModal !== modalId) {
            const prev = activeModal;
            closing = true;
            activeModal = "";
            closing = false;
            modalClosed(prev, "replaced:" + modalId);
        }

        if (modalId === "controlCenter") {
            const hint = (opts && opts.layout) ? String(opts.layout) : BarState.barStyle;
            activeLayout = (hint === "single") ? "single" : "orbit";
            controlCenterPage = (opts && opts.page) ? String(opts.page) : "main";
        } else if (modalId === "launcher") {
            launcherMode = _normalizeLauncherMode(opts && opts.mode ? opts.mode : "apps");
        }

        closing = false;
        lastOpenMs = Date.now();
        activeModal = modalId;
        modalOpened(modalId, modalId === "launcher" ? launcherMode : activeLayout);
        return true;
    }

    function close(reason) {
        if (activeModal.length === 0)
            return false;
        const prev = activeModal;
        closing = true;
        activeModal = "";
        controlCenterPage = "main";
        launcherMode = "apps";
        closing = false;
        modalClosed(prev, reason || "explicit");
        return true;
    }

    function toggle(modalId, opts) {
        if (activeModal === modalId) {
            close("toggle");
            return false;
        }
        return open(modalId, opts);
    }

    function toggleControlCenter(layoutHint) {
        return toggle("controlCenter", { layout: layoutHint || BarState.barStyle, page: "main" });
    }

    function openControlCenter(layoutHint, pageName) {
        return open("controlCenter", { layout: layoutHint || BarState.barStyle, page: pageName || "main" });
    }

    function setControlCenterPage(pageName) {
        const valid = (pageName === "wifi" || pageName === "bluetooth" || pageName === "sound") ? pageName : "main";
        if (activeModal !== "controlCenter") {
            openControlCenter(BarState.barStyle, valid);
            return valid;
        }
        controlCenterPage = valid;
        return valid;
    }

    function openLauncher(modeHint) {
        const targetMode = _normalizeLauncherMode(modeHint);
        if (activeModal === "launcher") {
            if (launcherMode !== targetMode) {
                launcherMode = targetMode;
                launcherModeChangedExternally(targetMode);
            }
            return true;
        }
        return open("launcher", { mode: targetMode });
    }

    function toggleLauncher(modeHint) {
        const targetMode = _normalizeLauncherMode(modeHint);
        if (activeModal === "launcher") {
            if (launcherMode === targetMode) {
                close("toggle");
                return false;
            }
            // Direct mode switch without double-press close/reopen glitch
            launcherMode = targetMode;
            launcherModeChangedExternally(targetMode);
            return true;
        }
        return open("launcher", { mode: targetMode });
    }

    function setLauncherMode(modeHint) {
        const targetMode = _normalizeLauncherMode(modeHint);
        launcherMode = targetMode;
        return targetMode;
    }

    function notifyBarPopupOpened(popupName) {
        activeBarPopup = String(popupName || "bar");
        if (activeModal.length > 0) {
            close("bar-popup:" + activeBarPopup);
        }
    }

    function notifyBarPopupsCleared() {
        activeBarPopup = "";
    }

    function requestBarPopup(popupName) {
        const name = String(popupName || "");
        if (name.length === 0) {
            barPopupsCloseRequested();
            activeBarPopup = "";
            return;
        }
        if (activeModal.length > 0)
            close("bar-popup:" + name);
        barPopupOpenRequested(name);
    }

    function statusJson() {
        return JSON.stringify({
            active_modal: activeModal,
            active_layout: activeLayout,
            cc_page: controlCenterPage,
            launcher_mode: launcherMode,
            active_bar_popup: activeBarPopup,
            registered: Object.keys(_registeredModals)
        });
    }
}
