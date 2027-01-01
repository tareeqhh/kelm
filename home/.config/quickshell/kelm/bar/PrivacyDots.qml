import QtQuick
import ".."

Loader {
    id: root
    readonly property var state: ShellHooks.privacyState
    active: Boolean(state && state.any)
    visible: active
    width: active && item ? item.implicitWidth : 0
    height: active && item ? item.implicitHeight : 0

    sourceComponent: Row {
        spacing: 3
        height: 6

        Rectangle {
            visible: Boolean(root.state && root.state.screen)
            width: 5
            height: 5
            radius: 2.5
            color: Theme.semanticDanger
        }
        Rectangle {
            visible: Boolean(root.state && root.state.camera)
            width: 5
            height: 5
            radius: 2.5
            color: Theme.semanticOk
        }
        Rectangle {
            visible: Boolean(root.state && root.state.mic)
            width: 5
            height: 5
            radius: 2.5
            color: Theme.semanticWarn
        }
    }
}
