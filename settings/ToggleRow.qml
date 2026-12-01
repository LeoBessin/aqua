import QtQuick
import qs.components

SettingRow {
    id: r
    property bool checked: false
    signal toggled(bool checked)
    Toggle { checked: r.checked; onToggled: (c) => r.toggled(c) }
}
