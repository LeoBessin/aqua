// ScrollArea.qml — Flickable with a thin overlay scrollbar (macOS style).
import QtQuick
import QtQuick.Controls as QQC
import qs.config

Flickable {
    id: root
    default property alias content: body.data
    property real barInset: 0     // keeps the scrollbar this far in from the right edge
    contentWidth: width
    contentHeight: body.childrenRect.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    QQC.ScrollBar.vertical: QQC.ScrollBar {
        policy: root.contentHeight > root.height ? QQC.ScrollBar.AsNeeded : QQC.ScrollBar.AlwaysOff
        rightPadding: root.barInset
        contentItem: Rectangle {
            implicitWidth: 5
            radius: 3
            color: Appearance.fg3
            opacity: parent.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
        }
    }
    Item {
        id: body
        width: root.width
        height: childrenRect.height
    }
}
