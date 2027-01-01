pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import ".."

Singleton {
    id: root

    // Strictly refcounted scan gate: scannerEnabled is ONLY true while WifiPage is open
    property int scanUsers: 0
    property bool busy: false
    property string lastError: ""

    readonly property bool wifiEnabled: Boolean(Networking.wifiEnabled)
    readonly property bool wifiHardwareEnabled: Boolean(Networking.wifiHardwareEnabled)

    readonly property var wifiDevice: {
        const devs = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devs.length; ++i) {
            if (devs[i] && devs[i].type === DeviceType.Wifi)
                return devs[i];
        }
        return null;
    }

    readonly property var wiredDevice: {
        const devs = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devs.length; ++i) {
            if (devs[i] && devs[i].type === DeviceType.Wired)
                return devs[i];
        }
        return null;
    }

    readonly property bool wiredConnected: Boolean(wiredDevice && (wiredDevice.connected || wiredDevice.state === ConnectionState.Connected))
    readonly property bool wifiConnected: Boolean(wifiDevice && (wifiDevice.connected || wifiDevice.state === ConnectionState.Connected))

    readonly property string activeSsid: {
        if (wifiDevice && wifiDevice.networks) {
            const nets = wifiDevice.networks.values || [];
            for (let i = 0; i < nets.length; ++i) {
                if (nets[i] && (nets[i].connected || nets[i].state === ConnectionState.Connected))
                    return String(nets[i].name || "");
            }
        }
        return "";
    }

    readonly property string summaryLabel: {
        if (wiredConnected)
            return "Ethernet";
        if (!wifiEnabled)
            return "Off";
        if (activeSsid.length > 0)
            return activeSsid;
        return wifiConnected ? "Connected" : "Disconnected";
    }

    readonly property var sortedNetworks: {
        if (!wifiDevice || !wifiDevice.networks)
            return [];
        const raw = wifiDevice.networks.values || [];
        const seen = {};
        const list = [];
        for (let i = 0; i < raw.length; ++i) {
            const n = raw[i];
            if (!n || !n.name || n.name.length === 0)
                continue;
            const sig = n.signalStrength <= 1.0 ? Math.round(n.signalStrength * 100) : Math.round(n.signalStrength);
            const existing = seen[n.name];
            if (!existing || sig > existing.signal || n.connected) {
                seen[n.name] = {
                    name: String(n.name),
                    connected: Boolean(n.connected || n.state === ConnectionState.Connected),
                    connecting: Boolean(n.state === ConnectionState.Connecting),
                    known: Boolean(n.known),
                    signal: Math.max(0, Math.min(100, sig)),
                    secured: n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe,
                    rawObj: n
                };
            }
        }
        for (const k in seen)
            list.push(seen[k]);
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signal - a.signal;
        });
        return list;
    }

    function _syncScanner() {
        if (wifiDevice) {
            const want = (scanUsers > 0) && wifiEnabled;
            if (wifiDevice.scannerEnabled !== want)
                wifiDevice.scannerEnabled = want;
        }
    }

    onScanUsersChanged: _syncScanner()
    onWifiDeviceChanged: _syncScanner()
    onWifiEnabledChanged: _syncScanner()

    Component.onDestruction: {
        scanUsers = 0;
        if (wifiDevice && wifiDevice.scannerEnabled)
            wifiDevice.scannerEnabled = false;
    }

    function acquireScan() {
        scanUsers += 1;
        _syncScanner();
    }

    function releaseScan() {
        scanUsers = Math.max(0, scanUsers - 1);
        _syncScanner();
    }

    function requestRescan() {
        if (!wifiEnabled || scanUsers <= 0)
            return;
        Quickshell.execDetached(["nmcli", "device", "wifi", "rescan"]);
    }

    function toggleWifi() {
        const next = !wifiEnabled;
        Networking.wifiEnabled = next;
        ActionReceipt.show(next ? "Wi-Fi · On" : "Wi-Fi · Off", next ? "accent" : "info");
    }

    // Hybrid write path via nmcli (avoids Quickshell #802 disconnect-reconnect loop)
    function connectNetwork(ssid, password, isKnown) {
        if (!ssid || ssid.length === 0 || busy)
            return;
        lastError = "";
        busy = true;
        if (password && password.length > 0) {
            nmActionProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", password];
        } else if (isKnown) {
            nmActionProc.command = ["nmcli", "connection", "up", "id", ssid];
        } else {
            nmActionProc.command = ["nmcli", "device", "wifi", "connect", ssid];
        }
        nmActionProc.actionLabel = "Wi-Fi · " + ssid;
        nmActionProc.running = true;
    }

    function disconnectWifi() {
        if (!wifiDevice || busy)
            return;
        lastError = "";
        busy = true;
        nmActionProc.command = ["nmcli", "device", "disconnect", wifiDevice.name];
        nmActionProc.actionLabel = "Wi-Fi · Disconnected";
        nmActionProc.running = true;
    }

    function forgetNetwork(ssid) {
        if (!ssid || ssid.length === 0 || busy)
            return;
        lastError = "";
        busy = true;
        nmActionProc.command = ["nmcli", "connection", "delete", "id", ssid];
        nmActionProc.actionLabel = "Forgot · " + ssid;
        nmActionProc.running = true;
    }

    Process {
        id: nmActionProc
        property string actionLabel: ""
        stderr: SplitParser {
            onRead: data => {
                const s = String(data || "").trim();
                if (s.length > 0)
                    root.lastError = s;
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.busy = false;
            if (exitCode === 0)
                ActionReceipt.show(actionLabel, "ok");
            else
                ActionReceipt.show("Wi-Fi · Failed", "danger");
        }
    }

    function statusJson() {
        return JSON.stringify({
            wifi_enabled: wifiEnabled,
            wifi_connected: wifiConnected,
            wired_connected: wiredConnected,
            ssid: activeSsid,
            scan_users: scanUsers,
            scanner_enabled: wifiDevice ? Boolean(wifiDevice.scannerEnabled) : false
        });
    }
}
