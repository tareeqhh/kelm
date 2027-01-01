pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."

Singleton {
    id: root

    // Refcounted mixer tracking: 0 extra tracked objects while audio drawer/SoundPage closed
    property int mixerUsers: 0

    readonly property real maxVolume: 1.2

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    PwObjectTracker {
        objects: {
            if (root.mixerUsers <= 0 || !Pipewire.nodes)
                return [];
            const all = Pipewire.nodes.values || [];
            const out = [];
            for (let i = 0; i < all.length; ++i) {
                const n = all[i];
                if (!n)
                    continue;
                if ((n.type & PwNodeType.Audio) === PwNodeType.Audio)
                    out.push(n);
            }
            return out;
        }
    }

    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource
    readonly property bool sinkReady: Boolean(defaultSink && defaultSink.ready && defaultSink.audio)
    readonly property bool sourceReady: Boolean(defaultSource && defaultSource.ready && defaultSource.audio)

    readonly property real volume: sinkReady ? Math.max(0.0, Number(defaultSink.audio.volume) || 0.0) : 0.0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: sinkReady ? Boolean(defaultSink.audio.muted) : false
    readonly property bool overboosted: volumePercent > 100

    readonly property real micVolume: sourceReady ? Math.max(0.0, Number(defaultSource.audio.volume) || 0.0) : 0.0
    readonly property int micPercent: Math.round(micVolume * 100)
    readonly property bool micMuted: sourceReady ? Boolean(defaultSource.audio.muted) : false

    readonly property string sinkName: {
        if (!defaultSink)
            return "No Output";
        return String(defaultSink.nickname || defaultSink.description || defaultSink.name || "Output");
    }

    readonly property string sourceName: {
        if (!defaultSource)
            return "No Input";
        return String(defaultSource.nickname || defaultSource.description || defaultSource.name || "Input");
    }

    readonly property var outputSinks: {
        if (mixerUsers <= 0 || !Pipewire.nodes)
            return [];
        const all = Pipewire.nodes.values || [];
        const res = [];
        for (let i = 0; i < all.length; ++i) {
            const n = all[i];
            if (!n || !n.ready)
                continue;
            if (n.isSink && !n.isStream && (n.type & PwNodeType.Audio) === PwNodeType.Audio)
                res.push(n);
        }
        return res;
    }

    readonly property var inputSources: {
        if (mixerUsers <= 0 || !Pipewire.nodes)
            return [];
        const all = Pipewire.nodes.values || [];
        const res = [];
        for (let i = 0; i < all.length; ++i) {
            const n = all[i];
            if (!n || !n.ready)
                continue;
            const props = n.properties || {};
            const mc = String(props["media.class"] || "");
            if (!n.isSink && !n.isStream && (mc === "Audio/Source" || (n.type & PwNodeType.AudioSource) === PwNodeType.AudioSource))
                res.push(n);
        }
        return res;
    }

    readonly property var appStreams: {
        if (mixerUsers <= 0 || !Pipewire.nodes)
            return [];
        const all = Pipewire.nodes.values || [];
        const res = [];
        for (let i = 0; i < all.length; ++i) {
            const n = all[i];
            if (!n || !n.ready || !n.audio)
                continue;
            const props = n.properties || {};
            const mc = String(props["media.class"] || "");
            if (n.isStream && (mc === "Stream/Output/Audio" || (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream))
                res.push(n);
        }
        return res;
    }

    function acquireMixer() {
        mixerUsers += 1;
    }

    function releaseMixer() {
        mixerUsers = Math.max(0, mixerUsers - 1);
    }

    function setVolume(vol) {
        const clamped = Math.max(0.0, Math.min(maxVolume, Number(vol) || 0.0));
        if (sinkReady) {
            defaultSink.audio.volume = clamped;
        } else {
            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.2", "@DEFAULT_AUDIO_SINK@", clamped.toFixed(2)]);
        }
        return clamped;
    }

    function setVolumePercent(pct) {
        return setVolume((Number(pct) || 0) / 100.0);
    }

    function stepVolume(deltaPct) {
        const nextPct = Math.max(0, Math.min(120, Math.round((volumePercent + deltaPct) / 5) * 5));
        return setVolumePercent(nextPct);
    }

    function toggleMute() {
        if (sinkReady) {
            const next = !defaultSink.audio.muted;
            defaultSink.audio.muted = next;
            ActionReceipt.show(next ? "Muted" : "Unmuted", next ? "warn" : "ok");
        } else {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
        }
    }

    function setMicVolume(vol) {
        const clamped = Math.max(0.0, Math.min(1.0, Number(vol) || 0.0));
        if (sourceReady) {
            defaultSource.audio.volume = clamped;
        } else {
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", clamped.toFixed(2)]);
        }
    }

    function toggleMicMute() {
        if (sourceReady) {
            const next = !defaultSource.audio.muted;
            defaultSource.audio.muted = next;
            ActionReceipt.show(next ? "Mic · Muted" : "Mic · Live", next ? "warn" : "ok");
        } else {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
        }
    }

    function setDefaultSink(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSink = node;
        ActionReceipt.show("Output · " + (node.nickname || node.description || node.name), "accent");
    }

    function setDefaultSource(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSource = node;
        ActionReceipt.show("Input · " + (node.nickname || node.description || node.name), "accent");
    }

    function setNodeVolume(node, vol) {
        if (!node || !node.audio)
            return;
        node.audio.volume = Math.max(0.0, Math.min(maxVolume, Number(vol) || 0.0));
    }

    function toggleNodeMute(node) {
        if (!node || !node.audio)
            return;
        node.audio.muted = !node.audio.muted;
    }

    function statusJson() {
        const props = (defaultSink && defaultSink.properties) ? defaultSink.properties : {};
        return JSON.stringify({
            ready: sinkReady,
            sink: sinkName,
            sink_id: defaultSink ? defaultSink.id : -1,
            api_bluez: String(props["device.api"] || "").indexOf("bluez") !== -1,
            volume: Number(volume.toFixed(3)),
            volume_pct: volumePercent,
            muted: muted,
            overboosted: overboosted,
            mic_pct: micPercent,
            mic_muted: micMuted,
            mixer_users: mixerUsers
        });
    }
}
