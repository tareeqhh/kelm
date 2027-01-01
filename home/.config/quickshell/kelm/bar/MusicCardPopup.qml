import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

PopupWindow {
    id: win

    required property var anchorWindow
    required property var anchorItem
    required property bool shown
    property bool compact768: true

    signal closeRequested()

    property bool _graceActive: true

    anchor.window: anchorWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    // Pass 2 §2.1: 272x126 @ 1080p / scaled cleanly @ 768p
    implicitWidth: compact768 ? 252 : 272
    implicitHeight: compact768 ? 116 : 126
    color: "transparent"
    visible: true

    Timer {
        interval: 400
        repeat: false
        running: true
        onTriggered: win._graceActive = false
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [win, win.anchorWindow]
        active: win.shown
        onCleared: {
            if (!win.shown)
                return;
            if (win._graceActive)
                focusGrab.active = true;
            else
                win.closeRequested();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: Theme.withAlpha(Theme.surfaceBase, Theme.blurEnabled ? 0.95 : 1.0)
        border.width: 1
        border.color: Theme.borderSubtle
        focus: true

        Keys.onEscapePressed: win.closeRequested()

        opacity: win.shown ? 1.0 : 0.0
        y: win.shown ? 0 : -6

        Behavior on opacity {
            NumberAnimation {
                duration: win.shown ? Theme.animPop : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: win.shown ? Theme.animPop : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }

        Row {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            // Cover art (clamped sourceSize, cache: false, asynchronous: true; zero QtMultimedia)
            Rectangle {
                width: parent.height
                height: parent.height
                radius: 10
                color: Theme.surfaceCard
                clip: true

                Image {
                    anchors.fill: parent
                    source: ShellHooks.mediaArtUrl
                    visible: source.toString().length > 0 && status === Image.Ready
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize: Qt.size(96, 96)
                }

                Text {
                    anchors.centerIn: parent
                    visible: ShellHooks.mediaArtUrl.length === 0
                    text: Icons.disc
                    color: Theme.textMuted
                    font.family: Theme.fontIcons
                    font.pixelSize: 28
                    renderType: Text.NativeRendering
                }
            }

            Column {
                width: parent.width - parent.height - 12
                height: parent.height
                spacing: 4

                Text {
                    width: parent.width
                    text: ShellHooks.activePlayer ? (ShellHooks.mediaTitle || "Unknown Track") : "Nothing Playing"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }

                Text {
                    width: parent.width
                    text: ShellHooks.activePlayer ? (ShellHooks.mediaArtist || ShellHooks.activePlayer.identity || "MPRIS") : "No active media player"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }

                Item { width: 1; height: Math.max(4, parent.height - 68) }

                Row {
                    spacing: 6

                    Repeater {
                        model: [
                            { glyph: Icons.skipBack, act: "prev", accent: false },
                            { glyph: ShellHooks.mediaPlaying ? Icons.pause : Icons.play, act: "toggle", accent: true },
                            { glyph: Icons.skipForward, act: "next", accent: false }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: 28
                            height: 26
                            radius: 9
                            color: modelData.accent
                                ? Theme.accentPrimary
                                : (cMa.containsMouse ? Theme.surfaceHover : Theme.surfaceCard)

                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                color: modelData.accent ? Theme.accentOn : Theme.textPrimary
                                font.family: Theme.fontIcons
                                font.pixelSize: 12
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: cMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.act === "prev") ShellHooks.mediaPrev();
                                    else if (modelData.act === "next") ShellHooks.mediaNext();
                                    else ShellHooks.mediaTogglePlay();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
