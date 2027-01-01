import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

PopupWindow {
    id: win

    required property var anchorWindow
    required property var anchorItem
    required property bool shown

    signal closeRequested()

    property int displayYear: (new Date()).getFullYear()
    property int displayMonth: (new Date()).getMonth() // 0..11
    property bool _graceActive: true

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var weekHeaders: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    readonly property var calendarCells: {
        const first = new Date(displayYear, displayMonth, 1);
        const startOffset = (first.getDay() + 6) % 7; // Monday = 0
        const daysInMonth = new Date(displayYear, displayMonth + 1, 0).getDate();
        const prevDays = new Date(displayYear, displayMonth, 0).getDate();
        const now = new Date();
        const cells = [];
        for (let i = 0; i < 42; ++i) {
            let dayNum = 0;
            let inMonth = true;
            let isToday = false;
            if (i < startOffset) {
                dayNum = prevDays - startOffset + i + 1;
                inMonth = false;
            } else if (i < startOffset + daysInMonth) {
                dayNum = i - startOffset + 1;
                isToday = (displayYear === now.getFullYear() && displayMonth === now.getMonth() && dayNum === now.getDate());
            } else {
                dayNum = i - (startOffset + daysInMonth) + 1;
                inMonth = false;
            }
            cells.push({ day: dayNum, inMonth: inMonth, isToday: isToday });
        }
        return cells;
    }

    function stepMonth(delta) {
        let m = displayMonth + delta;
        let y = displayYear;
        if (m < 0) { m = 11; y -= 1; }
        else if (m > 11) { m = 0; y += 1; }
        displayMonth = m;
        displayYear = y;
    }

    anchor.window: anchorWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    implicitWidth: 256
    implicitHeight: 248
    color: "transparent"
    visible: true

    // Hyprland 0.57.2 passive-cleared 400ms grace guard (Pass 3 §ModalController)
    Timer {
        id: graceTimer
        interval: 400
        repeat: false
        running: true
        onTriggered: win._graceActive = false
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [win, win.anchorWindow]
        active: win.shown
        onCleared: {
            if (!win.shown)
                return;
            if (win._graceActive) {
                focusGrab.active = true;
            } else {
                win.closeRequested();
            }
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 16
        color: Theme.withAlpha(Theme.surfaceBase, Theme.blurEnabled ? 0.95 : 1.0)
        border.width: 1
        border.color: Theme.borderSubtle
        focus: true

        Keys.onEscapePressed: win.closeRequested()

        opacity: win.shown ? 1.0 : 0.0
        y: win.shown ? 0 : -6

        Behavior on opacity {
            NumberAnimation {
                duration: win.shown ? Theme.animPop : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: win.shown ? Theme.animPop : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            // Month navigation header
            Row {
                width: parent.width
                height: 24

                Rectangle {
                    width: 24
                    height: 24
                    radius: 8
                    color: prevMa.containsMouse ? Theme.surfaceHover : Theme.surfaceCard
                    Text {
                        anchors.centerIn: parent
                        text: Icons.chevronLeft
                        color: Theme.textPrimary
                        font.family: Theme.fontIcons
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                    MouseArea {
                        id: prevMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.stepMonth(-1)
                    }
                }

                Item {
                    width: parent.width - 48
                    height: 24

                    Text {
                        anchors.centerIn: parent
                        text: win.monthNames[win.displayMonth] + " " + win.displayYear
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const d = new Date();
                            win.displayYear = d.getFullYear();
                            win.displayMonth = d.getMonth();
                        }
                    }
                }

                Rectangle {
                    width: 24
                    height: 24
                    radius: 8
                    color: nextMa.containsMouse ? Theme.surfaceHover : Theme.surfaceCard
                    Text {
                        anchors.centerIn: parent
                        text: Icons.chevronRight
                        color: Theme.textPrimary
                        font.family: Theme.fontIcons
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                    MouseArea {
                        id: nextMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.stepMonth(1)
                    }
                }
            }

            // Weekday header
            Grid {
                columns: 7
                columnSpacing: 4
                width: parent.width

                Repeater {
                    model: win.weekHeaders
                    delegate: Item {
                        required property string modelData
                        width: 29
                        height: 16
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.textMuted
                            font.family: Theme.fontSans
                            font.weight: Font.Medium
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }

            // 6x7 day cells
            Grid {
                columns: 7
                columnSpacing: 4
                rowSpacing: 4
                width: parent.width

                Repeater {
                    model: win.calendarCells
                    delegate: Rectangle {
                        required property var modelData
                        width: 29
                        height: 24
                        radius: 8
                        color: modelData.isToday ? Theme.accentPrimary : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: String(modelData.day)
                            color: modelData.isToday
                                ? Theme.accentOn
                                : (modelData.inMonth ? Theme.textPrimary : Theme.textDisabled)
                            font.family: Theme.fontSans
                            font.weight: modelData.isToday ? Font.DemiBold : Font.Normal
                            font.pixelSize: 11
                            font.features: ({ "tnum": 1 })
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }
        }
    }
}
