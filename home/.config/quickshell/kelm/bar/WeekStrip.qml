import QtQuick
import ".."

Row {
    id: root
    property date today: new Date()
    spacing: 4

    readonly property var dayNames: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    Repeater {
        model: [-2, -1, 0, 1, 2]

        delegate: Rectangle {
            required property int modelData
            readonly property date cellDate: new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate() + modelData)
            readonly property bool isToday: modelData === 0

            width: 36
            height: 40
            radius: 10
            color: isToday ? Theme.accentPrimary : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

            Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.dayNames[cellDate.getDay()]
                    color: isToday ? Theme.accentOn : Theme.textMuted
                    font.family: Theme.fontSans
                    font.weight: Font.Medium
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: String(cellDate.getDate())
                    color: isToday ? Theme.accentOn : Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
