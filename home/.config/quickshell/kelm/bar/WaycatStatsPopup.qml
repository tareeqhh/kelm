import QtQuick
import Quickshell
import ".."

PopupWindow {
    id: win

    required property var anchorWindow
    required property var anchorItem
    required property bool shown

    signal hoveredChanged(bool isHovered)

    Component.onCompleted: SysStats.acquire()
    Component.onDestruction: SysStats.release()

    anchor.window: anchorWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    implicitWidth: 184
    implicitHeight: 98
    color: "transparent"
    visible: true

    HoverHandler {
        onHoveredChanged: win.hoveredChanged(hovered)
    }

    Rectangle {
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
            anchors.margins: 12
            spacing: 7

            Row {
                width: parent.width
                spacing: 6
                Text {
                    text: Icons.cpu
                    color: Theme.textMuted
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: "CPU"
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    width: 44
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: SysStats.cpuPercent + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.Medium
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 68
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
            }

            Row {
                width: parent.width
                spacing: 6
                Text {
                    text: Icons.memory
                    color: Theme.textMuted
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: "RAM"
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    width: 44
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: SysStats.ramText
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.Medium
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 68
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
            }

            Row {
                width: parent.width
                spacing: 6
                Text {
                    text: Icons.monitor
                    color: Theme.textMuted
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: "GPU"
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    width: 44
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
                Text {
                    text: SysStats.gpuText
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.Medium
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - 68
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
