import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

Scope {
    id: root

    readonly property bool isOpen: ModalController.isControlCenterOpen
    readonly property bool loaderActive: popupLoader.active

    Component.onCompleted: {
        ModalController.registerModal("controlCenter", {
            id: "controlCenter",
            namespace: "kelm:popup"
        });
    }

    onIsOpenChanged: {
        if (isOpen) {
            teardownTimer.stop();
            BrightnessService.refresh();
            NightLightService.probe();
            popupLoader.active = true;
        } else if (popupLoader.active) {
            teardownTimer.restart();
        }
    }

    // Strict 185ms LazyLoader teardown grace (> 175ms max exit animation)
    Timer {
        id: teardownTimer
        interval: 185
        repeat: false
        running: false
        onTriggered: {
            if (!root.isOpen)
                popupLoader.active = false;
        }
    }

    // Close cleanly on workspace or monitor change while open
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!root.isOpen || !event)
                return;
            if (event.name === "workspacev2" || event.name === "focusedmonv2") {
                ModalController.close("hypr:" + event.name);
            }
        }
    }

    LazyLoader {
        id: popupLoader
        active: false

        component: PanelWindow {
            id: popupWin

            // Fixed per-layout window bounds (ZERO full-screen PanelWindow, ZERO animated surface resizing)
            WlrLayershell.namespace: "kelm:popup"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            readonly property var targetScreen: {
                const fm = Hyprland.focusedMonitor;
                const screens = Quickshell.screens || [];
                if (fm && screens.length > 0) {
                    for (let i = 0; i < screens.length; ++i) {
                        if (screens[i] && screens[i].name === fm.name)
                            return screens[i];
                    }
                }
                return screens.length > 0 ? screens[0] : null;
            }
            screen: targetScreen

            readonly property bool isCompactHost: screen ? (screen.width <= 1400) : true
            readonly property bool isSingleLayout: ModalController.activeLayout === "single"

            anchors {
                top: true
                right: !isSingleLayout
            }
            margins {
                top: 38
                right: isSingleLayout ? 0 : Math.max(12, Math.round(((screen ? screen.width : 1366) - 520) / 2))
            }
            exclusiveZone: 0

            implicitWidth: isSingleLayout
                ? (isCompactHost ? 760 : 840)
                : (isCompactHost ? 360 : 384)
            implicitHeight: isSingleLayout
                ? (isCompactHost ? 308 : 328)
                : (isCompactHost ? 448 : 480)

            color: "transparent"
            surfaceFormat.opaque: false

            property bool _shown: false

            Component.onCompleted: {
                Qt.callLater(() => {
                    _shown = root.isOpen;
                    focusSettleTimer.restart();
                });
            }

            Connections {
                target: root
                function onIsOpenChanged() {
                    popupWin._shown = root.isOpen;
                    if (root.isOpen)
                        focusSettleTimer.restart();
                }
            }

            // 50ms focus settle before requesting keyboard focus inside kelm:popup
            Timer {
                id: focusSettleTimer
                interval: 50
                repeat: false
                onTriggered: {
                    if (root.isOpen)
                        keyRoot.forceActiveFocus();
                }
            }

            // Single HyprlandFocusGrab instance with 400ms Hyprland 0.57.2 passive-cleared guard
            HyprlandFocusGrab {
                id: focusGrab
                active: root.isOpen
                windows: [popupWin]

                onCleared: {
                    if (ModalController.closing || !root.isOpen)
                        return;
                    const ageMs = Date.now() - ModalController.lastOpenMs;
                    if (ageMs < 400) {
                        rearmTimer.restart();
                        return;
                    }
                    ModalController.close("outside-click");
                }
            }

            Timer {
                id: rearmTimer
                interval: 35
                repeat: false
                onTriggered: {
                    if (root.isOpen && !ModalController.closing) {
                        focusGrab.active = true;
                        focusSettleTimer.restart();
                    }
                }
            }

            // Animated inner chrome container (only inner Item animates; window size stays fixed)
            FocusScope {
                id: keyRoot
                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: event => {
                    event.accepted = true;
                    if (ModalController.controlCenterPage !== "main") {
                        ModalController.setControlCenterPage("main");
                        return;
                    }
                    ModalController.close("escape");
                }

                Rectangle {
                    id: card
                    x: 0
                    y: popupWin._shown ? 0 : -8
                    width: popupWin.implicitWidth
                    height: popupWin.implicitHeight
                    radius: 16
                    clip: true

                    color: Theme.withAlpha(Theme.surfaceBase, Theme.alphaBase)
                    border.width: Theme.outerBorderWidth
                    border.color: Theme.outerBorderColor
                    opacity: popupWin._shown ? 1.0 : 0.0

                    Behavior on y {
                        NumberAnimation {
                            duration: popupWin._shown ? Theme.animPop : Theme.animClose
                            easing.type: popupWin._shown ? Easing.OutQuart : Easing.InQuad
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: popupWin._shown ? Theme.animPop : Theme.animClose
                            easing.type: popupWin._shown ? Easing.OutQuart : Easing.InQuad
                        }
                    }

                    Item {
                        anchors.fill: parent
                        anchors.margins: 12

                        // Main layout view (Orbit Compact Drawer vs Single Wide Dashboard)
                        Loader {
                            anchors.fill: parent
                            active: ModalController.controlCenterPage === "main"
                            visible: active
                            sourceComponent: popupWin.isSingleLayout ? singleComp : orbitComp
                        }

                        // Lazy Subpages (WifiPage, BluetoothPage, SoundPage)
                        Loader {
                            anchors.fill: parent
                            active: ModalController.controlCenterPage === "wifi"
                            visible: active
                            sourceComponent: WifiPage {
                                onBackRequested: ModalController.setControlCenterPage("main")
                            }
                        }

                        Loader {
                            anchors.fill: parent
                            active: ModalController.controlCenterPage === "bluetooth"
                            visible: active
                            sourceComponent: BluetoothPage {
                                onBackRequested: ModalController.setControlCenterPage("main")
                            }
                        }

                        Loader {
                            anchors.fill: parent
                            active: ModalController.controlCenterPage === "sound"
                            visible: active
                            sourceComponent: SoundPage {
                                onBackRequested: ModalController.setControlCenterPage("main")
                            }
                        }
                    }
                }
            }

            Component {
                id: orbitComp
                OrbitControlCenter {
                    onOpenSubpage: page => ModalController.setControlCenterPage(page)
                }
            }

            Component {
                id: singleComp
                SingleDashboard {
                    onOpenSubpage: page => ModalController.setControlCenterPage(page)
                }
            }
        }
    }
}
