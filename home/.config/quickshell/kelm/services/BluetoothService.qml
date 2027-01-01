pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import ".."

Singleton {
    id: root

    // Strictly refcounted discovery gate: adapter.discovering ONLY while BluetoothPage open && powered
    property int discoveryUsers: 0

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: Boolean(adapter)
    readonly property bool powered: Boolean(adapter && adapter.enabled)
    readonly property bool discovering: Boolean(adapter && adapter.discovering)

    readonly property var deviceList: {
        const raw = Bluetooth.devices ? Bluetooth.devices.values : [];
        const list = [];
        for (let i = 0; i < raw.length; ++i) {
            const d = raw[i];
            if (!d)
                continue;
            const label = String(d.name || d.deviceName || d.address || "Device");
            if (label.length === 0)
                continue;
            list.push(d);
        }
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            return String(a.name || a.deviceName || "").localeCompare(String(b.name || b.deviceName || ""));
        });
        return list;
    }

    readonly property var connectedDevices: {
        const out = [];
        for (let i = 0; i < deviceList.length; ++i) {
            if (deviceList[i] && deviceList[i].connected)
                out.push(deviceList[i]);
        }
        return out;
    }

    readonly property string summaryLabel: {
        if (!available)
            return "Unavailable";
        if (!powered)
            return "Off";
        if (connectedDevices.length === 1)
            return String(connectedDevices[0].name || connectedDevices[0].deviceName || "Connected");
        if (connectedDevices.length > 1)
            return connectedDevices.length + " Connected";
        return "On";
    }

    function _scheduleDiscoverySync() {
        discoverySyncTimer.restart();
    }

    function _applyDiscovery() {
        if (!adapter)
            return;
        const want = (discoveryUsers > 0) && adapter.enabled;
        if (adapter.discovering !== want)
            adapter.discovering = want;
    }

    Timer {
        id: discoverySyncTimer
        interval: 140
        repeat: false
        running: false
        onTriggered: root._applyDiscovery()
    }

    onDiscoveryUsersChanged: _scheduleDiscoverySync()
    onAdapterChanged: _scheduleDiscoverySync()
    onPoweredChanged: _scheduleDiscoverySync()

    Component.onDestruction: {
        discoverySyncTimer.stop();
        discoveryUsers = 0;
        if (adapter && adapter.discovering)
            adapter.discovering = false;
    }

    function acquireDiscovery() {
        discoveryUsers += 1;
        _scheduleDiscoverySync();
    }

    function releaseDiscovery() {
        discoveryUsers = Math.max(0, discoveryUsers - 1);
        _scheduleDiscoverySync();
    }

    function togglePower() {
        if (!adapter) {
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
            ActionReceipt.show("Bluetooth · Unblocking", "info");
            return;
        }
        const next = !adapter.enabled;
        if (next)
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
        adapter.enabled = next;
        ActionReceipt.show(next ? "Bluetooth · On" : "Bluetooth · Off", next ? "accent" : "info");
    }

    function toggleDevice(dev) {
        if (!dev)
            return;
        if (dev.connected) {
            dev.disconnect();
            ActionReceipt.show("BT · Disconnecting", "info");
        } else if (dev.paired) {
            dev.connect();
            ActionReceipt.show("BT · Connecting", "accent");
        } else {
            dev.pair();
            ActionReceipt.show("BT · Pairing", "accent");
        }
    }

    function forgetDevice(dev) {
        if (!dev)
            return;
        dev.forget();
        ActionReceipt.show("BT · Removed", "info");
    }

    function batteryPercent(dev) {
        if (!dev || !dev.batteryAvailable)
            return -1;
        const b = Number(dev.battery);
        if (isNaN(b) || b < 0)
            return -1;
        return b <= 1.0 ? Math.round(b * 100) : Math.round(b);
    }

    function statusJson() {
        return JSON.stringify({
            available: available,
            powered: powered,
            discovering: discovering,
            discovery_users: discoveryUsers,
            connected_count: connectedDevices.length
        });
    }
}
