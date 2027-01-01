import QtQuick
import ".."

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string valueText: ""
    property real value: 0.5        // normalized [0..maxValue]
    property real minValue: 0.0
    property real maxValue: 1.0
    property real stepSize: 0.05
    property bool muted: false
    property bool warning: false    // e.g., audio overboost > 100%
    property bool enabledControl: true
    property bool showChevron: false
    property bool chevronOpen: false

    signal moved(real newValue)
    signal iconClicked()
    signal chevronClicked()

    implicitHeight: 34
    radius: 10
    clip: true
    color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

    readonly property real fraction: {
        const span = Math.max(0.0001, maxValue - minValue);
        return Math.max(0.0, Math.min(1.0, (value - minValue) / span));
    }

    readonly property color activeFillColor: {
        if (!enabledControl)
            return Theme.surfaceHover;
        if (muted || warning)
            return Theme.semanticDanger;
        return Theme.accentPrimary;
    }

    // Proportional track fill (damped, zero bounce)
    Rectangle {
        id: fillBar
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.round(trackArea.width * root.fraction) + leftBtn.width
        radius: 10
        color: Theme.withAlpha(root.activeFillColor, root.muted ? 0.28 : 0.22)

        Behavior on width {
            enabled: !dragArea.pressed
            NumberAnimation { duration: Theme.animMicro; easing.type: Easing.OutCubic }
        }
    }

    // Crisp leading accent edge on the fill bar
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, Math.min(parent.width, Math.round(trackArea.width * root.fraction) + leftBtn.width))
        color: "transparent"
        Rectangle {
            visible: root.fraction > 0.01 && root.enabledControl
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 16
            radius: 1
            color: root.activeFillColor
        }
    }

    Row {
        anchors.fill: parent
        spacing: 0

        // Icon button (mute / toggle)
        Item {
            id: leftBtn
            width: 34
            height: parent.height

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcons
                font.pixelSize: 14
                color: !root.enabledControl
                    ? Theme.textDisabled
                    : (root.muted || root.warning ? Theme.semanticDanger : Theme.textPrimary)
                renderType: Text.NativeRendering
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.enabledControl
                cursorShape: Qt.PointingHandCursor
                onClicked: root.iconClicked()
            }
        }

        // Interactive slider track
        Item {
            id: trackArea
            width: parent.width - leftBtn.width - (root.showChevron ? chevBtn.width : 0)
            height: parent.height

            Row {
                anchors.fill: parent
                anchors.leftMargin: 2
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - valTxt.implicitWidth - 6
                    text: root.label
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    color: root.enabledControl ? Theme.textPrimary : Theme.textDisabled
                    renderType: Text.NativeRendering
                }

                Text {
                    id: valTxt
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.valueText
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: !root.enabledControl
                        ? Theme.textDisabled
                        : (root.muted || root.warning ? Theme.semanticDanger : Theme.textSecondary)
                    renderType: Text.NativeRendering
                }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                enabled: root.enabledControl
                cursorShape: Qt.PointingHandCursor

                function emitFromX(mx) {
                    const ratio = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                    root.moved(root.minValue + ratio * (root.maxValue - root.minValue));
                }

                onPressed: mouse => emitFromX(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed)
                        emitFromX(mouse.x);
                }
                onWheel: wheel => {
                    const dir = wheel.angleDelta.y > 0 ? 1 : -1;
                    const next = Math.max(root.minValue, Math.min(root.maxValue, root.value + dir * root.stepSize));
                    root.moved(next);
                }
            }
        }

        // Optional drawer / subpage chevron
        Item {
            id: chevBtn
            visible: root.showChevron
            width: visible ? 28 : 0
            height: parent.height

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 7
                color: chevMa.containsMouse ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover) : "transparent"
            }

            Text {
                anchors.centerIn: parent
                text: root.chevronOpen ? Icons.chevronUp : Icons.chevronRight
                font.family: Theme.fontIcons
                font.pixelSize: 13
                color: Theme.textSecondary
                renderType: Text.NativeRendering
            }

            MouseArea {
                id: chevMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.chevronClicked()
            }
        }
    }
}
