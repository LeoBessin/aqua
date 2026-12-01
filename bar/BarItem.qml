// BarItem.qml — base for every menu-bar widget: hover/pressed pill, mouse
// signals, and popover helpers. Content goes in as children (laid out in a row).
//
// `popover` names the ShellState popover a left click toggles; the pill stays
// "pressed" while that popover is open on this screen, like an open NSMenu.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root

    property var barScreen: null
    property var barWindow: null
    property string widgetId: ""
    property string popover: ""
    property var popoverData: undefined
    property bool interactive: true
    property bool highlighted: popover !== "" && ShellState.isOpen(popover, barScreen)
    readonly property bool hovered: ma.containsMouse
    property real spacing: 5
    default property alias content: row.data

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int delta)

    implicitHeight: Appearance.barHeight
    implicitWidth: row.implicitWidth + Appearance.barItemPad * 2
    // Widgets hide themselves with `show: false` (the Loader follows it; binding
    // the Loader to `visible` would loop through the parent's visibility).
    property bool show: true
    visible: show

    // Centre x in screen coordinates, for anchoring popovers.
    function anchorX() { return mapToItem(null, width / 2, 0).x }
    function togglePopover(name, data) {
        ShellState.togglePopover(name || popover, barScreen, anchorX(), data === undefined ? popoverData : data)
    }
    function option(key, fallback) { return Settings.option(widgetId, key, fallback) }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Math.min(parent.height - 6, 24)
        radius: Appearance.radiusXs
        color: root.highlighted || ma.pressed ? Appearance.pressed
             : root.hovered && root.interactive ? Appearance.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Appearance.durFast } }
    }

    // Below the content, so children with their own mouse handling (workspace
    // dots, tray icons) take precedence; plain content falls through to here.
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton) root.rightClicked()
            else if (m.button === Qt.MiddleButton) root.middleClicked()
            else {
                if (root.popover !== "") root.togglePopover()
                root.clicked()
            }
        }
        onWheel: (w) => root.scrolled(w.angleDelta.y)
    }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }

}
