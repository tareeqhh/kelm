import QtQuick
import ".."

Item {
    id: root

    property int maxWidth: 180
    readonly property bool shown: ActionReceipt.active

    implicitWidth: Math.min(maxWidth, contentRow.implicitWidth)
    implicitHeight: contentRow.implicitHeight

    opacity: shown ? 1.0 : 0.0
    scale: shown ? 1.0 : 0.96

    Behavior on opacity {
        NumberAnimation {
            duration: root.shown ? Theme.animFast : Theme.animClose
            easing.type: root.shown ? Easing.OutQuart : Easing.InQuad
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: root.shown ? Theme.animFast : Theme.animClose
            easing.type: root.shown ? Easing.OutQuart : Easing.InQuad
        }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 5

        Rectangle {
            width: 5
            height: 5
            radius: 2.5
            anchors.verticalCenter: parent.verticalCenter
            color: ActionReceipt.toneColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxWidth - 12)
            text: ActionReceipt.message
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.textPrimary
            font.family: Theme.fontSans
            font.weight: Font.Medium
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }
    }
}
