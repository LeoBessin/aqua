// Dropdown.qml — macOS pop-up button: the current choice with ⌃⌄ chevrons;
// click for a menu of options. With `searchable`, the menu has a filter field
// (type to narrow, ↑↓ to move, Enter to pick) — for long lists such as the
// translation languages.
//   model: [{ label, value, icon? }]
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import qs.config

Item {
    id: root
    property var model: []
    property var current
    property bool searchable: false
    property string placeholder: "Choose…"
    property real menuWidth: Math.max(width, 220)
    property bool flat: false
    signal selected(var value)

    readonly property var currentItem: model.find(m => m.value === current) || null
    implicitWidth: Math.min(260, row.implicitWidth + 20)
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: Appearance.radiusSm
        color: popup.opened ? Appearance.pressed : ma.containsMouse ? Appearance.cardHover : (root.flat ? "transparent" : Appearance.control)
        border.width: root.flat ? 0 : 1
        border.color: Appearance.separator
        Behavior on color { ColorAnimation { duration: Appearance.durFast } }
    }
    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 6
        spacing: 6
        Icon { visible: !!(root.currentItem && root.currentItem.icon); name: root.currentItem && root.currentItem.icon || ""; size: 15 }
        Label {
            Layout.fillWidth: true
            text: root.currentItem ? root.currentItem.label : root.placeholder
            secondary: !root.currentItem
            font.weight: Font.Medium
        }
        Icon { name: "unfold_more"; size: 15; color: Appearance.fg2 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: popup.opened ? popup.close() : popup.open()
    }

    QQC.Popup {
        id: popup
        y: root.height + 4
        width: root.menuWidth
        height: Math.min(360, col.implicitHeight + 12)
        padding: 6
        focus: true
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
        property string filter: ""
        readonly property var items: !filter ? root.model
            : root.model.filter(m => m.label.toLowerCase().indexOf(filter.toLowerCase()) >= 0)
        property int hi: 0
        onOpened: {
            filter = ""
            hi = Math.max(0, items.findIndex(m => m.value === root.current))
            list.positionViewAtIndex(hi, ListView.Center)
            if (root.searchable) search.forceActiveFocus()
            else list.forceActiveFocus()
        }
        function pick(i) {
            if (i < 0 || i >= items.length) return
            root.selected(items[i].value)
            close()
        }
        background: Rectangle {
            radius: Appearance.radiusMd
            color: Appearance.cardSolid
            border.width: 1
            border.color: Appearance.separator
        }
        contentItem: ColumnLayout {
            id: col
            spacing: 4
            Rectangle {
                visible: root.searchable
                Layout.fillWidth: true
                implicitHeight: 28
                radius: Appearance.radiusSm
                color: Appearance.control
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6
                    Icon { name: "search"; size: 14; color: Appearance.fg2 }
                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        color: Appearance.fg
                        font.family: Appearance.font
                        font.pixelSize: Appearance.fsBody
                        onTextChanged: { popup.filter = text; popup.hi = 0 }
                        Keys.onDownPressed: popup.hi = Math.min(popup.items.length - 1, popup.hi + 1)
                        Keys.onUpPressed: popup.hi = Math.max(0, popup.hi - 1)
                        Keys.onReturnPressed: popup.pick(popup.hi)
                        Keys.onEnterPressed: popup.pick(popup.hi)
                        Label { anchors.fill: parent; visible: !parent.text; text: "Search"; tertiary: true }
                    }
                }
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, root.searchable ? 300 : 340)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: popup.items
                currentIndex: popup.hi
                QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                Keys.onDownPressed: popup.hi = Math.min(popup.items.length - 1, popup.hi + 1)
                Keys.onUpPressed: popup.hi = Math.max(0, popup.hi - 1)
                Keys.onReturnPressed: popup.pick(popup.hi)
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 26
                    radius: Appearance.radiusXs
                    color: index === popup.hi ? Appearance.accent : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 8
                        spacing: 6
                        Icon {
                            name: modelData.value === root.current ? "check" : (modelData.icon || "")
                            size: 15
                            color: index === popup.hi ? Appearance.onAccent : Appearance.fg
                            Layout.preferredWidth: 15
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.label
                            color: index === popup.hi ? Appearance.onAccent : Appearance.fg
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: popup.hi = index
                        onClicked: popup.pick(index)
                    }
                }
            }
            Label {
                visible: popup.items.length === 0
                text: "No matches"
                tertiary: true
                Layout.margins: 6
            }
        }
    }
}
