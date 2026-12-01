// FieldRow.qml — a text setting, committed on Enter or when focus leaves.
import QtQuick
import qs.components

SettingRow {
    id: r
    property string value: ""
    property string placeholder: ""
    property real fieldWidth: 240
    signal committed(string value)
    TextField {
        id: f
        implicitWidth: r.fieldWidth
        placeholder: r.placeholder
        text: r.value
        onAccepted: r.committed(text)
        input.onActiveFocusChanged: if (!input.activeFocus && text !== r.value) r.committed(text)
    }
}
