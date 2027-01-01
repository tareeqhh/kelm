import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

PopupWindow {
    id: win

    required property var anchorWindow
    required property var anchorItem
    required property bool shown
    property bool showMediaControls: false

    signal hoveredChanged(bool isHovered)
    signal monthRequested()

    readonly property bool hasTray: SystemTray.items && SystemTray.items.values.length > 0
    readonly property bool hasMedia: showMediaControls && ShellHooks.activePlayer !== null

    anchor.window: anchorWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    // Fixed bounds per state; never animate PopupWindow dimensions
    implicitWidth: 224
    implicitHeight: (hasTray ? 122 : 94) + (hasMedia ? 42 : 0)
    color: "transparent"
    visible: true

    HoverHandler {
        id: popHover
        onHoveredChanged: win.hoveredChanged(hovered)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 16
        color: Theme.withAlpha(Theme.surfaceBase, Theme.blurEnabled ? 0.94 : 1.0)
        border.width: 1
        border.color: Theme.borderSubtle

        opacity: win.shown ? 1.0 : 0.0
        y: win.shown ? 0 : -6

        Behavior on opacity {
            NumberAnimation {
                duration: win.shown ? Theme.animFast : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: win.shown ? Theme.animFast : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            // Header row: Desktop N badge + calendar button
            Row {
                width: parent.width
                height: 20

                Rectangle {
                    height: 20
                    width: wsLabel.implicitWidth + 12
                    radius: 10
                    color: Theme.surfaceCard

                    Text {
                        id: wsLabel
                        anchors.centerIn: parent
                        text: "Desktop " + ShellHooks.activeWorkspaceId
                        color: Theme.textSecondary
                        font.family: Theme.fontSans
                        font.weight: Font.Medium
                        font.pixelSize: 11
                        font.features: ({ "tnum": 1 })
                        renderType: Text.NativeRendering
                    }
                }

                Item { width: parent.width - wsLabel.implicitWidth - 36; height: 1 }

                Rectangle {
                    width: 22
                    height: 20
                    radius: 8
                    color: calMa.containsMouse ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: Icons.calendar
                        color: Theme.textSecondary
                        font.family: Theme.fontIcons
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: calMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.monthRequested()
                    }
                }
            }

            // 5-day WeekStrip
            WeekStrip {
                anchors.horizontalCenter: parent.horizontalCenter
                today: new Date()
            }

            // Active SystemTray icons (zero tray icons at rest on bar)
            Row {
                visible: win.hasTray
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                height: 22

                Repeater {
                    model: SystemTray.items

                    delegate: Rectangle {
                        required property var modelData
                        width: 22
                        height: 22
                        radius: 7
                        color: trayMa.containsMouse ? Theme.surfaceHover : Theme.surfaceCard

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 14
                            source: modelData.icon
                            asynchronous: true
                        }

                        MouseArea {
                            id: trayMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton)
                                    modelData.activate();
                                else if (mouse.button === Qt.MiddleButton)
                                    modelData.secondaryActivate();
                                else if (mouse.button === Qt.RightButton && modelData.hasMenu && modelData.menu)
                                    modelData.display(win, Math.round(x), Math.round(y + height));
                            }
                        }
                    }
                }
            }

            // Compact media controls (single bar hover peek)
            Rectangle {
                visible: win.hasMedia
                width: parent.width
                height: 34
                radius: 10
                color: Theme.surfaceCard

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 78
                        text: ShellHooks.mediaTitle || "Media"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textPrimary
                        font.family: Theme.fontSans
                        font.weight: Font.Medium
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }

                    Repeater {
                        model: [
                            { glyph: Icons.skipBack, act: "prev" },
                            { glyph: ShellHooks.mediaPlaying ? Icons.pause : Icons.play, act: "toggle" },
                            { glyph: Icons.skipForward, act: "next" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: 20
                            height: 20
                            radius: 6
                            anchors.verticalCenter: parent.verticalCenter
                            color: mBtnMa.containsMouse ? Theme.surfaceHover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                color: Theme.textPrimary
                                font.family: Theme.fontIcons
                                font.pixelSize: 11
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: mBtnMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.act === "prev") ShellHooks.mediaPrev();
                                    else if (modelData.act === "next") ShellHooks.mediaNext();
                                    else ShellHooks.mediaTogglePlay();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
