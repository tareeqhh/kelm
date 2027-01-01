import QtQuick
import Quickshell
import ".."

Scope {
    id: root
    required property var screen

    Variants {
        model: BarRegistry.styles

        delegate: Scope {
            required property var modelData

            LazyLoader {
                id: styleLoader
                active: root.screen !== null && BarState.barStyle === modelData.id
                source: modelData.componentUrl

                onItemChanged: {
                    if (item)
                        item.screen = root.screen;
                }
            }
        }
    }
}
