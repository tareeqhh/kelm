pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // First-class declarative bar style registry (BAR_STYLES_EXTENSIBLE).
    // Includes schematic metadata ready for Chat 5 `kelm -> bar` QML Rectangle ghost previews.
    property var styles: [
        {
            id: "orbit",
            label: "Orbit",
            subtitle: "3-module reactive island",
            height: 28,
            topMargin: 5,
            exclusiveZone: 33,
            componentUrl: Qt.resolvedUrl("OrbitBar.qml"),
            controlCenterLayout: "compact-drawer",
            schematic: {
                kind: "segmented-island",
                alignment: "top-center",
                segments: [
                    { role: "left-circle",  w: 0.08, h: 0.85, radius: 1.0 },
                    { role: "center-pill",  w: 0.28, h: 0.85, radius: 1.0 },
                    { role: "right-circle", w: 0.08, h: 0.85, radius: 1.0 }
                ],
                gap: 0.03
            }
        },
        {
            id: "single",
            label: "Single",
            subtitle: "Unified dynamic capsule",
            height: 28,
            topMargin: 5,
            exclusiveZone: 33,
            componentUrl: Qt.resolvedUrl("SingleBar.qml"),
            controlCenterLayout: "wide-dashboard",
            schematic: {
                kind: "unified-capsule",
                alignment: "top-center",
                segments: [
                    { role: "capsule", w: 0.72, h: 0.85, radius: 1.0 }
                ],
                gap: 0.0
            }
        }
    ]

    function hasStyle(styleId) {
        for (let i = 0; i < styles.length; ++i) {
            if (styles[i].id === styleId)
                return true;
        }
        return false;
    }

    function descriptorFor(styleId) {
        for (let i = 0; i < styles.length; ++i) {
            if (styles[i].id === styleId)
                return styles[i];
        }
        return styles[0];
    }

    function nextStyle(currentId) {
        for (let i = 0; i < styles.length; ++i) {
            if (styles[i].id === currentId)
                return styles[(i + 1) % styles.length].id;
        }
        return styles[0].id;
    }

    function registerStyle(descriptor) {
        if (!descriptor || !descriptor.id || !descriptor.componentUrl)
            return false;
        const copy = styles.slice();
        let replaced = false;
        for (let i = 0; i < copy.length; ++i) {
            if (copy[i].id === descriptor.id) {
                copy[i] = descriptor;
                replaced = true;
                break;
            }
        }
        if (!replaced)
            copy.push(descriptor);
        styles = copy;
        return true;
    }

    function listJson() {
        const out = [];
        for (let i = 0; i < styles.length; ++i) {
            const s = styles[i];
            out.push({
                id: s.id,
                label: s.label,
                subtitle: s.subtitle,
                height: s.height,
                topMargin: s.topMargin,
                exclusiveZone: s.exclusiveZone,
                controlCenterLayout: s.controlCenterLayout,
                schematic: s.schematic
            });
        }
        return JSON.stringify(out);
    }
}
