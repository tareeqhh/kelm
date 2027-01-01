import QtQuick
import ".."

Item {
    id: root

    signal backRequested()

    Component.onCompleted: {
        BluetoothService.acquireDiscovery();
    }

    Component.onDestruction: {
        BluetoothService.releaseDiscovery();
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Header
        Row {
            width: parent.width
            height: 28
            spacing: 8

            Rectangle {
                width: 28
                height: 28
                radius: 10
                color: backMa.containsMouse ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                Text {
                    anchors.centerIn: parent
                    text: Icons.arrowLeft
                    font.family: Theme.fontIcons
                    font.pixelSize: 14
                    color: Theme.textPrimary
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: backMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.backRequested()
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: BluetoothService.discovering ? "Bluetooth · Scanning" : "Bluetooth"
                font.family: Theme.fontSans
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                renderType: Text.NativeRendering
            }

            Item { width: Math.max(8, parent.width - 196); height: 1 }

            Rectangle {
                width: 56
                height: 28
                radius: 10
                color: BluetoothService.powered ? Theme.accentPrimary : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                Text {
                    anchors.centerIn: parent
                    text: BluetoothService.powered ? "On" : "Off"
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: BluetoothService.powered ? Theme.accentOn : Theme.textSecondary
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothService.togglePower()
                }
            }
        }

        Flickable {
            width: parent.width
            height: parent.height - 36
            clip: true
            contentWidth: width
            contentHeight: btCol.implicitHeight

            Column {
                id: btCol
                width: parent.width
                spacing: 4

                Text {
                    visible: !BluetoothService.available
                    width: parent.width
                    topPadding: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: "No Bluetooth adapter detected"
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Text {
                    visible: BluetoothService.available && !BluetoothService.powered
                    width: parent.width
                    topPadding: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: "Bluetooth is powered off"
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Text {
                    visible: BluetoothService.powered && BluetoothService.deviceList.length === 0
                    width: parent.width
                    topPadding: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: "Searching for nearby devices…"
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Repeater {
                    model: BluetoothService.powered ? BluetoothService.deviceList : []
                    delegate: Rectangle {
                        required property var modelData
                        readonly property int batPct: BluetoothService.batteryPercent(modelData)

                        width: btCol.width
                        height: 38
                        radius: 10
                        color: btRowMa.containsMouse
                            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
                            : (modelData.connected ? Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard))

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.connected ? Icons.bluetoothConnected : Icons.bluetooth
                                font.family: Theme.fontIcons
                                font.pixelSize: 14
                                color: modelData.connected ? Theme.accentPrimary : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 102
                                spacing: 1

                                Text {
                                    width: parent.width
                                    text: String(modelData.name || modelData.deviceName || modelData.address)
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                    font.weight: modelData.connected ? Font.DemiBold : Font.Normal
                                    color: modelData.connected ? Theme.accentPrimary : Theme.textPrimary
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    text: (modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Discovered"))
                                        + (batPct >= 0 ? (" · " + batPct + "%") : "")
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    color: Theme.textMuted
                                    renderType: Text.NativeRendering
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair")
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                color: modelData.connected ? Theme.textSecondary : Theme.accentPrimary
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: btRowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BluetoothService.toggleDevice(modelData)
                        }
                    }
                }
            }
        }
    }
}
