pragma Singleton

import QtQuick
import Quickshell
import ".."

Singleton {
    id: root

    // Single active modal owner across Chat 3 bar popups, Chat 4 Control Center,
    // and future Chat 5 Launcher / Chat 6 Accent Carousel / Chat 7 PowerView & NotifHistory.
    property string activeModal: ""          // "" | "controlCenter" | "launcher" | "accentCarousel" | "power" | "notifHistory"
    property string activeLayout: "orbit"    // "orbit" | "single"
    property string controlCenterPage: "main" // "main" | "wifi" | "bluetooth" | "sound"
    property string activeBarPopup: ""       // "" | "waycatStats" | "centerHover" | "month" | "musicCard" | "battery" | "peek"
    property bool closing: false
    property double lastOpenMs: 0
    property var _registeredModals: ({})

    readonly property bool isControlCenterOpen: activeModal === "controlCenter"
    readonly property bool anyModalOpen: activeModal.length > 0
    readonly property bool anySurfaceOpen: activeModal.length > 0 || activeBarPopup.length > 0

    // Mutual-exclusion signals for bar popups & registered modals
    signal barPopupsCloseRequested()
    signal barPopupOpenRequested(string popupName)
    signal modalOpened(string modalId, string context)
    signal modalClosed(string modalId, string reason)

    // Registration hook for Chat 5 / 6 / 7 modal hosts
    function registerModal(modalId, descriptor) {
        if (!modalId || modalId.length === 0)
            return;
        const copy = Object.assign({}, _registeredModals);
        copy[modalId] = descriptor || { id: modalId };
        _registeredModals = copy;
    }

    function open(modalId, opts) {
        if (!modalId || modalId.length === 0)
            return false;

        // Always dismiss any Chat 3 bar popup first (strict single active popup/modal)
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
        }

        closing = false;
        lastOpenMs = Date.now();
        activeModal = modalId;
        modalOpened(modalId, activeLayout);
        return true;
    }

    function close(reason) {
        if (activeModal.length === 0)
            return false;
        const prev = activeModal;
        closing = true;
        activeModal = "";
        controlCenterPage = "main";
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

    // Called by OrbitBar / SingleBar when any bar popup opens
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
            active_bar_popup: activeBarPopup,
            registered: Object.keys(_registeredModals)
        });
    }
}
