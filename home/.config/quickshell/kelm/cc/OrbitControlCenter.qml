import QtQuick
import ".."

Item {
    id: root

    property string inlineDrawer: "" // "" | "audio" | "bt"
    signal openSubpage(string pageName)

    onInlineDrawerChanged: {
        if (inlineDrawer === "audio")
            AudioService.acquireMixer();
        else if (_audioAcquired)
            AudioService.releaseMixer();
        _audioAcquired = (inlineDrawer === "audio");
    }
    property bool _audioAcquired: false

    Component.onDestruction: {
        if (_audioAcquired) {
            AudioService.releaseMixer();
            _audioAcquired = false;
        }
    }

    Column {
        anchors.fill: parent
        spacing: 10

        // --- Row 1: Rich Tiles (Wi-Fi, Bluetooth, Power [auto-hides if unsupported]) ---
        Row {
            width: parent.width
            height: 52
            spacing: 8

            readonly property int tileCount: PowerProfileService.available ? 3 : 2
            readonly property int tileW: Math.floor((width - spacing * (tileCount - 1)) / tileCount)

            // Wi-Fi rich tile
            Rectangle {
                width: parent.tileW
                height: 52
                radius: 12
                color: NetworkService.wifiEnabled
                    ? Theme.withAlpha(Theme.accentMuted, Theme.alphaCard)
                    : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 6

                    Item {
                        width: parent.width - 24
                        height: parent.height

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: 7

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: NetworkService.wifiEnabled ? Icons.wifi : Icons.wifiOff
                                font.family: Theme.fontIcons
                                font.pixelSize: 15
                                color: NetworkService.wifiEnabled ? Theme.accentPrimary : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 22
                                spacing: 1
                                Text {
                                    text: "Wi-Fi"
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.textPrimary
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    text: NetworkService.summaryLabel
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    color: Theme.textSecondary
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NetworkService.toggleWifi()
                        }
                    }

                    Item {
                        width: 20
                        height: parent.height
                        Text {
                            anchors.centerIn: parent
                            text: Icons.chevronRight
                            font.family: Theme.fontIcons
                            font.pixelSize: 12
                            color: Theme.textSecondary
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openSubpage("wifi")
                        }
                    }
                }
            }

            // Bluetooth rich tile
            Rectangle {
                width: parent.tileW
                height: 52
                radius: 12
                color: BluetoothService.powered
                    ? Theme.withAlpha(Theme.accentMuted, Theme.alphaCard)
                    : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 6

                    Item {
                        width: parent.width - 24
                        height: parent.height

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: 7

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: BluetoothService.powered ? Icons.bluetooth : Icons.bluetoothOff
                                font.family: Theme.fontIcons
                                font.pixelSize: 15
                                color: BluetoothService.powered ? Theme.accentPrimary : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 22
                                spacing: 1
                                Text {
                                    text: "Bluetooth"
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.textPrimary
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    text: BluetoothService.summaryLabel
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    color: Theme.textSecondary
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BluetoothService.togglePower()
                        }
                    }

                    Item {
                        width: 20
                        height: parent.height
                        Text {
                            anchors.centerIn: parent
                            text: Icons.chevronRight
                            font.family: Theme.fontIcons
                            font.pixelSize: 12
                            color: Theme.textSecondary
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openSubpage("bluetooth")
                        }
                    }
                }
            }

            // Power Profile rich tile (strictly auto-hidden if unsupported)
            Rectangle {
                visible: PowerProfileService.available
                width: visible ? parent.tileW : 0
                height: 52
                radius: 12
                color: PowerProfileService.activeProfile === "performance"
                    ? Theme.withAlpha(Theme.accentMuted, Theme.alphaCard)
                    : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 7

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: PowerProfileService.activeIcon
                        font.family: Theme.fontIcons
                        font.pixelSize: 15
                        color: PowerProfileService.activeProfile === "power-saver"
                            ? Theme.semanticOk
                            : (PowerProfileService.activeProfile === "performance" ? Theme.semanticWarn : Theme.accentPrimary)
                        renderType: Text.NativeRendering
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 26
                        spacing: 1
                        Text {
                            text: "Power"
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            renderType: Text.NativeRendering
                        }
                        Text {
                            width: parent.width
                            text: PowerProfileService.activeLabel
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PowerProfileService.cycleProfile()
                }
            }
        }

        // --- Row 2: 5 Circular Quick Toggles (Blur, DND, Caffeine, Game Mode, Night Light) ---
        Row {
            width: parent.width
            height: 54
            spacing: Math.floor((width - 5 * 44) / 4)

            Repeater {
                model: [
                    { id: "blur",      icon: Icons.droplets, label: "Blur",    on: BlurController.effectiveBlur, tint: Theme.accentPrimary },
                    { id: "dnd",       icon: BarState.dnd ? Icons.bellOff : Icons.bell, label: "DND", on: BarState.dnd, tint: Theme.semanticWarn },
                    { id: "caffeine",  icon: Icons.coffee,   label: "Coffee",  on: CaffeineService.active, tint: Theme.accentPrimary },
                    { id: "gamemode",  icon: Icons.gamepad,  label: "Game",    on: GameModeService.active, tint: Theme.semanticWarn },
                    { id: "nightlight",icon: Icons.moon,     label: "Warmth",  on: NightLightService.enabled, tint: Theme.accentPrimary }
                ]
                delegate: Column {
                    required property var modelData
                    width: 44
                    spacing: 4

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: modelData.on
                            ? modelData.tint
                            : (togMa.containsMouse ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard))

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.family: Theme.fontIcons
                            font.pixelSize: 15
                            color: modelData.on ? Theme.accentOn : Theme.textPrimary
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: togMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.id === "blur") BlurController.toggleUserBlur(false);
                                else if (modelData.id === "dnd") BarState.toggleDnd();
                                else if (modelData.id === "caffeine") CaffeineService.toggle(false);
                                else if (modelData.id === "gamemode") GameModeService.toggle(false);
                                else if (modelData.id === "nightlight") NightLightService.toggle(false);
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        color: modelData.on ? Theme.textPrimary : Theme.textMuted
                        renderType: Text.NativeRendering
                    }
                }
            }
        }

        // --- Row 3: 3 Stacked Squircle Sliders (Audio 0-120%, Brightness, Night Light Warmth) ---
        Column {
            width: parent.width
            spacing: 7

            SquircleSlider {
                width: parent.width
                icon: AudioService.muted ? Icons.volumeX : (AudioService.volumePercent > 50 ? Icons.volume2 : Icons.volume1)
                label: "Volume"
                valueText: AudioService.muted ? "Mute" : (AudioService.volumePercent + "%")
                value: AudioService.volume
                minValue: 0.0
                maxValue: 1.2
                stepSize: 0.05
                muted: AudioService.muted
                warning: AudioService.overboosted
                showChevron: true
                chevronOpen: root.inlineDrawer === "audio"
                onMoved: v => AudioService.setVolume(v)
                onIconClicked: AudioService.toggleMute()
                onChevronClicked: root.openSubpage("sound")
            }

            SquircleSlider {
                width: parent.width
                icon: Icons.sun
                label: BrightnessService.available ? "Brightness" : "No Backlight"
                valueText: BrightnessService.available ? (BrightnessService.percent + "%") : "—"
                value: BrightnessService.percent / 100.0
                minValue: 0.02
                maxValue: 1.0
                stepSize: 0.05
                enabledControl: BrightnessService.available && BrightnessService.writable
                onMoved: v => BrightnessService.setPercent(Math.round(v * 100))
            }

            SquircleSlider {
                width: parent.width
                icon: Icons.sunMedium
                label: NightLightService.available ? "Night Light" : "Night Light (no hyprsunset)"
                valueText: NightLightService.temperature + "K"
                value: (NightLightService.temperature - 2500) / 4000.0
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.05
                enabledControl: NightLightService.available
                onMoved: v => NightLightService.setTemperature(2500 + v * 4000)
                onIconClicked: NightLightService.toggle(false)
            }
        }

        // --- Row 4: Lower Zone (Inline Audio/BT Drawer or Chat 7 NotifPanel slot) ---
        Rectangle {
            width: parent.width
            height: parent.height - 246
            radius: 12
            color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
            clip: true

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                Row {
                    width: parent.width
                    height: 20
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.inlineDrawer === "audio"
                            ? "App Audio"
                            : (root.inlineDrawer === "bt" ? "Bluetooth Devices" : "Status & Notifications")
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        renderType: Text.NativeRendering
                    }

                    Item { width: Math.max(4, parent.width - 210); height: 1 }

                    // Quick inline drawer switchers
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Mixer"
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        color: root.inlineDrawer === "audio" ? Theme.accentPrimary : Theme.textMuted
                        renderType: Text.NativeRendering
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.inlineDrawer = (root.inlineDrawer === "audio" ? "" : "audio")
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "BT"
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        color: root.inlineDrawer === "bt" ? Theme.accentPrimary : Theme.textMuted
                        renderType: Text.NativeRendering
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.inlineDrawer = (root.inlineDrawer === "bt" ? "" : "bt")
                        }
                    }
                }

                // Default summary / Chat 7 NotifPanel anchor
                Column {
                    visible: root.inlineDrawer === ""
                    width: parent.width
                    spacing: 5
                    topPadding: 4

                    Text {
                        text: BarState.dnd ? "Do Not Disturb is active" : "No unread notifications"
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        color: Theme.textSecondary
                        renderType: Text.NativeRendering
                    }

                    Row {
                        spacing: 12
                        Text {
                            text: "Output · " + AudioService.sinkName
                            width: root.width - 44
                            elide: Text.ElideRight
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            color: Theme.textMuted
                            renderType: Text.NativeRendering
                        }
                    }

                    Row {
                        spacing: 12
                        Text {
                            text: "Accent · " + Theme.accentName + (GameModeService.active ? " · Game Mode" : "")
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.accentPrimary
                            renderType: Text.NativeRendering
                        }
                    }
                }

                // Inline App Audio quick list
                Column {
                    visible: root.inlineDrawer === "audio"
                    width: parent.width
                    spacing: 4

                    Text {
                        visible: AudioService.appStreams.length === 0
                        text: "No active audio playback streams"
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        color: Theme.textMuted
                        renderType: Text.NativeRendering
                    }

                    Repeater {
                        model: root.inlineDrawer === "audio" ? AudioService.appStreams.slice(0, 3) : []
                        delegate: SquircleSlider {
                            required property var modelData
                            readonly property var props: modelData.properties || ({})
                            readonly property real v: modelData.audio ? Math.max(0.0, Number(modelData.audio.volume) || 0.0) : 0.0
                            readonly property bool m: Boolean(modelData.audio && modelData.audio.muted)
                            width: parent.width
                            implicitHeight: 28
                            icon: m ? Icons.volumeX : Icons.volume1
                            label: String(props["application.name"] || modelData.name || "App")
                            valueText: m ? "Mute" : (Math.round(v * 100) + "%")
                            value: v
                            maxValue: 1.2
                            muted: m
                            warning: Math.round(v * 100) > 100
                            onMoved: nv => AudioService.setNodeVolume(modelData, nv)
                            onIconClicked: AudioService.toggleNodeMute(modelData)
                        }
                    }
                }

                // Inline BT quick list
                Column {
                    visible: root.inlineDrawer === "bt"
                    width: parent.width
                    spacing: 4

                    Text {
                        visible: BluetoothService.deviceList.length === 0
                        text: BluetoothService.powered ? "No paired Bluetooth devices" : "Bluetooth is off"
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        color: Theme.textMuted
                        renderType: Text.NativeRendering
                    }

                    Repeater {
                        model: root.inlineDrawer === "bt" ? BluetoothService.deviceList.slice(0, 3) : []
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 28
                            radius: 8
                            color: Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup)
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 6
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.connected ? Icons.bluetoothConnected : Icons.bluetooth
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 12
                                    color: modelData.connected ? Theme.accentPrimary : Theme.textSecondary
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 76
                                    text: String(modelData.name || modelData.deviceName || modelData.address)
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    color: Theme.textPrimary
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.connected ? "Active" : "Connect"
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    color: Theme.accentPrimary
                                    renderType: Text.NativeRendering
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothService.toggleDevice(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
