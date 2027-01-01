import QtQuick
import Quickshell
import ".."

Item {
    id: root
    visible: false
    width: 0
    height: 0

    property bool open: false
    property alias sourceComponent: loader.component
    readonly property alias item: loader.item
    readonly property bool active: loader.active

    onOpenChanged: {
        if (open) {
            teardownTimer.stop();
            loader.active = true;
        } else if (loader.active) {
            teardownTimer.restart();
        }
    }

    Timer {
        id: teardownTimer
        interval: 185
        repeat: false
        running: false
        onTriggered: {
            if (!root.open)
                loader.active = false;
        }
    }

    LazyLoader {
        id: loader
        active: false
    }
}
