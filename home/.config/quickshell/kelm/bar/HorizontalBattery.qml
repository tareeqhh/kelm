import QtQuick
import ".."

Item {
    id: root

    property real percent: ShellHooks.batteryPercent
    property bool charging: ShellHooks.batteryCharging
    property bool full: ShellHooks.batteryFull
    property bool plugged: ShellHooks.batteryPlugged
    property color strokeColor: ShellHooks.batteryColor
    property int bodyWidth: 22
    property int bodyHeight: 11

    readonly property real clampedPercent: Math.max(0.0, Math.min(1.0, percent))
    readonly property bool animateShimmer: charging && !full && visible

    implicitWidth: bodyWidth + 3
    implicitHeight: bodyHeight

    // Battery body shell (1px stroke)
    Rectangle {
        id: shell
        x: 0
        y: 0
        width: root.bodyWidth
        height: root.bodyHeight
        radius: 3
        color: "transparent"
        border.width: 1
        border.color: root.strokeColor

        // Proportional inner fill
        Rectangle {
            id: fillBar
            x: 2
            y: 2
            height: shell.height - 4
            width: Math.max(root.clampedPercent > 0 ? 2 : 0, Math.round((shell.width - 4) * root.clampedPercent))
            radius: 1.5
            color: root.strokeColor
            clip: true

            Behavior on width {
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            // macOS-style Liquid Shimmer Sweep strictly gated to charging && !full && visible
            Rectangle {
                id: shimmerBand
                visible: root.animateShimmer
                width: 9
                height: parent.height + 4
                y: -2
                rotation: 18
                x: -12
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.55) }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                SequentialAnimation on x {
                    running: root.animateShimmer
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: -12
                        to: shell.width + 6
                        duration: 1500
                        easing.type: Easing.InOutCubic
                    }
                    PauseAnimation { duration: 700 }
                }
            }
        }

        // Centered bolt/plug glyph while charging/plugged
        Text {
            visible: root.plugged
            anchors.centerIn: parent
            text: root.charging ? Icons.zap : Icons.plug
            color: Theme.surfaceVoid
            font.family: Theme.fontIcons
            font.pixelSize: 8
            renderType: Text.NativeRendering
        }
    }

    // Positive terminal nub
    Rectangle {
        x: root.bodyWidth + 1
        y: Math.round((root.bodyHeight - 5) / 2)
        width: 2
        height: 5
        radius: 1
        color: root.strokeColor
    }
}
