pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Live screen metrics (Host A: 1366x768 compact, Host B: 1920x1080 standard)
    readonly property var primaryScreen: (Quickshell.screens && Quickshell.screens.length > 0) ? Quickshell.screens[0] : null
    readonly property int screenWidth: primaryScreen ? Math.round(primaryScreen.width) : 1366
    readonly property int screenHeight: primaryScreen ? Math.round(primaryScreen.height) : 768
    readonly property bool isCompact: (screenWidth <= 1440 || screenHeight <= 820)

    // Locked Redesign v2 responsive dimensions (Host A 1366x768 / Host B 1920x1080)
    readonly property int barHeight:           isCompact ? 27 : 29
    readonly property int collapsedPillWidth:  isCompact ? 72 : 78
    readonly property int topGap:              isCompact ? 9  : 11
    readonly property int notchTopGap:         0
    readonly property int orbitDiameter:       isCompact ? 27 : 29
    readonly property int orbitGap:            isCompact ? 6  : 8
    readonly property int innerPadding:        isCompact ? 9  : 10
    readonly property int popoverRadius:       isCompact ? 14 : 16

    readonly property int expandedOrbitWidth:  isCompact ? 210 : 240
    readonly property int expandedOrbitHeight: isCompact ? 76  : 88
    readonly property size expandedOrbitSize:  Qt.size(expandedOrbitWidth, expandedOrbitHeight)

    readonly property int musicCardWidth:      isCompact ? 280 : 320
    readonly property int musicCardHeight:     isCompact ? 110 : 125
    readonly property size musicCardSize:      Qt.size(musicCardWidth, musicCardHeight)

    readonly property int expandedNotchHeight: isCompact ? 40 : 43

    readonly property int ccWidth:             isCompact ? 350 : 400
    readonly property int ccHeight:            isCompact ? 375 : 430
    readonly property size ccSize:             Qt.size(ccWidth, ccHeight)

    readonly property int launcherWidth:       isCompact ? 440 : 500
    readonly property int launcherHeight:      isCompact ? 380 : 440
    readonly property size launcherSize:       Qt.size(launcherWidth, launcherHeight)

    readonly property int pickerWidth:         isCompact ? 1020 : 1160
    readonly property int pickerHeight:        isCompact ? 230  : 265
    readonly property size pickerSize:         Qt.size(pickerWidth, pickerHeight)

    // 5-Card Hybrid Wallpaper Picker (16:9)
    readonly property int wallCardCenterWidth:  isCompact ? 290 : 340
    readonly property int wallCardCenterHeight: isCompact ? 163 : 191
    readonly property size wallCardCenterSize:  Qt.size(wallCardCenterWidth, wallCardCenterHeight)

    readonly property int wallCardNearWidth:    isCompact ? 195 : 225
    readonly property int wallCardNearHeight:   isCompact ? 110 : 127
    readonly property size wallCardNearSize:    Qt.size(wallCardNearWidth, wallCardNearHeight)

    readonly property int wallCardFarWidth:     isCompact ? 140 : 160
    readonly property int wallCardFarHeight:    isCompact ? 79  : 90
    readonly property size wallCardFarSize:     Qt.size(wallCardFarWidth, wallCardFarHeight)

    readonly property int wallCardGap:          isCompact ? 12 : 14

    function metricsFor(w, h) {
        const compact = (Number(w) <= 1440 || Number(h) <= 820);
        return {
            isCompact: compact,
            barHeight: compact ? 27 : 29,
            collapsedPillWidth: compact ? 72 : 78,
            topGap: compact ? 9 : 11,
            notchTopGap: 0,
            orbitDiameter: compact ? 27 : 29,
            orbitGap: compact ? 6 : 8,
            innerPadding: compact ? 9 : 10,
            popoverRadius: compact ? 14 : 16,
            expandedOrbitSize: Qt.size(compact ? 210 : 240, compact ? 76 : 88),
            musicCardSize: Qt.size(compact ? 280 : 320, compact ? 110 : 125),
            expandedNotchHeight: compact ? 40 : 43,
            ccSize: Qt.size(compact ? 350 : 400, compact ? 375 : 430),
            launcherSize: Qt.size(compact ? 440 : 500, compact ? 380 : 440),
            pickerSize: Qt.size(compact ? 1020 : 1160, compact ? 230 : 265),
            wallCardCenterSize: Qt.size(compact ? 290 : 340, compact ? 163 : 191),
            wallCardNearSize: Qt.size(compact ? 195 : 225, compact ? 110 : 127),
            wallCardFarSize: Qt.size(compact ? 140 : 160, compact ? 79 : 90),
            wallCardGap: compact ? 12 : 14
        };
    }

    function forScreen(screen) {
        if (!screen)
            return metricsFor(screenWidth, screenHeight);
        return metricsFor(screen.width, screen.height);
    }
}
