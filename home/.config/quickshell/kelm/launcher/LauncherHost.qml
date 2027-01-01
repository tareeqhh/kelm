import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

Scope {
    id: root

    readonly property bool isOpen: ModalController.isLauncherOpen
    readonly property bool loaderActive: popupLoader.active

    Component.onCompleted: {
        ModalController.registerModal("launcher", {
            id: "launcher",
            namespace: "kelm:popup"
        });
    }

    onIsOpenChanged: {
        if (isOpen) {
            teardownTimer.stop();
            ClipboardService.capturePreviousWindow();
            BarState.expansionPx = 360;
            popupLoader.active = true;
        } else {
            BarState.expansionPx = 0;
            ClipboardService.clearPreview();
            if (popupLoader.active)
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

            // Fixed per-host bounds (ZERO full-screen PanelWindow, ZERO animated surface resizing)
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

            anchors {
                top: true
            }
            // Flush below barBottom (5px top margin + 28px bar height = 33px, 0px overlap)
            margins {
                top: 33
            }
            exclusiveZone: 0

            // Locked Pass 3 per-host geometry: 620x384 (Host A 1366x768) / 740x448 (Host B 1920x1080)
            implicitWidth: isCompactHost ? 620 : 740
            implicitHeight: isCompactHost ? 384 : 448

            color: "transparent"
            surfaceFormat.opaque: false

            property bool _shown: false

            Component.onCompleted: {
                Qt.callLater(() => {
                    _shown = root.isOpen;
                    launcherView.activateWithMode(ModalController.launcherMode);
                    focusSettleTimer.restart();
                });
            }

            Connections {
                target: root
                function onIsOpenChanged() {
                    popupWin._shown = root.isOpen;
                    if (root.isOpen) {
                        launcherView.activateWithMode(ModalController.launcherMode);
                        focusSettleTimer.restart();
                    }
                }
            }

            Connections {
                target: ModalController
                function onLauncherModeChangedExternally(newMode) {
                    if (root.isOpen) {
                        launcherView.activateWithMode(newMode);
                        focusSettleTimer.restart();
                    }
                }
            }

            // 50ms focus settle before requesting keyboard focus inside kelm:popup
            Timer {
                id: focusSettleTimer
                interval: 50
                repeat: false
                onTriggered: {
                    if (root.isOpen)
                        launcherView.focusSearch();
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

                LauncherView {
                    id: launcherView
                    anchors.fill: parent
                    anchors.margins: 12
                    isCompactHost: popupWin.isCompactHost
                    initialMode: ModalController.launcherMode
                }
            }
        }
    }
}
