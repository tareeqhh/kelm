import QtQuick
import ".."

Item {
    id: root

    signal openSubpage(string pageName)

    // Strictly refcounted to visible dashboard lifecycle (0% idle when closed)
    Component.onCompleted: SysStats.acquire()
    Component.onDestruction: SysStats.release()

    Row {
        anchors.fill: parent
        spacing: 10

        // --- Left Column: Compact MusicCard ---
        Rectangle {
            width: 176
            height: parent.height
            radius: 12
            color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 116
                    height: 116
                    radius: 58
                    clip: true
                    color: Theme.surfaceVoid

                    Image {
                        anchors.fill: parent
                        source: ShellHooks.mediaArtUrl
                        sourceSize: Qt.size(160, 160)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        visible: ShellHooks.mediaArtUrl.length > 0

                        RotationAnimator on rotation {
                            from: 0
                            to: 360
                            duration: 18000
                            loops: Animation.Infinite
                            running: root.visible && ShellHooks.mediaPlaying && ShellHooks.mediaArtUrl.length > 0
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: ShellHooks.mediaArtUrl.length === 0
                        text: Icons.disc
                        font.family: Theme.fontIcons
                        font.pixelSize: 34
                        color: ShellHooks.mediaPlaying ? Theme.accentPrimary : Theme.textMuted
                        renderType: Text.NativeRendering
                    }
                }

                Column {
                    width: parent.width
                    spacing: 2
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: ShellHooks.mediaTitle.length > 0 ? ShellHooks.mediaTitle : "No Media"
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: ShellHooks.mediaArtist.length > 0 ? ShellHooks.mediaArtist : "Idle"
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        color: Theme.textMuted
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    Repeater {
                        model: [
                            { id: "prev", icon: Icons.skipBack },
                            { id: "play", icon: ShellHooks.mediaPlaying ? Icons.pause : Icons.play },
                            { id: "next", icon: Icons.skipForward }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: modelData.id === "play" ? 34 : 28
                            height: 28
                            radius: 10
                            color: modelData.id === "play"
                                ? Theme.accentPrimary
                                : Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup)
                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                font.family: Theme.fontIcons
                                font.pixelSize: 13
                                color: modelData.id === "play" ? Theme.accentOn : Theme.textPrimary
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "prev") ShellHooks.mediaPrev();
                                    else if (modelData.id === "play") ShellHooks.mediaTogglePlay();
                                    else ShellHooks.mediaNext();
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- Center Column: Tiles + 5 Circular Toggles + 3 Sliders ---
        Column {
            width: parent.width - 176 - 128 - 20
            height: parent.height
            spacing: 8

            // Rich tiles row
            Row {
                width: parent.width
                height: 44
                spacing: 8
                readonly property int cnt: PowerProfileService.available ? 3 : 2
                readonly property int tw: Math.floor((width - spacing * (cnt - 1)) / cnt)

                Rectangle {
                    width: parent.tw; height: 44; radius: 10
                    color: NetworkService.wifiEnabled ? Theme.withAlpha(Theme.accentMuted, Theme.alphaCard) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                    Row {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6; spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: NetworkService.wifiEnabled ? Icons.wifi : Icons.wifiOff; font.family: Theme.fontIcons; font.pixelSize: 14; color: NetworkService.wifiEnabled ? Theme.accentPrimary : Theme.textSecondary; renderType: Text.NativeRendering }
                        Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42; text: NetworkService.summaryLabel; font.family: Theme.fontSans; font.pixelSize: 11; color: Theme.textPrimary; elide: Text.ElideRight; renderType: Text.NativeRendering }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter; text: Icons.chevronRight; font.family: Theme.fontIcons; font.pixelSize: 12; color: Theme.textSecondary; renderType: Text.NativeRendering
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.openSubpage("wifi") }
                        }
                    }
                    MouseArea { anchors.fill: parent; anchors.rightMargin: 24; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleWifi() }
                }

                Rectangle {
                    width: parent.tw; height: 44; radius: 10
                    color: BluetoothService.powered ? Theme.withAlpha(Theme.accentMuted, Theme.alphaCard) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                    Row {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6; spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: BluetoothService.powered ? Icons.bluetooth : Icons.bluetoothOff; font.family: Theme.fontIcons; font.pixelSize: 14; color: BluetoothService.powered ? Theme.accentPrimary : Theme.textSecondary; renderType: Text.NativeRendering }
                        Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42; text: BluetoothService.summaryLabel; font.family: Theme.fontSans; font.pixelSize: 11; color: Theme.textPrimary; elide: Text.ElideRight; renderType: Text.NativeRendering }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter; text: Icons.chevronRight; font.family: Theme.fontIcons; font.pixelSize: 12; color: Theme.textSecondary; renderType: Text.NativeRendering
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.openSubpage("bluetooth") }
                        }
                    }
                    MouseArea { anchors.fill: parent; anchors.rightMargin: 24; cursorShape: Qt.PointingHandCursor; onClicked: BluetoothService.togglePower() }
                }

                Rectangle {
                    visible: PowerProfileService.available
                    width: visible ? parent.tw : 0; height: 44; radius: 10
                    color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                    Row {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: PowerProfileService.activeIcon; font.family: Theme.fontIcons; font.pixelSize: 14; color: Theme.accentPrimary; renderType: Text.NativeRendering }
                        Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 26; text: PowerProfileService.activeLabel; font.family: Theme.fontSans; font.pixelSize: 11; color: Theme.textPrimary; elide: Text.ElideRight; renderType: Text.NativeRendering }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: PowerProfileService.cycleProfile() }
                }
            }

            // 5 circular icon toggles
            Row {
                width: parent.width
                height: 36
                spacing: 8

                Repeater {
                    model: [
                        { id: "blur",      icon: Icons.droplets, label: "Blur",   on: BlurController.effectiveBlur, tint: Theme.accentPrimary },
                        { id: "dnd",       icon: BarState.dnd ? Icons.bellOff : Icons.bell, label: "DND", on: BarState.dnd, tint: Theme.semanticWarn },
                        { id: "caffeine",  icon: Icons.coffee,   label: "Coffee", on: CaffeineService.active, tint: Theme.accentPrimary },
                        { id: "gamemode",  icon: Icons.gamepad,  label: "Game",   on: GameModeService.active, tint: Theme.semanticWarn },
                        { id: "nightlight",icon: Icons.moon,     label: "Warm",   on: NightLightService.enabled, tint: Theme.accentPrimary }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: Math.floor((parent.width - 32) / 5)
                        height: 34
                        radius: 10
                        color: modelData.on ? modelData.tint : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.icon
                                font.family: Theme.fontIcons
                                font.pixelSize: 13
                                color: modelData.on ? Theme.accentOn : Theme.textPrimary
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: modelData.on ? Theme.accentOn : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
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
                }
            }

            // 3 Sliders
            SquircleSlider {
                width: parent.width
                implicitHeight: 34
                icon: AudioService.muted ? Icons.volumeX : Icons.volume2
                label: "Volume"
                valueText: AudioService.muted ? "Mute" : (AudioService.volumePercent + "%")
                value: AudioService.volume
                maxValue: 1.2
                muted: AudioService.muted
                warning: AudioService.overboosted
                showChevron: true
                onMoved: v => AudioService.setVolume(v)
                onIconClicked: AudioService.toggleMute()
                onChevronClicked: root.openSubpage("sound")
            }

            SquircleSlider {
                width: parent.width
                implicitHeight: 34
                icon: Icons.sun
                label: BrightnessService.available ? "Brightness" : "No Backlight"
                valueText: BrightnessService.available ? (BrightnessService.percent + "%") : "—"
                value: BrightnessService.percent / 100.0
                minValue: 0.02
                enabledControl: BrightnessService.available && BrightnessService.writable
                onMoved: v => BrightnessService.setPercent(Math.round(v * 100))
            }

            SquircleSlider {
                width: parent.width
                implicitHeight: 34
                icon: Icons.sunMedium
                label: NightLightService.available ? "Night Light" : "Night Light (unavailable)"
                valueText: NightLightService.temperature + "K"
                value: (NightLightService.temperature - 2500) / 4000.0
                enabledControl: NightLightService.available
                onMoved: v => NightLightService.setTemperature(2500 + v * 4000)
                onIconClicked: NightLightService.toggle(false)
            }

            // Compact footer status
            Rectangle {
                width: parent.width
                height: parent.height - 216
                radius: 10
                color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: BarState.dnd ? "DND Active" : "Ready"
                        font.family: Theme.fontSans
                        font.pixelSize: 11
                        color: BarState.dnd ? Theme.semanticWarn : Theme.textSecondary
                        renderType: Text.NativeRendering
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Accent · " + Theme.accentName
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.accentPrimary
                        renderType: Text.NativeRendering
                    }
                }
            }
        }

        // --- Right Column: Vertical System Meters (CPU, RAM, GPU, BAT) ---
        Rectangle {
            width: 128
            height: parent.height
            radius: 12
            color: Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard)

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Text {
                    text: "SYSTEM"
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Repeater {
                    model: [
                        { label: "CPU", val: SysStats.cpuPercent, text: SysStats.cpuPercent + "%", col: Theme.accentPrimary },
                        { label: "RAM", val: SysStats.ramPercent, text: SysStats.ramPercent + "%", col: Theme.accentPrimary },
                        { label: "GPU", val: parseInt(SysStats.gpuText) || 0, text: SysStats.gpuText, col: Theme.semanticInfo },
                        { label: "BAT", val: ShellHooks.batteryInt, text: ShellHooks.batteryInt + "%", col: ShellHooks.batteryColor }
                    ]
                    delegate: Column {
                        required property var modelData
                        width: parent.width
                        spacing: 4

                        Row {
                            width: parent.width
                            Text {
                                width: parent.width - valT.implicitWidth
                                text: modelData.label
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                color: Theme.textSecondary
                                renderType: Text.NativeRendering
                            }
                            Text {
                                id: valT
                                text: modelData.text
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.textPrimary
                                renderType: Text.NativeRendering
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.surfaceVoid
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.round(parent.width * Math.max(0, Math.min(100, modelData.val)) / 100.0)
                                radius: 3
                                color: modelData.col
                            }
                        }
                    }
                }
            }
        }
    }
}
