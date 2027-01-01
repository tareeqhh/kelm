import QtQuick
import ".."

Item {
    id: root

    required property var descriptor
    property bool selected: false
    property bool activeStyle: false

    implicitWidth: 168
    implicitHeight: 68

    readonly property var schematic: (descriptor && descriptor.schematic) ? descriptor.schematic : ({})
    readonly property var segments: (schematic && Array.isArray(schematic.segments)) ? schematic.segments : []
    readonly property real gapRatio: (schematic && typeof schematic.gap === "number") ? schematic.gap : 0.02

    // Mini obsidian display canvas (pure QML Rectangles, zero screenshots/capture)
    Rectangle {
        id: frame
        anchors.fill: parent
        radius: 10
        color: Theme.surfaceVoid
        border.width: 1
        border.color: root.selected
            ? Theme.accentPrimary
            : (root.activeStyle ? Theme.borderStrong : Theme.borderSubtle)

        // Subtle wallpaper horizon hint inside miniature screen
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 5
            height: Math.round(parent.height * 0.42)
            radius: 6
            color: Theme.surfaceBase
        }

        // Dynamic schematic bar row anchored at top-center
        Row {
            id: segRow
            anchors.top: parent.top
            anchors.topMargin: 7
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.max(2, Math.round(frame.width * root.gapRatio))

            Repeater {
                model: root.segments

                delegate: Rectangle {
                    required property var modelData
                    readonly property real wRatio: Number(modelData.w) || 0.12
                    readonly property real hRatio: Number(modelData.h) || 0.85
                    readonly property real rRatio: Number(modelData.radius) || 1.0
                    readonly property bool isCenter: String(modelData.role || "").indexOf("center") !== -1
                        || String(modelData.role || "").indexOf("capsule") !== -1

                    width: Math.max(10, Math.round((frame.width - 16) * wRatio))
                    height: Math.max(8, Math.round(11 * hRatio))
                    radius: Math.round((height / 2) * rRatio)
                    color: root.selected
                        ? (isCenter ? Theme.accentPrimary : Theme.withAlpha(Theme.accentPrimary, 0.72))
                        : (root.activeStyle ? Theme.accentPrimary : Theme.surfaceHover)
                    border.width: root.selected || root.activeStyle ? 0 : 1
                    border.color: Theme.borderDefault
                }
            }
        }

        // Ghost tiled window panes inside preview
        Row {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            height: 26
            spacing: 5

            Rectangle {
                width: Math.round((parent.width - 5) * 0.58)
                height: parent.height
                radius: 3
                color: Theme.surfaceCard
                border.width: 1
                border.color: root.selected ? Theme.withAlpha(Theme.accentPrimary, 0.45) : Theme.borderSubtle
            }
            Rectangle {
                width: Math.round((parent.width - 5) * 0.42)
                height: parent.height
                radius: 3
                color: Theme.surfaceCard
                border.width: 1
                border.color: Theme.borderSubtle
            }
        }
    }
}
