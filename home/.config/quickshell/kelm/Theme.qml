pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Immutable Pure Neutral Obsidian surfaces (never mutated by accent swaps)
    readonly property color surfaceVoid:    "#0C0C0C"
    readonly property color surfaceBase:    "#141414"
    readonly property color surfaceCard:    "#1C1C1C"
    readonly property color surfacePopup:   "#242424"
    readonly property color surfaceHover:   "#2C2C2C"

    readonly property color borderSubtle:   "#303030"
    readonly property color borderDefault:  "#404040"
    readonly property color borderStrong:   "#707070"

    readonly property color textPrimary:    "#ECECEC"
    readonly property color textSecondary:  "#C4C4C4"
    readonly property color textMuted:      "#A0A0A0"
    readonly property color textDisabled:   "#6C6C6C"

    readonly property color semanticOk:     "#4CCCA4"
    readonly property color semanticWarn:   "#E8AC4C"
    readonly property color semanticDanger: "#F07070"
    readonly property color semanticInfo:   "#6CB4EC"

    // Typography tokens
    readonly property string fontSans:    "Inter"
    readonly property string fontMono:    "Monaspace Neon"
    readonly property string fontSymbols: "Symbols Nerd Font Mono"
    readonly property string fontWaycat:  "Waycat"
    readonly property string fontIcons:   "lucide"

    // Motion tokens (Pass 1/2 locked: 100-175ms, zero overshoot)
    readonly property int animMicro: 100
    readonly property int animClose: 120
    readonly property int animFast:  140
    readonly property int animPop:   165
    readonly property int animMove:  175

    // Blur ON/OFF surface contract (Pass 2 §1.2)
    property bool blurEnabled: true
    readonly property real alphaBase:  blurEnabled ? 0.82 : 1.00
    readonly property real alphaCard:  blurEnabled ? 0.86 : 1.00
    readonly property real alphaPopup: blurEnabled ? 0.88 : 1.00
    readonly property real alphaHover: blurEnabled ? 0.92 : 1.00
    readonly property int outerBorderWidth: blurEnabled ? 0 : 1
    readonly property color outerBorderColor: borderSubtle

    // Dynamic accent tokens loaded strictly via FileView + JsonAdapter (watchChanges = false)
    readonly property color accentPrimary:  accentData.accent_primary
    readonly property color accentMuted:    accentData.accent_muted
    readonly property color accentOn:       accentData.accent_on
    readonly property string accentName:    accentData.accent_name
    readonly property string accentMode:    accentData.accent_mode
    readonly property string generation:    accentData.generation
    readonly property string wallpaperPath: accentData.wallpaper
    readonly property bool themeLoaded:     themeFile.loaded

    readonly property string themeJsonPath: {
        const stateHome = Quickshell.env("XDG_STATE_HOME");
        const base = (stateHome && stateHome.length > 0)
            ? stateHome
            : (Quickshell.env("HOME") + "/.local/state");
        return base + "/kelm/generated/theme.json";
    }

    signal themeReloaded()

    function withAlpha(col, a) {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    function reload() {
        themeFile.reload();
    }

    function statusJson() {
        return JSON.stringify({
            loaded: root.themeLoaded,
            watchFiles: Quickshell.watchFiles,
            generation: root.generation,
            accent_mode: root.accentMode,
            accent_name: root.accentName,
            accent_primary: String(root.accentPrimary).toUpperCase(),
            accent_muted: String(root.accentMuted).toUpperCase(),
            accent_on: String(root.accentOn).toUpperCase(),
            blur_enabled: root.blurEnabled,
            surfaces: [
                String(root.surfaceVoid).toUpperCase(),
                String(root.surfaceBase).toUpperCase(),
                String(root.surfaceCard).toUpperCase(),
                String(root.surfacePopup).toUpperCase(),
                String(root.surfaceHover).toUpperCase()
            ]
        });
    }

    FileView {
        id: themeFile
        path: root.themeJsonPath
        watchChanges: false
        blockLoading: true

        adapter: JsonAdapter {
            id: accentData
            property string generation: "fallback"
            property string accent_mode: "preset"
            property string accent_name: "silver"
            property string wallpaper: ""
            property string accent_primary: "#D4D4D8"
            property string accent_muted: "#2E2E32"
            property string accent_on: "#0C0C0C"
        }

        onLoaded: {
            root.themeReloaded();
        }
    }
}
