import QtQuick
import Quickshell
import Quickshell.Services.UPower
import ".."

PopupWindow {
    id: win

    required property var anchorWindow
    required property var anchorItem
    required property bool shown

    signal hoveredChanged(bool isHovered)

    function fmtSeconds(secs) {
        const s = Math.round(Number(secs) || 0);
        if (s <= 60)
            return "—";
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        return h > 0 ? (h + "h " + m + "m") : (m + "m");
    }

    readonly property string stateLabel: {
        if (!ShellHooks.hasBattery)
            return "AC Power";
        switch (ShellHooks.batDev.state) {
        case UPowerDeviceState.Charging: return "Charging";
        case UPowerDeviceState.FullyCharged: return "Full";
        case UPowerDeviceState.PendingCharge: return "Plugged";
        case UPowerDeviceState.Discharging: return "On Battery";
        default: return "Battery";
        }
    }

    readonly property string remainingLabel: {
        if (!ShellHooks.hasBattery)
            return "—";
        if (ShellHooks.batteryCharging)
            return fmtSeconds(ShellHooks.batDev.timeToFull) + " to full";
        if (ShellHooks.batDev.state === UPowerDeviceState.Discharging)
            return fmtSeconds(ShellHooks.batDev.timeToEmpty) + " left";
        return "Plugged in";
    }

    readonly property string rateLabel: {
        if (!ShellHooks.hasBattery)
            return "—";
        const w = Math.abs(Number(ShellHooks.batDev.changeRate) || 0);
        return w > 0.05 ? (w.toFixed(1) + " W") : "0.0 W";
    }

    anchor.window: anchorWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6

    implicitWidth: 196
    implicitHeight: 92
    color: "transparent"
    visible: true

    HoverHandler {
        onHoveredChanged: win.hoveredChanged(hovered)
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: Theme.withAlpha(Theme.surfaceBase, Theme.blurEnabled ? 0.94 : 1.0)
        border.width: 1
        border.color: Theme.borderSubtle

        opacity: win.shown ? 1.0 : 0.0
        y: win.shown ? 0 : -6

        Behavior on opacity {
            NumberAnimation {
                duration: win.shown ? Theme.animFast : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: win.shown ? Theme.animFast : Theme.animClose
                easing.type: win.shown ? Easing.OutQuart : Easing.InQuad
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            Row {
                width: parent.width
                spacing: 8

                HorizontalBattery {
                    anchors.verticalCenter: parent.verticalCenter
                    bodyWidth: 26
                    bodyHeight: 13
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ShellHooks.hasBattery ? (ShellHooks.batteryInt + "%") : "AC"
                    color: Theme.textPrimary
                    font.family: Theme.fontSans
                    font.weight: Font.DemiBold
                    font.pixelSize: 14
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }

                Item { width: 1; height: 1 }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.stateLabel
                    color: ShellHooks.batteryColor
                    font.family: Theme.fontSans
                    font.weight: Font.Medium
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.borderSubtle
            }

            Row {
                width: parent.width
                Text {
                    width: parent.width - rateTxt.implicitWidth
                    text: win.remainingLabel
                    elide: Text.ElideRight
                    color: Theme.textSecondary
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }
                Text {
                    id: rateTxt
                    text: win.rateLabel
                    color: Theme.textMuted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }
            }

            Text {
                width: parent.width
                text: ShellHooks.networkInfo.connected
                    ? ((ShellHooks.networkInfo.wired ? "Ethernet" : "Wi-Fi") + " · " + (ShellHooks.networkInfo.name || "Connected"))
                    : "Network · Disconnected"
                elide: Text.ElideRight
                color: Theme.textMuted
                font.family: Theme.fontSans
                font.pixelSize: 10
                renderType: Text.NativeRendering
            }
        }
    }
}
