import QtQuick
import ".."

Item {
    id: root

    signal backRequested()

    property string selectedSsid: ""
    property string passwordInput: ""

    Component.onCompleted: {
        NetworkService.acquireScan();
    }

    Component.onDestruction: {
        NetworkService.releaseScan();
    }

    function submitPassword() {
        if (selectedSsid.length === 0)
            return;
        NetworkService.connectNetwork(selectedSsid, passwordInput, false);
        selectedSsid = "";
        passwordInput = "";
    }

    // 50ms focus settle for inline PSK TextInput under HyprlandFocusGrab
    Timer {
        id: pskFocusTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (root.selectedSsid.length > 0)
                pskField.forceActiveFocus();
        }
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
                text: "Wi-Fi"
                font.family: Theme.fontSans
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                renderType: Text.NativeRendering
            }

            Item { width: Math.max(8, parent.width - 178); height: 1 }

            // Rescan button
            Rectangle {
                width: 28
                height: 28
                radius: 10
                color: scanMa.containsMouse ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                Text {
                    anchors.centerIn: parent
                    text: Icons.refreshCw
                    font.family: Theme.fontIcons
                    font.pixelSize: 13
                    color: NetworkService.wifiEnabled ? Theme.textSecondary : Theme.textDisabled
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: scanMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: NetworkService.wifiEnabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkService.requestRescan()
                }
            }

            // Master Wi-Fi toggle pill
            Rectangle {
                width: 56
                height: 28
                radius: 10
                color: NetworkService.wifiEnabled ? Theme.accentPrimary : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                Text {
                    anchors.centerIn: parent
                    text: NetworkService.wifiEnabled ? "On" : "Off"
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: NetworkService.wifiEnabled ? Theme.accentOn : Theme.textSecondary
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkService.toggleWifi()
                }
            }
        }

        // Inline PSK prompt (only when selecting an unknown secured SSID)
        Rectangle {
            visible: root.selectedSsid.length > 0
            width: parent.width
            height: visible ? 64 : 0
            radius: 10
            color: Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup)

            Column {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                Text {
                    text: "Password for " + root.selectedSsid
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    color: Theme.textSecondary
                    elide: Text.ElideRight
                    width: parent.width
                    renderType: Text.NativeRendering
                }

                Row {
                    width: parent.width
                    height: 26
                    spacing: 6

                    Rectangle {
                        width: parent.width - 70
                        height: 26
                        radius: 8
                        color: Theme.surfaceVoid
                        border.width: pskField.activeFocus ? 1 : 0
                        border.color: Theme.accentPrimary

                        TextInput {
                            id: pskField
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.textPrimary
                            selectionColor: Theme.accentPrimary
                            selectedTextColor: Theme.accentOn
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            text: root.passwordInput
                            onTextChanged: root.passwordInput = text
                            Keys.onReturnPressed: root.submitPassword()
                            Keys.onEnterPressed: root.submitPassword()
                            Keys.onEscapePressed: {
                                root.selectedSsid = "";
                                root.passwordInput = "";
                            }
                        }
                    }

                    Rectangle {
                        width: 64
                        height: 26
                        radius: 8
                        color: Theme.accentPrimary
                        Text {
                            anchors.centerIn: parent
                            text: "Join"
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.accentOn
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submitPassword()
                        }
                    }
                }
            }
        }

        // Network list
        Flickable {
            width: parent.width
            height: parent.height - 36 - (root.selectedSsid.length > 0 ? 72 : 0)
            clip: true
            contentWidth: width
            contentHeight: netCol.implicitHeight

            Column {
                id: netCol
                width: parent.width
                spacing: 4

                Text {
                    visible: !NetworkService.wifiEnabled
                    width: parent.width
                    topPadding: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: "Wi-Fi is disabled"
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Text {
                    visible: NetworkService.wifiEnabled && NetworkService.sortedNetworks.length === 0
                    width: parent.width
                    topPadding: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: "Scanning nearby networks…"
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Repeater {
                    model: NetworkService.wifiEnabled ? NetworkService.sortedNetworks : []
                    delegate: Rectangle {
                        required property var modelData
                        width: netCol.width
                        height: 36
                        radius: 10
                        color: rowMa.containsMouse
                            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
                            : (modelData.connected ? Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard))

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.signal > 66 ? Icons.wifi : (modelData.signal > 33 ? Icons.wifiHigh : Icons.wifiLow)
                                font.family: Theme.fontIcons
                                font.pixelSize: 14
                                color: modelData.connected ? Theme.accentPrimary : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 96
                                spacing: 1

                                Text {
                                    width: parent.width
                                    text: modelData.name
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                    font.weight: modelData.connected ? Font.DemiBold : Font.Normal
                                    color: modelData.connected ? Theme.accentPrimary : Theme.textPrimary
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    text: modelData.connected
                                        ? "Connected · " + modelData.signal + "%"
                                        : (modelData.known ? "Saved · " : "") + modelData.signal + "%" + (modelData.secured ? " · Secured" : " · Open")
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    color: Theme.textMuted
                                    renderType: Text.NativeRendering
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.connected ? "Disconnect" : (modelData.connecting ? "…" : "Connect")
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                color: modelData.connected ? Theme.textSecondary : Theme.accentPrimary
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.connected) {
                                    NetworkService.disconnectWifi();
                                } else if (modelData.known || !modelData.secured) {
                                    NetworkService.connectNetwork(modelData.name, "", modelData.known);
                                } else {
                                    root.selectedSsid = modelData.name;
                                    root.passwordInput = "";
                                    pskFocusTimer.restart();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
