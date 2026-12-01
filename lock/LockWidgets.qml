// LockWidgets.qml — the widget area under the clock. Widgets come from
// Settings.lock.widgets (in that order) and are packed into centred rows no
// wider than `maxWidth`, so a medium + two smalls share a row and the rest
// wraps underneath, each row centred (a Flow would left-align them).
import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root
    property Item backdrop
    property real maxWidth: 740
    readonly property int gap: 16
    readonly property var catalog: ({
        weather:       { size: 2, comp: weatherC },
        calendar:      { size: 1, comp: calendarC },
        batteries:     { size: 1, comp: batteriesC },
        notifications: { size: 2, comp: notificationsC }
    })
    readonly property int unit: 172
    readonly property var rows: {
        var ids = (Settings.lock.widgets || []).filter(id => catalog[id])
        var out = [], row = [], w = 0
        ids.forEach(id => {
            var cw = catalog[id].size === 2 ? unit * 2 + gap : unit
            if (row.length && w + gap + cw > maxWidth) { out.push(row); row = []; w = 0 }
            w += (row.length ? gap : 0) + cw
            row.push(id)
        })
        if (row.length) out.push(row)
        return out
    }
    implicitWidth: maxWidth
    implicitHeight: col.implicitHeight

    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: root.gap
        Repeater {
            model: root.rows
            Row {
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.gap
                Repeater {
                    model: parent.modelData
                    Loader {
                        required property string modelData
                        sourceComponent: root.catalog[modelData].comp
                        // A widget with nothing to show (no battery…) hides itself.
                        visible: item !== null && item.show
                    }
                }
            }
        }
    }

    Component { id: weatherC; LockWeather { backdrop: root.backdrop } }
    Component { id: calendarC; LockCalendar { backdrop: root.backdrop } }
    Component { id: batteriesC; LockBatteries { backdrop: root.backdrop } }
    Component { id: notificationsC; LockNotifications { backdrop: root.backdrop } }
}
