pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Redesign v2 canonical dark obsidian shell surfaces (opaque #RRGGBB; alpha applied at render)
    readonly property color surfaceFloating:  "#0A0B0E"
    readonly property color surfaceNotch:     "#08090B"
    readonly property color surfaceElevated:  "#131418"
    readonly property color surfaceSelection: themeData.surface_selection
    readonly property color surfaceBg:        themeData.surface_bg
    readonly property color borderHairline:   themeData.border_hairline
    readonly property color borderBlurOff:    "#303030"

    // Fixed semantic tokens (immutable across all 13 themes)
    readonly property color semanticOk:       "#4CCCA4"
    readonly property color semanticWarn:     "#E8AC4C"
    readonly property color semanticDanger:   "#F07070"
    readonly property color semanticInfo:     "#6CB4EC"

    // Theme-aware borders & text ladder
    readonly property color borderSubtle:     themeData.border_subtle
    readonly property color borderDefault:    themeData.border_default
    readonly property color borderStrong:     themeData.border_strong
    readonly property color textPrimary:      themeData.text_primary
    readonly property color textSecondary:    themeData.text_secondary
    readonly property color textMuted:        themeData.text_muted
    readonly property color textDisabled:     themeData.text_disabled

    // Redesign v2 Typography (SF Compact Display + SF Compact Text + tabular numerals)
    readonly property string fontDisplay:         "SF Compact Display"
    readonly property string fontUi:              "SF Compact Text"
    readonly property string fontMono:            "Monaspace Neon"
    readonly property string fontSymbols:         "Symbols Nerd Font Mono"
    readonly property string fontWaycat:          "Waycat"
    readonly property string fontIcons:           "lucide"
    readonly property real   fontDisplayTracking: -0.4
    readonly property int    fontHeroWeight:      Font.Black
    readonly property int    fontHeadingWeight:   Font.DemiBold
    readonly property int    fontUiWeight:        Font.Medium
    readonly property var    tabularFeatures:     ({ "tnum": 1 })

    // LEGACY ALIAS — prune in 6B-6G (keeps Chat 3-5 shell compiling & runnable on Host A)
    readonly property string fontSans:      fontUi
    readonly property color  surfaceVoid:   surfaceFloating
    readonly property color  surfaceBase:   surfaceFloating
    readonly property color  surfaceCard:   surfaceElevated
    readonly property color  surfacePopup:  "#1A1C22"
    readonly property color  surfaceHover:  surfaceSelection

    // Motion tokens (100-175ms, zero overshoot)
    readonly property int animMicro: 100
    readonly property int animClose: 120
    readonly property int animFast:  140
    readonly property int animPop:   165
    readonly property int animMove:  175

    // Blur ON/OFF surface contract (BlurController two-phase handshake)
    property bool blurEnabled: true
    readonly property real alphaBase:  blurEnabled ? 0.82 : 1.00
    readonly property real alphaCard:  blurEnabled ? 0.86 : 1.00
    readonly property real alphaPopup: blurEnabled ? 0.88 : 1.00
    readonly property real alphaHover: blurEnabled ? 0.92 : 1.00
    readonly property int outerBorderWidth: blurEnabled ? 0 : 1
    readonly property color outerBorderColor: borderBlurOff

    // Dynamic 13-theme tokens loaded strictly via FileView + JsonAdapter (watchChanges = false)
    readonly property string themeName:       themeData.theme_name
    readonly property string themeLabel:      themeData.theme_label
    readonly property bool   adaptiveMode:    themeData.adaptive
    readonly property string barStyle:        themeData.bar_style
    readonly property color  accentPrimary:   themeData.accent_primary
    readonly property color  accentSecondary: themeData.accent_secondary
    readonly property color  accentMuted:     themeData.accent_muted
    readonly property color  accentOn:        themeData.accent_on
    readonly property var    swatches:        themeData.swatches
    readonly property string accentName:      themeData.accent_name
    readonly property string accentMode:      themeData.accent_mode
    readonly property string generation:      themeData.generation
    readonly property string wallpaperPath:   themeData.wallpaper
    readonly property bool   themeLoaded:     themeFile.loaded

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
            schema: 2,
            loaded: root.themeLoaded,
            watchFiles: Quickshell.watchFiles,
            generation: root.generation,
            theme_name: root.themeName,
            theme_label: root.themeLabel,
            adaptive: root.adaptiveMode,
            bar_style: root.barStyle,
            accent_mode: root.accentMode,
            accent_name: root.accentName,
            accent_primary: String(root.accentPrimary).toUpperCase(),
            accent_secondary: String(root.accentSecondary).toUpperCase(),
            accent_muted: String(root.accentMuted).toUpperCase(),
            accent_on: String(root.accentOn).toUpperCase(),
            blur_enabled: root.blurEnabled,
            fonts: {
                display: root.fontDisplay,
                ui: root.fontUi,
                mono: root.fontMono
            },
            shell_surfaces: [
                String(root.surfaceFloating).toUpperCase(),
                String(root.surfaceNotch).toUpperCase(),
                String(root.surfaceElevated).toUpperCase()
            ]
        });
    }

    FileView {
        id: themeFile
        path: root.themeJsonPath
        watchChanges: false
        blockLoading: true

        adapter: JsonAdapter {
            id: themeData
            property int    schema: 2
            property string generation: "fallback"
            property string theme_name: "anime"
            property string theme_label: "Anime"
            property string accent_mode: "theme"
            property string accent_name: "anime"
            property bool   adaptive: false
            property string bar_style: "orbit"
            property string wallpaper: ""
            property string surface_floating: "#0A0B0E"
            property string surface_notch: "#08090B"
            property string surface_elevated: "#131418"
            property string surface_selection: "#1C2230"
            property string surface_bg: "#0A0B0E"
            property string border_hairline: "#232838"
            property string border_blur_off: "#303030"
            property string border_subtle: "#232838"
            property string border_default: "#343D54"
            property string border_strong: "#5C6275"
            property string text_primary: "#EEF2FA"
            property string text_secondary: "#C2CBE0"
            property string text_muted: "#8F9BB5"
            property string text_disabled: "#626878"
            property string accent_primary: "#89B4FA"
            property string accent_secondary: "#7DCFFF"
            property string accent_muted: "#1F293D"
            property string accent_on: "#0A0B0E"
            property list<string> swatches: ["#0A0B0E", "#131418", "#89B4FA", "#7DCFFF", "#B4BEFE", "#EEF2FA"]
        }

        onLoaded: {
            root.themeReloaded();
        }
    }
}
