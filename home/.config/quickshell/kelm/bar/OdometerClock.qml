import QtQuick
import Quickshell
import ".."

// Reusable rolling-odometer clock component (CLOCK_STYLE_GATE — Chat 3 bar + Chat 8 lock engine).
// Pure QtQuick, zero idle timers (SystemClock minute-aligned), tabular figures, attached upward roll
// strictly on changed digits (165ms OutQuart, zero bounce).
Item {
    id: root

    property string fontFamily: Theme.fontSans
    property int fontWeight: Font.Medium
    property int pixelSize: 13
    property color digitColor: Theme.textPrimary
    property color colonColor: Theme.textMuted
    property real digitSpacing: 0.4
    property int rollDuration: Theme.animPop
    property bool dimmed: false
    property string timeOverride: BarState.clockTestOverride

    readonly property date currentDate: clockSource.date
    readonly property string timeString: {
        if (timeOverride && timeOverride.length === 5)
            return timeOverride;
        const h = clockSource.hours;
        const m = clockSource.minutes;
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    implicitWidth: digitRow.implicitWidth
    implicitHeight: digitRow.implicitHeight

    SystemClock {
        id: clockSource
        precision: SystemClock.Minutes
        enabled: true
    }

    // Measure fixed tabular digit cell width once per font/size
    TextMetrics {
        id: digitMetrics
        font.family: root.fontFamily
        font.weight: root.fontWeight
        font.pixelSize: root.pixelSize
        font.features: ({ "tnum": 1 })
        text: "0"
    }

    TextMetrics {
        id: colonMetrics
        font.family: root.fontFamily
        font.weight: root.fontWeight
        font.pixelSize: root.pixelSize
        text: ":"
    }

    readonly property int cellHeight: Math.ceil(digitMetrics.height)
    readonly property int digitWidth: Math.ceil(digitMetrics.advanceWidth)
    readonly property int colonWidth: Math.ceil(colonMetrics.advanceWidth) + 1

    Row {
        id: digitRow
        anchors.centerIn: parent
        spacing: root.digitSpacing

        Repeater {
            model: 5

            delegate: Item {
                id: slot
                required property int index
                readonly property bool isColon: index === 2
                readonly property string targetChar: root.timeString.charAt(index)

                width: isColon ? root.colonWidth : root.digitWidth
                height: root.cellHeight
                clip: true

                property string shownChar: targetChar
                property string outgoingChar: targetChar
                property real rollProgress: 1.0
                property bool initialized: false

                Component.onCompleted: {
                    shownChar = targetChar;
                    outgoingChar = targetChar;
                    rollProgress = 1.0;
                    initialized = true;
                }

                onTargetCharChanged: {
                    if (!initialized || isColon || targetChar === shownChar) {
                        shownChar = targetChar;
                        outgoingChar = targetChar;
                        rollProgress = 1.0;
                        return;
                    }
                    outgoingChar = shownChar;
                    shownChar = targetChar;
                    rollAnim.stop();
                    rollProgress = 0.0;
                    rollAnim.start();
                }

                NumberAnimation {
                    id: rollAnim
                    target: slot
                    property: "rollProgress"
                    from: 0.0
                    to: 1.0
                    duration: root.rollDuration
                    easing.type: Easing.OutQuart
                }

                // Outgoing digit sliding smoothly upward out of the clip box
                Text {
                    visible: !slot.isColon && slot.rollProgress < 1.0
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(-slot.height * slot.rollProgress)
                    height: slot.height
                    verticalAlignment: Text.AlignVCenter
                    text: slot.outgoingChar
                    color: root.dimmed ? Theme.textMuted : root.digitColor
                    opacity: 1.0 - (slot.rollProgress * 0.35)
                    font.family: root.fontFamily
                    font.weight: root.fontWeight
                    font.pixelSize: root.pixelSize
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }

                // Incoming / resting digit attached directly underneath outgoing digit
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: slot.isColon ? -1 : Math.round(slot.height * (1.0 - slot.rollProgress))
                    height: slot.height
                    verticalAlignment: Text.AlignVCenter
                    text: slot.shownChar
                    color: slot.isColon
                        ? (root.dimmed ? Theme.textDisabled : root.colonColor)
                        : (root.dimmed ? Theme.textMuted : root.digitColor)
                    font.family: root.fontFamily
                    font.weight: root.fontWeight
                    font.pixelSize: root.pixelSize
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
