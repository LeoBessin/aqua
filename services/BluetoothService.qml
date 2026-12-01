pragma Singleton
// BluetoothService.qml — BlueZ via Quickshell.Bluetooth, plus connect events.
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Demo.enabled ? Demo.btAdapter : Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool discovering: adapter ? adapter.discovering : false
    readonly property var devices: {
        var list = Demo.enabled ? Demo.btDevices : adapter ? adapter.devices.values : null
        return list ? list.slice().sort(
            (a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)) : []
    }
    readonly property var connected: devices.filter(d => d.connected)
    readonly property var paired: devices.filter(d => d.paired || d.bonded)

    function setEnabled(on) { if (adapter) adapter.enabled = on }
    function toggle() { setEnabled(!enabled) }
    function setDiscovering(on) { if (adapter && adapter.enabled) adapter.discovering = on }

    function icon(d) {
        var i = d ? (d.icon || "") : ""
        if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0) return "headphones"
        if (i.indexOf("audio") >= 0) return "speaker"
        if (i.indexOf("mouse") >= 0) return "mouse"
        if (i.indexOf("keyboard") >= 0) return "keyboard"
        if (i.indexOf("phone") >= 0) return "smartphone"
        if (i.indexOf("game") >= 0) return "sports_esports"
        return "bluetooth"
    }
    function activate(d) {
        if (!d) return
        if (d.connected) d.disconnect()
        else if (!d.paired) d.pair()
        else d.connect()
    }

    signal deviceConnected(var device)
    signal deviceDisconnected(var device)
    property var _known: ({})
    property bool _settled: false
    Timer { interval: 3000; running: true; onTriggered: root._settled = true }
    onConnectedChanged: {
        var now = {}
        for (var i = 0; i < connected.length; i++) {
            var d = connected[i]
            now[d.address] = true
            if (_settled && !_known[d.address]) deviceConnected(d)
        }
        if (_settled) for (var a in _known) if (!now[a]) deviceDisconnected({ address: a })
        _known = now
    }
}
