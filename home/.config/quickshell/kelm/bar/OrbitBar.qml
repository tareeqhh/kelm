import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

PanelWindow {
    id: barWin

    // Locked Pass 2 §2.1 envelope: single centered PanelWindow (zero full-screen PanelWindow, zero resize anim)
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

    implicitWidth: 520
    implicitHeight: 28
    color: "transparent"
    surfaceFormat.opaque: false

    // Region mask strictly covers only the 3 active modules
    mask: Region {
        Region { item: leftCircle }
        Region { item: centerPill }
        Region { item: rightCircle }
    }

    // --- Interactive state ---
    property bool wsMorphActive: false
    property bool _wsInitialized: false
    property int _lastWsId: -1

    property bool centerHoverOpen: false
    property bool monthOpen: false
    property bool waycatStatsOpen: false
    property bool musicCardOpen: false
    property bool batteryOpen: false

    property bool _centerPopHovered: false
    property bool _waycatPopHovered: false
    property bool _batteryPopHovered: false

    readonly property bool anyPopupOpen: centerHoverOpen || monthOpen || waycatStatsOpen || musicCardOpen || batteryOpen

    onAnyPopupOpenChanged: {
        if (anyPopupOpen) {
            const name = monthOpen ? "month" : (musicCardOpen ? "musicCard" : (waycatStatsOpen ? "waycatStats" : (batteryOpen ? "battery" : "centerHover")));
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
            else if (popupName === "musicCard") barWin.musicCardOpen = true;
            else if (popupName === "waycatStats") barWin.waycatStatsOpen = true;
            else if (popupName === "battery") barWin.batteryOpen = true;
            else if (popupName === "centerHover") barWin.centerHoverOpen = true;
        }
    }

    function closeAllPopups() {
        centerHoverOpen = false;
        monthOpen = false;
        waycatStatsOpen = false;
        musicCardOpen = false;
        batteryOpen = false;
    }

    // Workspace Switch Morph (orbit only: 120ms swap to animated dots for 1.25s, then back to HH:MM)
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const ws = Hyprland.focusedWorkspace;
            const id = ws ? ws.id : -1;
            if (!barWin._wsInitialized) {
                barWin._wsInitialized = true;
                barWin._lastWsId = id;
                return;
            }
            if (id > 0 && id !== barWin._lastWsId) {
                barWin._lastWsId = id;
                barWin.wsMorphActive = true;
                wsMorphTimer.restart();
            }
        }
    }

    Timer {
        id: wsMorphTimer
        interval: 1250
        repeat: false
        running: false
        onTriggered: barWin.wsMorphActive = false
    }

    // Workspace dot list (only populated/visible during morph, 0 dots at rest)
    readonly property var morphWorkspaces: {
        if (!wsMorphActive)
            return [];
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
        const arr = [];
        for (let id = 1; id <= maxId; ++id) {
            arr.push({
                id: id,
                active: id === ShellHooks.activeWorkspaceId,
                occupied: Boolean(occupied[id])
            });
        }
        return arr;
    }

    // Center pill dynamic inner width (only inner Rectangle animates; PanelWindow stays fixed 520x28)
    readonly property int desiredCenterWidth: {
        if (ActionReceipt.active)
            return Math.max(82, Math.min(240, receiptView.implicitWidth + 24));
        if (wsMorphActive)
            return Math.max(82, morphWorkspaces.length * 14 + 24);
        const base = Math.ceil(clockItem.implicitWidth) + (privacyDots.active ? (privacyDots.width + 6) : 0) + 22;
        return Math.max(66, base);
    }

    // External expansion (e.g., Accent Carousel / Launcher morph) clamped safely inside 520px envelope
    readonly property int effectiveHalfSpread: {
        const baseHalf = Math.ceil(centerPill.width / 2) + 8;
        const extHalf = BarState.expansionPx > 0 ? Math.round(BarState.expansionPx / 2) + 8 : 0;
        return Math.min(230, Math.max(baseHalf, extHalf));
    }

    // =========================================================================
    // 1. LEFT CIRCLE (28x28) — Waycat
    // =========================================================================
    readonly property bool waycatRunning: BarState.waycatMode === "always" || leftMa.containsMouse || ShellHooks.mediaPlaying
    property int waycatFrameIdx: 0

    Timer {
        id: waycatTimer
        interval: 120
        repeat: true
        running: barWin.waycatRunning && barWin.visible
        onTriggered: barWin.waycatFrameIdx = (barWin.waycatFrameIdx + 1) % Icons.waycatRunFrames.length
    }

    Timer {
        id: waycatHoverOpenTimer
        interval: 260
        repeat: false
        onTriggered: {
            if (leftMa.containsMouse && !barWin.musicCardOpen) {
                barWin.centerHoverOpen = false;
                barWin.batteryOpen = false;
                barWin.waycatStatsOpen = true;
            }
        }
    }

    Timer {
        id: waycatHoverCloseTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (!leftMa.containsMouse && !barWin._waycatPopHovered)
                barWin.waycatStatsOpen = false;
        }
    }

    Rectangle {
        id: leftCircle
        width: 28
        height: 28
        radius: 14
        y: 0
        x: Math.round((barWin.width / 2) - barWin.effectiveHalfSpread - width)

        color: leftMa.containsMouse
            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
            : Theme.withAlpha(Theme.surfaceBase, Theme.alphaBase)
        border.width: Theme.outerBorderWidth
        border.color: Theme.outerBorderColor

        Behavior on x {
            NumberAnimation { duration: Theme.animMove; easing.type: Easing.InOutCubic }
        }

        Text {
            anchors.centerIn: parent
            text: barWin.waycatRunning ? Icons.waycatRunFrames[barWin.waycatFrameIdx] : Icons.waycatIdle
            color: ShellHooks.mediaPlaying ? Theme.accentPrimary : Theme.textPrimary
            font.family: Theme.fontWaycat
            font.pixelSize: 16
            renderType: Text.NativeRendering
        }

        MouseArea {
            id: leftMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                waycatHoverCloseTimer.stop();
                waycatHoverOpenTimer.restart();
            }
            onExited: {
                waycatHoverOpenTimer.stop();
                waycatHoverCloseTimer.restart();
            }
            onClicked: mouse => {
                waycatHoverOpenTimer.stop();
                barWin.waycatStatsOpen = false;
                if (mouse.button === Qt.LeftButton) {
                    const next = !barWin.musicCardOpen;
                    barWin.closeAllPopups();
                    barWin.musicCardOpen = next;
                } else if (mouse.button === Qt.MiddleButton) {
                    ShellHooks.mediaTogglePlay();
                } else if (mouse.button === Qt.RightButton) {
                    barWin.closeAllPopups();
                    ShellHooks.openLauncher("apps");
                }
            }
            onWheel: wheel => {
                ShellHooks.stepVolume(wheel.angleDelta.y > 0 ? 5 : -5);
            }
        }
    }

    // =========================================================================
    // 2. CENTER PILL (height: 28) — Clock + PrivacyDots / WS Morph / ActionReceipt
    // =========================================================================
    Timer {
        id: centerHoverOpenTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (centerMa.containsMouse && !barWin.monthOpen) {
                barWin.waycatStatsOpen = false;
                barWin.batteryOpen = false;
                barWin.centerHoverOpen = true;
            }
        }
    }

    Timer {
        id: centerHoverCloseTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (!centerMa.containsMouse && !barWin._centerPopHovered)
                barWin.centerHoverOpen = false;
        }
    }

    Rectangle {
        id: centerPill
        height: 28
        width: barWin.desiredCenterWidth
        radius: 14
        y: 0
        x: Math.round((barWin.width - width) / 2)
        clip: true

        color: centerMa.containsMouse
            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
            : Theme.withAlpha(Theme.surfaceBase, Theme.alphaBase)
        border.width: Theme.outerBorderWidth
        border.color: Theme.outerBorderColor

        Behavior on width {
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutQuart }
        }

        // State A: Resting Clock + PipeWire PrivacyDots
        Row {
            id: clockGroup
            anchors.centerIn: parent
            spacing: 5
            visible: opacity > 0.01
            opacity: (!ActionReceipt.active && !barWin.wsMorphActive) ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation { duration: Theme.animClose; easing.type: Easing.OutQuart }
            }

            OdometerClock {
                id: clockItem
                anchors.verticalCenter: parent.verticalCenter
                pixelSize: 13
                dimmed: BarState.dnd
            }

            PrivacyDots {
                id: privacyDots
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // State B: Transient Workspace Switch Dots (orbit only, 0 dots at rest)
        Row {
            id: wsMorphRow
            anchors.centerIn: parent
            spacing: 6
            visible: opacity > 0.01
            opacity: (!ActionReceipt.active && barWin.wsMorphActive) ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation { duration: Theme.animClose; easing.type: Easing.OutQuart }
            }

            Repeater {
                model: barWin.morphWorkspaces
                delegate: Rectangle {
                    required property var modelData
                    width: modelData.active ? 14 : 6
                    height: 6
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData.active
                        ? Theme.accentPrimary
                        : (modelData.occupied ? Theme.textSecondary : Theme.borderDefault)

                    Behavior on width {
                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutQuart }
                    }
                }
            }
        }

        // State C: ActionReceipt inline pill (highest priority, 1.2s auto-dismiss)
        ActionReceiptPill {
            id: receiptView
            anchors.centerIn: parent
            maxWidth: 216
            visible: opacity > 0.01
        }

        MouseArea {
            id: centerMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                centerHoverCloseTimer.stop();
                centerHoverOpenTimer.restart();
            }
            onExited: {
                centerHoverOpenTimer.stop();
                centerHoverCloseTimer.restart();
            }
            onClicked: mouse => {
                centerHoverOpenTimer.stop();
                barWin.centerHoverOpen = false;
                if (mouse.button === Qt.LeftButton) {
                    const next = !barWin.monthOpen;
                    barWin.closeAllPopups();
                    barWin.monthOpen = next;
                } else if (mouse.button === Qt.MiddleButton) {
                    BarState.toggleDnd();
                } else if (mouse.button === Qt.RightButton) {
                    barWin.closeAllPopups();
                    ShellHooks.openNotificationHistory();
                }
            }
        }
    }

    // =========================================================================
    // 3. RIGHT CIRCLE (28x28) — Wi-Fi glyph inside QtQuick.Shapes CurveRenderer Battery Ring
    // =========================================================================
    Timer {
        id: batteryHoverOpenTimer
        interval: 260
        repeat: false
        onTriggered: {
            if (rightMa.containsMouse) {
                barWin.centerHoverOpen = false;
                barWin.waycatStatsOpen = false;
                barWin.batteryOpen = true;
            }
        }
    }

    Timer {
        id: batteryHoverCloseTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (!rightMa.containsMouse && !barWin._batteryPopHovered)
                barWin.batteryOpen = false;
        }
    }

    readonly property bool ringPulseActive: ShellHooks.batteryCharging && !ShellHooks.batteryFull && barWin.visible

    Rectangle {
        id: rightCircle
        width: 28
        height: 28
        radius: 14
        y: 0
        x: Math.round((barWin.width / 2) + barWin.effectiveHalfSpread)

        color: rightMa.containsMouse
            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
            : Theme.withAlpha(Theme.surfaceBase, Theme.alphaBase)
        border.width: Theme.outerBorderWidth
        border.color: Theme.outerBorderColor

        Behavior on x {
            NumberAnimation { duration: Theme.animMove; easing.type: Easing.InOutCubic }
        }

        // Circular 2px battery ring via QtQuick.Shapes CurveRenderer (pure vector Shape)
        Shape {
            id: batteryRing
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: 1.0

            SequentialAnimation on opacity {
                running: barWin.ringPulseActive
                loops: Animation.Infinite
                NumberAnimation { to: 0.55; duration: 950; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;  duration: 950; easing.type: Easing.InOutSine }
                onStopped: batteryRing.opacity = 1.0
            }

            // Subtle track
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.borderSubtle
                strokeWidth: 2
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: 14
                    centerY: 14
                    radiusX: 11.5
                    radiusY: 11.5
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            // Active battery arc
            ShapePath {
                fillColor: "transparent"
                strokeColor: ShellHooks.batteryColor
                strokeWidth: 2
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: 14
                    centerY: 14
                    radiusX: 11.5
                    radiusY: 11.5
                    startAngle: -90
                    sweepAngle: Math.max(6, Math.round(360 * ShellHooks.batteryPercent))
                }
            }
        }

        // Centered Wi-Fi glyph
        Text {
            anchors.centerIn: parent
            text: ShellHooks.networkInfo.connected ? Icons.wifi : Icons.wifiOff
            color: ShellHooks.networkInfo.connected ? Theme.textPrimary : Theme.textMuted
            font.family: Theme.fontIcons
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }

        MouseArea {
            id: rightMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                batteryHoverCloseTimer.stop();
                batteryHoverOpenTimer.restart();
            }
            onExited: {
                batteryHoverOpenTimer.stop();
                batteryHoverCloseTimer.restart();
            }
            onClicked: mouse => {
                batteryHoverOpenTimer.stop();
                barWin.batteryOpen = false;
                if (mouse.button === Qt.LeftButton) {
                    barWin.closeAllPopups();
                    ShellHooks.openControlCenter("orbit");
                } else if (mouse.button === Qt.MiddleButton) {
                    ShellHooks.toggleMute();
                } else if (mouse.button === Qt.RightButton) {
                    barWin.closeAllPopups();
                    ShellHooks.openNotificationHistory();
                }
            }
            onWheel: wheel => {
                ShellHooks.stepVolume(wheel.angleDelta.y > 0 ? 5 : -5);
            }
        }
    }

    // =========================================================================
    // LAZY POPUPS (185ms teardown grace, 0 active trees at rest)
    // =========================================================================
    LazyPopupHost {
        open: barWin.centerHoverOpen
        sourceComponent: CenterHoverPopup {
            anchorWindow: barWin
            anchorItem: centerPill
            shown: barWin.centerHoverOpen
            showMediaControls: false
            onHoveredChanged: h => {
                barWin._centerPopHovered = h;
                if (h) centerHoverCloseTimer.stop();
                else centerHoverCloseTimer.restart();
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
            anchorItem: centerPill
            shown: barWin.monthOpen
            onCloseRequested: barWin.monthOpen = false
        }
    }

    LazyPopupHost {
        open: barWin.waycatStatsOpen
        sourceComponent: WaycatStatsPopup {
            anchorWindow: barWin
            anchorItem: leftCircle
            shown: barWin.waycatStatsOpen
            onHoveredChanged: h => {
                barWin._waycatPopHovered = h;
                if (h) waycatHoverCloseTimer.stop();
                else waycatHoverCloseTimer.restart();
            }
        }
    }

    LazyPopupHost {
        open: barWin.musicCardOpen
        sourceComponent: MusicCardPopup {
            anchorWindow: barWin
            anchorItem: leftCircle
            shown: barWin.musicCardOpen
            compact768: barWin.screen ? (barWin.screen.width <= 1400) : true
            onCloseRequested: barWin.musicCardOpen = false
        }
    }

    LazyPopupHost {
        open: barWin.batteryOpen
        sourceComponent: BatteryPopup {
            anchorWindow: barWin
            anchorItem: rightCircle
            shown: barWin.batteryOpen
            onHoveredChanged: h => {
                barWin._batteryPopHovered = h;
                if (h) batteryHoverCloseTimer.stop();
                else batteryHoverCloseTimer.restart();
            }
        }
    }
}
