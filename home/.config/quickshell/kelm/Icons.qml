pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // Verified lucide.ttf codepoints
    readonly property string wifi:               "\ue1ae"
    readonly property string wifiOff:            "\ue1af"
    readonly property string wifiLow:            "\ue5f8"
    readonly property string wifiHigh:           "\ue5f7"
    readonly property string wifiZero:           "\ue5f9"

    readonly property string volume:             "\ue1a9"
    readonly property string volume1:            "\ue1aa"
    readonly property string volume2:            "\ue1ab"
    readonly property string volumeX:            "\ue1ac"
    readonly property string volumeOff:          "\ue626"

    readonly property string zap:                "\ue1b4"
    readonly property string plug:               "\ue37f"
    readonly property string batteryCharging:    "\ue054"

    readonly property string bell:               "\ue059"
    readonly property string bellOff:            "\ue05a"
    readonly property string bellDot:            "\ue42b"

    readonly property string play:               "\ue13c"
    readonly property string pause:              "\ue12e"
    readonly property string skipBack:           "\ue15f"
    readonly property string skipForward:        "\ue160"
    readonly property string disc:               "\ue494"

    readonly property string arrowLeft:          "\ue048"
    readonly property string chevronLeft:        "\ue06e"
    readonly property string chevronRight:       "\ue06f"
    readonly property string chevronDown:        "\ue06d"
    readonly property string chevronUp:          "\ue070"
    readonly property string calendar:           "\ue063"

    readonly property string cpu:                "\ue0a9"
    readonly property string memory:             "\ue445"
    readonly property string monitor:            "\ue11d"
    readonly property string camera:             "\ue064"
    readonly property string mic:                "\ue118"
    readonly property string micOff:             "\ue119"
    readonly property string screenShare:        "\ue14f"

    readonly property string check:              "\ue06c"
    readonly property string alertTriangle:      "\ue193"
    readonly property string close:              "\ue1b2"
    readonly property string info:               "\ue0f9"

    readonly property string bluetooth:          "\ue05c"
    readonly property string bluetoothOff:       "\ue1b9"
    readonly property string bluetoothConnected: "\ue1b8"
    readonly property string sliders:            "\ue29a"
    readonly property string layoutGrid:         "\ue0ff"
    readonly property string lock:               "\ue10b"

    // Chat 4 Control Center glyphs (verified against assets/fonts/lucide.ttf)
    readonly property string sun:                "\ue178"
    readonly property string sunMedium:          "\ue2b1"
    readonly property string moon:               "\ue11e"
    readonly property string sparkles:           "\ue412"
    readonly property string droplet:            "\ue0b4"
    readonly property string droplets:           "\ue0b5"
    readonly property string coffee:             "\ue096"
    readonly property string flame:              "\ue0d2"
    readonly property string gamepad:            "\ue0df"
    readonly property string gauge:              "\ue1bf"
    readonly property string leaf:               "\ue2de"
    readonly property string refreshCw:          "\ue145"
    readonly property string headphones:         "\ue0f1"
    readonly property string speaker:            "\ue166"
    readonly property string power:              "\ue140"
    readonly property string settings:           "\ue154"
    readonly property string contrast:           "\ue09d"

    // Waycat.ttf frames: G = resting (0% CPU), A-E = running cycle
    readonly property string waycatIdle: "G"
    readonly property var waycatRunFrames: ["A", "B", "C", "D", "E"]

    // Chat 5 Launcher glyphs (verified against assets/fonts/lucide.ttf)
    readonly property string search:             "\ue151"
    readonly property string terminal:           "\ue181"
    readonly property string globe:              "\ue0e8"
    readonly property string folder:             "\ue0d7"
    readonly property string file:               "\ue0c0"
    readonly property string fileText:           "\ue0cc"
    readonly property string clipboard:          "\ue085"
    readonly property string clipboardList:      "\ue086"
    readonly property string trash:              "\ue18e"
    readonly property string pin:                "\ue259"
    readonly property string pinOff:             "\ue2b6"
    readonly property string pencil:             "\ue1f9"
    readonly property string eye:                "\ue0ba"
    readonly property string eyeOff:             "\ue0bb"
    readonly property string palette:            "\ue1dd"
    readonly property string mousePointer:       "\ue11f"
    readonly property string mousePointer2:      "\ue1c3"
    readonly property string image:              "\ue0f6"
    readonly property string calculator:         "\ue1bc"
    readonly property string appWindow:          "\ue426"
    readonly property string command:            "\ue09a"
    readonly property string hash:               "\ue0ef"
    readonly property string copy:               "\ue09e"
    readonly property string cornerDownLeft:     "\ue0a1"
    readonly property string arrowUpDown:        "\ue37d"
    readonly property string rotateCcw:          "\ue148"
    readonly property string cat:                "\ue38c"
    readonly property string panelTop:           "\ue435"
    readonly property string externalLink:       "\ue0b9"
}
