pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
    id: root

    // --- Event-driven PipeWire default sink & source (zero polling) ---
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property var audioSource: Pipewire.defaultAudioSource
    readonly property bool audioReady: Boolean(audioSink && audioSink.ready && audioSink.audio)
    readonly property real volume: audioReady ? Math.max(0, Number(audioSink.audio.volume) || 0) : 0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: audioReady ? Boolean(audioSink.audio.muted) : false
    readonly property bool micMuted: Boolean(audioSource && audioSource.ready && audioSource.audio && audioSource.audio.muted)

    property double _lastScrollMs: 0

    function stepVolume(deltaPct) {
        const now = Date.now();
        if (now - _lastScrollMs < 50)
            return;
        _lastScrollMs = now;

        const step = deltaPct / 100.0;
        if (audioReady) {
            const next = Math.max(0.0, Math.min(1.2, Math.round((volume + step) * 20) / 20));
            audioSink.audio.volume = next;
        } else {
            const sign = deltaPct >= 0 ? "+" : "-";
            const mag = Math.abs(deltaPct) + "%" + sign;
            if (deltaPct >= 0)
                Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.2", "@DEFAULT_AUDIO_SINK@", mag]);
            else
                Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", mag]);
        }
    }

    function toggleMute() {
        if (audioReady) {
            const next = !audioSink.audio.muted;
            audioSink.audio.muted = next;
            ActionReceipt.show(next ? "Muted" : "Unmuted", next ? "warn" : "ok");
        } else {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
            ActionReceipt.show("Audio Mute", "info");
        }
    }

    // --- Event-driven PipeWire Privacy tracking (zero cam-watch, zero polling) ---
    readonly property var privacyState: {
        let screen = false;
        let camera = false;
        let mic = false;
        const nodes = Pipewire.nodes ? Pipewire.nodes.values : [];
        for (let i = 0; i < nodes.length; ++i) {
            const n = nodes[i];
            if (!n || !n.ready)
                continue;
            const props = n.properties || {};
            const mclass = String(props["media.class"] || "");
            const appName = (String(props["application.name"] || "") + " " + String(n.name || "") + " " + String(props["media.name"] || "")).toLowerCase();

            if (mclass === "Stream/Input/Audio" || ((n.type & PwNodeType.AudioInStream) === PwNodeType.AudioInStream && n.isStream)) {
                // Ignore monitor/loopback internal capture streams where possible
                if (String(props["stream.capture.sink"] || "") !== "true")
                    mic = true;
            } else if (mclass === "Stream/Input/Video") {
                if (appName.indexOf("portal") !== -1 || appName.indexOf("screen") !== -1 || appName.indexOf("cast") !== -1 || appName.indexOf("obs") !== -1 || appName.indexOf("wf-recorder") !== -1)
                    screen = true;
                else
                    camera = true;
            }
        }
        return { screen: screen, camera: camera, mic: mic, any: (screen || camera || mic) };
    }

    // --- Event-driven Network status (read-only; scannerEnabled never touched here) ---
    readonly property var networkInfo: {
        const devs = Networking.devices ? Networking.devices.values : [];
        let wiredConn = false;
        let wifiConn = false;
        let wifiDevName = "";
        let wiredDevName = "";
        for (let i = 0; i < devs.length; ++i) {
            const d = devs[i];
            if (!d)
                continue;
            const isConn = d.connected || d.state === ConnectionState.Connected;
            if (d.type === DeviceType.Wired) {
                wiredDevName = d.name || "";
                if (isConn)
                    wiredConn = true;
            } else if (d.type === DeviceType.Wifi) {
                wifiDevName = d.name || "";
                if (isConn)
                    wifiConn = true;
            }
        }
        return {
            connected: wiredConn || wifiConn,
            wired: wiredConn,
            wifi: wifiConn,
            wifiEnabled: Boolean(Networking.wifiEnabled),
            name: wiredConn ? wiredDevName : wifiDevName
        };
    }

    // --- Event-driven Battery (UPower displayDevice) ---
    readonly property var batDev: UPower.displayDevice
    readonly property bool hasBattery: Boolean(batDev && batDev.ready && batDev.isPresent && (batDev.isLaptopBattery || batDev.energyCapacity > 0 || batDev.percentage > 0))
    readonly property real batteryPercent: {
        if (!hasBattery)
            return 1.0;
        const p = Number(batDev.percentage);
        if (isNaN(p))
            return 1.0;
        return p > 1.0 ? Math.min(1.0, p / 100.0) : Math.max(0.0, p);
    }
    readonly property int batteryInt: Math.round(batteryPercent * 100)
    readonly property bool batteryCharging: Boolean(hasBattery && batDev.state === UPowerDeviceState.Charging)
    readonly property bool batteryFull: Boolean(hasBattery && (batDev.state === UPowerDeviceState.FullyCharged || batteryInt >= 100))
    readonly property bool batteryPlugged: Boolean(hasBattery && (batDev.state === UPowerDeviceState.Charging || batDev.state === UPowerDeviceState.FullyCharged || batDev.state === UPowerDeviceState.PendingCharge))

    readonly property color batteryColor: {
        if (!hasBattery)
            return Theme.textPrimary;
        if (batteryPlugged)
            return Theme.semanticOk;
        if (batteryInt <= 10)
            return Theme.semanticDanger;
        if (batteryInt <= 20)
            return Theme.semanticWarn;
        return Theme.textPrimary;
    }

    // --- Event-driven MPRIS active player (native MPRIS only, zero polling) ---
    readonly property var activePlayer: {
        const list = Mpris.players ? Mpris.players.values : [];
        if (!list || list.length === 0)
            return null;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].playbackState === MprisPlaybackState.Playing)
                return list[i];
        }
        return list[0] || null;
    }
    readonly property bool mediaPlaying: Boolean(activePlayer && activePlayer.playbackState === MprisPlaybackState.Playing)
    readonly property string mediaTitle: activePlayer ? String(activePlayer.trackTitle || "") : ""
    readonly property string mediaArtist: activePlayer ? String(activePlayer.trackArtist || "") : ""
    readonly property string mediaArtUrl: activePlayer ? String(activePlayer.trackArtUrl || "") : ""

    function mediaTogglePlay() {
        if (activePlayer && activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying();
        } else if (activePlayer) {
            if (mediaPlaying && activePlayer.canPause)
                activePlayer.pause();
            else if (activePlayer.canPlay)
                activePlayer.play();
        }
    }

    function mediaNext() {
        if (activePlayer && activePlayer.canGoNext)
            activePlayer.next();
    }

    function mediaPrev() {
        if (activePlayer && activePlayer.canGoPrevious)
            activePlayer.previous();
    }

    // --- Hyprland workspace helper ---
    readonly property int activeWorkspaceId: {
        const ws = Hyprland.focusedWorkspace;
        return ws ? ws.id : 1;
    }

    function focusWorkspace(wsId) {
        if (wsId >= 1)
            Hyprland.dispatch("workspace " + wsId);
    }

    // --- Clean minimal Chat 4 / Chat 5 / Chat 7 integration hooks (no-op safe) ---
    signal controlCenterRequested(string layoutHint)
    signal launcherRequested(string modeHint)
    signal notificationHistoryRequested()
    signal powerMenuRequested()

    property bool controlCenterAvailable: false
    property bool launcherAvailable: false
    property bool notificationsAvailable: false
    property bool powerMenuAvailable: false

    function openControlCenter(layoutHint) {
        controlCenterRequested(layoutHint || BarState.barStyle);
        if (!controlCenterAvailable)
            ActionReceipt.show("Control Center · Chat 4", "info");
    }

    function openLauncher(modeHint) {
        launcherRequested(modeHint || "apps");
        if (!launcherAvailable)
            ActionReceipt.show("Launcher · Chat 5", "info");
    }

    function openNotificationHistory() {
        notificationHistoryRequested();
        if (!notificationsAvailable)
            ActionReceipt.show("Notifications · Chat 7", "info");
    }

    function openPowerMenu() {
        powerMenuRequested();
        if (!powerMenuAvailable)
            ActionReceipt.show("Power Menu · Chat 7", "info");
    }
}
