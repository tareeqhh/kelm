import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

PanelWindow {
    id: barWin

    WlrLayershell.namespace: "kelm:bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
    }
    margins {
        top: 5
    }
    exclusiveZone: 33

    readonly property bool isCompactHost: barWin.screen ? (barWin.screen.width <= 1400) : true
    readonly property int maxMediaWidth: isCompactHost ? 220 : 280

    // Fixed max resting envelope computed once from screen width (zero surface resize anim)
    implicitWidth: isCompactHost ? 760 : 900
    implicitHeight: 28
    color: "transparent"
    surfaceFormat.opaque: false

    mask: Region {
        item: capsule
    }

    property bool peekOpen: false
    property bool monthOpen: false
    property bool batteryOpen: false
    property bool _peekPopHovered: false
    property bool _batteryPopHovered: false

    readonly property bool anyPopupOpen: peekOpen || monthOpen || batteryOpen

    onAnyPopupOpenChanged: {
        if (anyPopupOpen) {
            const name = monthOpen ? "month" : (batteryOpen ? "battery" : "peek");
            ModalController.notifyBarPopupOpened(name);
        } else {
            ModalController.notifyBarPopupsCleared();
        }
    }

    Connections {
        target: ModalController
        function onBarPopupsCloseRequested() {
            barWin.closeAllPopups();
        }
        function onBarPopupOpenRequested(popupName) {
            barWin.closeAllPopups();
            if (popupName === "month") barWin.monthOpen = true;
            else if (popupName === "battery") barWin.batteryOpen = true;
            else if (popupName === "peek") barWin.peekOpen = true;
        }
    }

    function closeAllPopups() {
        peekOpen = false;
        monthOpen = false;
        batteryOpen = false;
    }

    // Dynamic 3+ workspace dots (up to 8)
    readonly property var workspaceDots: {
        const wsList = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        let maxId = Math.max(3, ShellHooks.activeWorkspaceId);
        const occupied = {};
        for (let i = 0; i < wsList.length; ++i) {
            const w = wsList[i];
            if (w && w.id > 0 && w.id <= 9) {
                occupied[w.id] = true;
                if (w.id > maxId)
                    maxId = w.id;
            }
        }
        maxId = Math.min(8, maxId);
        const out = [];
        for (let id = 1; id <= maxId; ++id) {
            out.push({
                id: id,
                active: id === ShellHooks.activeWorkspaceId,
                occupied: Boolean(occupied[id])
            });
        }
        return out;
    }

    // Waycat state (0% CPU at rest)
    readonly property bool waycatRunning: BarState.waycatMode === "always" || waycatMa.containsMouse || ShellHooks.mediaPlaying
    property int waycatFrameIdx: 0

    Timer {
        interval: 120
        repeat: true
        running: barWin.waycatRunning && barWin.visible
        onTriggered: barWin.waycatFrameIdx = (barWin.waycatFrameIdx + 1) % Icons.waycatRunFrames.length
    }

    Timer {
        id: peekOpenTimer
        interval: 160
        repeat: false
        onTriggered: {
            if (clockMa.containsMouse && !barWin.monthOpen) {
                barWin.batteryOpen = false;
                barWin.peekOpen = true;
            }
        }
    }

    Timer {
        id: peekCloseTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (!clockMa.containsMouse && !barWin._peekPopHovered)
                barWin.peekOpen = false;
        }
    }

    Timer {
        id: batOpenTimer
        interval: 260
        repeat: false
        onTriggered: {
            if (batMa.containsMouse) {
                barWin.peekOpen = false;
                barWin.batteryOpen = true;
            }
        }
    }

    Timer {
        id: batCloseTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (!batMa.containsMouse && !barWin._batteryPopHovered)
                barWin.batteryOpen = false;
        }
    }

    // Unified Dynamic Capsule (only inner Rectangle animates width; PanelWindow stays fixed)
    Rectangle {
        id: capsule
        height: 28
        width: Math.min(barWin.implicitWidth, Math.ceil(contentRow.implicitWidth) + 20)
        x: Math.round((barWin.width - width) / 2)
        y: 0
        radius: 14
        clip: true

        color: Theme.withAlpha(Theme.surfaceBase, Theme.alphaBase)
        border.width: Theme.outerBorderWidth
        border.color: Theme.outerBorderColor

        Behavior on width {
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutQuart }
        }

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: 8
            height: 28

            // 1. Waycat
            Item {
                width: 18
                height: 28
                Text {
                    anchors.centerIn: parent
                    text: barWin.waycatRunning ? Icons.waycatRunFrames[barWin.waycatFrameIdx] : Icons.waycatIdle
                    color: ShellHooks.mediaPlaying ? Theme.accentPrimary : Theme.textPrimary
                    font.family: Theme.fontWaycat
                    font.pixelSize: 15
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: waycatMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton)
                            ShellHooks.mediaTogglePlay();
                        else
                            ShellHooks.openLauncher("apps");
                    }
                    onWheel: wheel => ShellHooks.stepVolume(wheel.angleDelta.y > 0 ? 5 : -5)
                }
            }

            // Separator dot
            Rectangle {
                width: 2; height: 2; radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderDefault
            }

            // 2. Dynamic 3+ Workspace dots (up to 8)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Repeater {
                    model: barWin.workspaceDots
                    delegate: Item {
                        required property var modelData
                        width: modelData.active ? 14 : 6
                        height: 18

                        Behavior on width {
                            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutQuart }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width
                            height: 6
                            radius: 3
                            color: modelData.active
                                ? Theme.accentPrimary
                                : (modelData.occupied ? Theme.textSecondary : Theme.borderDefault)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellHooks.focusWorkspace(modelData.id)
                        }
                    }
                }
            }

            Rectangle {
                width: 2; height: 2; radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderDefault
            }

            // 3. Center Clock + PrivacyDots (swaps inline to ActionReceipt when active)
            Item {
                id: clockSlot
                height: 28
                width: ActionReceipt.active
                    ? Math.max(clockGroup.implicitWidth, receiptPill.implicitWidth)
                    : clockGroup.implicitWidth

                Behavior on width {
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutQuart }
                }

                Row {
                    id: clockGroup
                    anchors.centerIn: parent
                    spacing: 5
                    opacity: ActionReceipt.active ? 0.0 : 1.0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.animClose; easing.type: Easing.OutQuart }
                    }

                    OdometerClock {
                        anchors.verticalCenter: parent.verticalCenter
                        pixelSize: 13
                        dimmed: BarState.dnd
                    }

                    PrivacyDots {
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                ActionReceiptPill {
                    id: receiptPill
                    anchors.centerIn: parent
                    maxWidth: 180
                    visible: opacity > 0.01
                }

                MouseArea {
                    id: clockMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor

                    onEntered: {
                        peekCloseTimer.stop();
                        peekOpenTimer.restart();
                    }
                    onExited: {
                        peekOpenTimer.stop();
                        peekCloseTimer.restart();
                    }
                    onClicked: mouse => {
                        peekOpenTimer.stop();
                        barWin.peekOpen = false;
                        if (mouse.button === Qt.LeftButton) {
                            const next = !barWin.monthOpen;
                            barWin.closeAllPopups();
                            barWin.monthOpen = next;
                        } else if (mouse.button === Qt.MiddleButton) {
                            BarState.toggleDnd();
                        }
                    }
                }
            }

            // 4. Elided MPRIS title strictly when playing (capped 220px@768p / 280px@1080p)
            Rectangle {
                visible: ShellHooks.mediaPlaying && ShellHooks.mediaTitle.length > 0
                width: 2; height: 2; radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderDefault
            }

            Text {
                visible: ShellHooks.mediaPlaying && ShellHooks.mediaTitle.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, barWin.maxMediaWidth)
                text: ShellHooks.mediaTitle
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.textSecondary
                font.family: Theme.fontSans
                font.weight: Font.Medium
                font.pixelSize: 12
                renderType: Text.NativeRendering

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellHooks.mediaTogglePlay()
                }
            }

            Rectangle {
                width: 2; height: 2; radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.borderDefault
            }

            // 5. Status cluster: [Wi-Fi] [Audio] [HorizontalBattery + NN%] (zero SystemTray at rest)
            Row {
                id: statusCluster
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7

                // Wi-Fi
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ShellHooks.networkInfo.connected ? Icons.wifi : Icons.wifiOff
                    color: ShellHooks.networkInfo.connected ? Theme.textPrimary : Theme.textMuted
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                    renderType: Text.NativeRendering

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellHooks.openControlCenter("single")
                    }
                }

                // Audio
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (ShellHooks.muted || ShellHooks.volumePercent === 0)
                            return Icons.volumeX;
                        if (ShellHooks.volumePercent < 45)
                            return Icons.volume1;
                        return Icons.volume2;
                    }
                    color: (ShellHooks.muted || ShellHooks.volumePercent > 100) ? Theme.semanticDanger : Theme.textPrimary
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                    renderType: Text.NativeRendering

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton)
                                ShellHooks.toggleMute();
                            else
                                ShellHooks.openControlCenter("single");
                        }
                        onWheel: wheel => ShellHooks.stepVolume(wheel.angleDelta.y > 0 ? 5 : -5)
                    }
                }

                // Horizontal Battery + NN%
                Item {
                    id: batGroup
                    anchors.verticalCenter: parent.verticalCenter
                    width: batRow.implicitWidth
                    height: 28

                    Row {
                        id: batRow
                        anchors.centerIn: parent
                        spacing: 4

                        HorizontalBattery {
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: ShellHooks.hasBattery ? (ShellHooks.batteryInt + "%") : "AC"
                            color: ShellHooks.batteryColor
                            font.family: Theme.fontSans
                            font.weight: Font.Medium
                            font.pixelSize: 11
                            font.features: ({ "tnum": 1 })
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: batMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            batCloseTimer.stop();
                            batOpenTimer.restart();
                        }
                        onExited: {
                            batOpenTimer.stop();
                            batCloseTimer.restart();
                        }
                        onClicked: {
                            batOpenTimer.stop();
                            barWin.batteryOpen = false;
                            ShellHooks.openControlCenter("single");
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // LAZY POPUPS (185ms teardown grace)
    // =========================================================================
    LazyPopupHost {
        open: barWin.peekOpen
        sourceComponent: CenterHoverPopup {
            anchorWindow: barWin
            anchorItem: clockSlot
            shown: barWin.peekOpen
            showMediaControls: true
            onHoveredChanged: h => {
                barWin._peekPopHovered = h;
                if (h) peekCloseTimer.stop();
                else peekCloseTimer.restart();
            }
            onMonthRequested: {
                barWin.closeAllPopups();
                barWin.monthOpen = true;
            }
        }
    }

    LazyPopupHost {
        open: barWin.monthOpen
        sourceComponent: MonthGridPopup {
            anchorWindow: barWin
            anchorItem: clockSlot
            shown: barWin.monthOpen
            onCloseRequested: barWin.monthOpen = false
        }
    }

    LazyPopupHost {
        open: barWin.batteryOpen
        sourceComponent: BatteryPopup {
            anchorWindow: barWin
            anchorItem: batGroup
            shown: barWin.batteryOpen
            onHoveredChanged: h => {
                barWin._batteryPopHovered = h;
                if (h) batCloseTimer.stop();
                else batCloseTimer.restart();
            }
        }
    }
}
