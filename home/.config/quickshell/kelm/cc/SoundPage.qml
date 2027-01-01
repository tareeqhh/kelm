import QtQuick
import ".."

Item {
    id: root

    signal backRequested()

    Component.onCompleted: AudioService.acquireMixer()
    Component.onDestruction: AudioService.releaseMixer()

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
                text: "Sound & Mixer"
                font.family: Theme.fontSans
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                renderType: Text.NativeRendering
            }
        }

        // Master output slider (0..120% ceiling)
        SquircleSlider {
            width: parent.width
            icon: AudioService.muted ? Icons.volumeX : (AudioService.volumePercent > 50 ? Icons.volume2 : Icons.volume1)
            label: AudioService.sinkName
            valueText: AudioService.muted ? "Mute" : (AudioService.volumePercent + "%")
            value: AudioService.volume
            minValue: 0.0
            maxValue: 1.2
            stepSize: 0.05
            muted: AudioService.muted
            warning: AudioService.overboosted
            onMoved: v => AudioService.setVolume(v)
            onIconClicked: AudioService.toggleMute()
        }

        // Master mic slider (0..100%)
        SquircleSlider {
            width: parent.width
            icon: AudioService.micMuted ? Icons.micOff : Icons.mic
            label: AudioService.sourceName
            valueText: AudioService.micMuted ? "Mute" : (AudioService.micPercent + "%")
            value: AudioService.micVolume
            minValue: 0.0
            maxValue: 1.0
            stepSize: 0.05
            muted: AudioService.micMuted
            onMoved: v => AudioService.setMicVolume(v)
            onIconClicked: AudioService.toggleMicMute()
        }

        Flickable {
            width: parent.width
            height: parent.height - 116
            clip: true
            contentWidth: width
            contentHeight: soundCol.implicitHeight

            Column {
                id: soundCol
                width: parent.width
                spacing: 6

                Text {
                    text: "OUTPUT DEVICES"
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Repeater {
                    model: AudioService.outputSinks
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isDefault: Boolean(AudioService.defaultSink && AudioService.defaultSink.id === modelData.id)

                        width: soundCol.width
                        height: 30
                        radius: 8
                        color: sinkMa.containsMouse
                            ? Theme.withAlpha(Theme.surfaceHover, Theme.alphaHover)
                            : (isDefault ? Theme.withAlpha(Theme.surfacePopup, Theme.alphaPopup) : Theme.withAlpha(Theme.surfaceCard, Theme.alphaCard))

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Icons.speaker
                                font.family: Theme.fontIcons
                                font.pixelSize: 12
                                color: isDefault ? Theme.accentPrimary : Theme.textSecondary
                                renderType: Text.NativeRendering
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 36
                                text: String(modelData.nickname || modelData.description || modelData.name)
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                color: isDefault ? Theme.accentPrimary : Theme.textPrimary
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: sinkMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AudioService.setDefaultSink(modelData)
                        }
                    }
                }

                Text {
                    visible: AudioService.appStreams.length > 0
                    topPadding: 4
                    text: "APPLICATIONS"
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                    renderType: Text.NativeRendering
                }

                Repeater {
                    model: AudioService.appStreams
                    delegate: SquircleSlider {
                        required property var modelData
                        readonly property var props: modelData.properties || ({})
                        readonly property real streamVol: modelData.audio ? Math.max(0.0, Number(modelData.audio.volume) || 0.0) : 0.0
                        readonly property bool streamMuted: Boolean(modelData.audio && modelData.audio.muted)

                        width: soundCol.width
                        implicitHeight: 30
                        icon: streamMuted ? Icons.volumeX : Icons.volume1
                        label: String(props["application.name"] || modelData.nickname || modelData.name || "App")
                        valueText: streamMuted ? "Mute" : (Math.round(streamVol * 100) + "%")
                        value: streamVol
                        minValue: 0.0
                        maxValue: 1.2
                        stepSize: 0.05
                        muted: streamMuted
                        warning: Math.round(streamVol * 100) > 100
                        onMoved: v => AudioService.setNodeVolume(modelData, v)
                        onIconClicked: AudioService.toggleNodeMute(modelData)
                    }
                }
            }
        }
    }
}
