// NotifCard.qml — one macOS notification: a floating glass card with the app
// icon, bold title and time on one line, the body under it and a close button
// on the top-left corner (on hover). Click invokes the default action.
//
// Like macOS, hovering never changes the card's height. A long notification
// (body cut off, an attached picture, or action buttons) swaps its time for a
// chevron on hover; the chevron expands the card in place: the full body (up
// to a cap — past that, open the app), a large preview of the picture and the
// action buttons. As the top card of a collapsed stack (`stackTop`) it acts
// for the whole stack, as on macOS: a click expands the group (stackClicked),
// ✕ clears it (stackCleared), and it has no chevron. Used in the
// Notification Center and as banners; whoever
// places it adds a blur Region for `root` (radius Appearance.radiusNotif).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Item {
    id: root
    property var n: ({})                 // an item from NotifService.itemsFor / toast data
    property bool banner: false
    property bool expanded: false
    property bool stackTop: false
    onStackTopChanged: if (stackTop) expanded = false
    readonly property var actions: n.actions || (n.actionsJson ? JSON.parse(n.actionsJson) : [])
    readonly property bool expandable: !stackTop && (expanded || bodyText.truncated
        || notifIcon.pictureSrc !== "" || actions.length > 0)
    signal dismissed
    signal activated                     // clicked and the app was brought up / its action ran
    signal stackClicked
    signal stackCleared
    implicitHeight: body.implicitHeight + 24
    implicitWidth: 340
    Behavior on implicitHeight { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutCubic } }

    HoverHandler { id: hover }

    GlassRect {
        anchors.fill: parent
        radius: Appearance.radiusNotif
        color: root.banner || hover.hovered ? Appearance.glassStrong : Appearance.glass
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.stackTop) { root.stackClicked(); return }
            var r = NotifService.open(root.n.notifId)
            if (r.opened) root.activated()
        }
    }

    // Clips the content while the height animates (not the card: its shadow
    // and close button reach outside it).
    Item {
        anchors.fill: parent
        clip: true
        RowLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 10

            NotifIcon {
                id: notifIcon
                Layout.alignment: Qt.AlignTop
                size: 36
                image: root.n.image || ""
                appIcon: root.n.appIcon || ""
                appName: root.n.appName || ""
                body: root.n.body || ""
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: root.n.summary || root.n.appName || ""
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    // The time, swapped for the expand chevron on hover (same
                    // slot, so the title never reflows).
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Math.max(time.implicitWidth, chevron.width)
                        implicitHeight: time.implicitHeight
                        readonly property bool showChevron: root.expandable && (hover.hovered || root.expanded)
                        Label {
                            id: time
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !parent.showChevron
                            text: NotifService.relativeTime(root.n.timeMs || Date.now(), clock.now)
                            secondary: true
                            font.pixelSize: Appearance.fsSmall
                        }
                        IconButton {
                            id: chevron
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.showChevron
                            icon: "expand_more"
                            iconSize: 16
                            iconColor: Appearance.fg2
                            implicitWidth: 22
                            implicitHeight: 22
                            rotation: root.expanded ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutCubic } }
                            onClicked: root.expanded = !root.expanded
                        }
                    }
                }
                Label {
                    id: bodyText
                    visible: text !== ""
                    text: root.n.body || ""
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.expanded ? 14 : 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    linkColor: Appearance.accent
                    onLinkActivated: (l) => Qt.openUrlExternally(l)
                }
                // Expanded: the picture at full width, if it is a real picture
                // (a screenshot, an attachment) rather than a sender's avatar.
                Loader {
                    id: preview
                    readonly property var img: item ? item.img : null
                    active: root.expanded && notifIcon.pictureSrc !== ""
                    visible: img !== null && img.status === Image.Ready && img.implicitWidth >= 160
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.preferredHeight: visible
                        ? Math.min(220, width * img.implicitHeight / Math.max(1, img.implicitWidth)) : 0
                    sourceComponent: ClippingRectangle {
                        readonly property alias img: pic
                        radius: Appearance.radiusSm
                        color: "transparent"
                        Image {
                            id: pic
                            anchors.fill: parent
                            source: notifIcon.pictureSrc
                            // natural size, to tell pictures from avatars; only
                            // loaded while expanded, kept out of Qt's pixmap cache
                            cache: false
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                        }
                    }
                }
                RowLayout {
                    visible: (root.expanded || root.banner) && root.actions.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    spacing: 6
                    Repeater {
                        model: root.actions.slice(0, 3)
                        Button {
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData.text
                            onClicked: { NotifService.invokeAction(root.n.notifId, modelData.id); root.dismissed() }
                        }
                    }
                }
            }
        }
    }

    // macOS puts the close button on the top-left corner, on hover.
    Rectangle {
        visible: hover.hovered
        x: -6; y: -6
        width: 20; height: 20; radius: 10
        color: Appearance.glassStrong
        border.width: 1
        border.color: Appearance.separator
        Icon { anchors.centerIn: parent; name: "close"; size: 13; color: Appearance.fg2 }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.stackTop) { root.stackCleared(); return }
                NotifService.closeNotification(root.n.notifId); root.dismissed()
            }
        }
    }

    QtObject { id: clock; property real now: Date.now() }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: clock.now = Date.now() }
}
