pragma Singleton
// NetworkService.qml — NetworkManager via Quickshell.Networking, Wi-Fi and wired.
//
// Throughput comes from /proc/net/dev (diffed once a second) for whichever
// interface is carrying traffic: wired when it has a link, otherwise Wi-Fi.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: root

    readonly property var _devices: Networking.devices.values
    readonly property var wifiDev: _devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wiredDev: Demo.enabled ? null : _devices.find(d => d.type === DeviceType.Wired && d.hasLink) || null

    readonly property bool wifiEnabled: Demo.enabled ? Demo.wifiOn : Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled
    function setWifiEnabled(on) { if (Demo.enabled) Demo.wifiOn = on; else Networking.wifiEnabled = on }

    // Sorted: connected first, then known, then by signal.
    readonly property var networks: {
        if (!wifiDev && !Demo.enabled) return []
        var list = (Demo.enabled ? Demo.wifiNetworks : wifiDev.networks.values).slice()
        list.sort((a, b) => (b.connected - a.connected) || (b.known - a.known)
                            || (b.signalStrength - a.signalStrength))
        return list
    }
    readonly property var activeNet: networks.find(n => n.connected) || null

    readonly property bool wired: wiredDev !== null && wiredDev.connected
    readonly property bool wifiConnected: activeNet !== null
    readonly property bool connected: wired || wifiConnected
    readonly property real signal: activeNet ? activeNet.signalStrength : 0
    readonly property string ssid: activeNet ? activeNet.name : ""
    readonly property string label: wired ? "Ethernet" : wifiConnected ? ssid : wifiEnabled ? "Not connected" : "Off"
    readonly property string iface: wired ? (wiredDev.name || "") : (wifiDev && wifiDev.name) ? wifiDev.name : ""

    function icon() {
        if (wired) return "lan"
        if (!wifiEnabled) return "wifi_off"
        if (!wifiConnected) return "wifi_find"
        if (signal > 0.75) return "wifi"
        if (signal > 0.5) return "network_wifi_3_bar"
        if (signal > 0.25) return "network_wifi_2_bar"
        return "network_wifi_1_bar"
    }
    function isSecure(net) {
        return net && net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe
    }

    // Scanning only while someone is looking at the list (Control Center open).
    property int scanRefs: 0
    onScanRefsChanged: if (wifiDev) wifiDev.scannerEnabled = scanRefs > 0

    function connect(net, psk) {
        if (!net) return
        if (psk) net.connectWithPsk(psk)
        else net.connect()
    }

    // Island events.
    signal joined(string name)
    signal lost
    property string _lastLabel: ""
    property bool _settled: false
    Timer { interval: 3000; running: true; onTriggered: root._settled = true }
    onConnectedChanged: {
        if (!_settled) return
        if (connected) joined(label)
        else lost()
    }

    // ── Throughput ────────────────────────────────────────────────────────
    property real txSpeed: 0
    property real rxSpeed: 0
    property real _prevTx: -1
    property real _prevRx: -1
    property string _prevIface: ""

    function formatSpeed(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s"
        if (b >= 1024) return Math.round(b / 1024) + " KB/s"
        return Math.round(b) + " B/s"
    }

    FileView {
        id: netStats
        path: "/proc/net/dev"
        onTextChanged: {
            if (!root.iface) return
            if (root.iface !== root._prevIface) { root._prevRx = -1; root._prevIface = root.iface }
            var lines = text().split("\n")
            for (var i = 0; i < lines.length; i++) {
                var line = lines[i].trim()
                if (!line.startsWith(root.iface + ":")) continue
                var parts = line.replace(/\s+/g, " ").split(" ")
                var rx = parseFloat(parts[1]) || 0
                var tx = parseFloat(parts[9]) || 0
                if (root._prevRx >= 0) {
                    root.rxSpeed = Math.max(0, rx - root._prevRx)
                    root.txSpeed = Math.max(0, tx - root._prevTx)
                }
                root._prevRx = rx
                root._prevTx = tx
                break
            }
        }
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: netStats.reload()
    }
}
