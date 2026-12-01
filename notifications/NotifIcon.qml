// NotifIcon.qml — a notification's picture: its image if it sent one, else the
// sending app's icon, else a glyph.
//
// The app icon comes from the app's desktop entry first (found by appName /
// app_icon), like macOS: many apps send an app_icon that is not in the theme
// (Brave sends "brave", the entry says "brave-desktop") or none at all (Orca),
// and some send a status glyph instead of their logo (blueman: "battery",
// "input-mouse"), which drew as old-style device icons. Only when no entry
// matches is app_icon used: theme names if the theme has them, files
// (niri's screenshot thumbnail) drawn as a picture. Browser notifications
// from an installed web app get that web app's icon (AppsService.webAppFor).
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Item {
    id: root
    property string image: ""
    property string appIcon: ""
    property string appName: ""
    property string body: ""     // lets browser notifications find their web app
    property real size: 36
    implicitWidth: size
    implicitHeight: size

    readonly property bool _isFile: appIcon.startsWith("/") || appIcon.startsWith("file://")
    readonly property string fileSrc: !_isFile ? ""
        : appIcon.startsWith("/") ? "file://" + appIcon : appIcon

    // the list/orcaIcon reads make it re-resolve once desktop entries load
    // or Orca's live icon changes (AppsService caches the lookup)
    readonly property string iconSrc: (AppsService.list, AppsService.orcaIcon,
        AppsService.notifIcon(appName, appIcon, body))

    // The notification's own image, unless it failed to load (senders' temp
    // files get deleted): then the app icon is drawn instead.
    readonly property bool hasImage: image !== "" && picImage.status !== Image.Error
    // The picture this icon shows (the notification's image or a file app_icon
    // such as niri's screenshot), "" for app icons: the expanded card previews it.
    readonly property string pictureSrc: picture.visible ? picture.src : ""

    ClippingRectangle {
        id: picture
        anchors.fill: parent
        // the Image's parent is the clip's content item, hence the id
        readonly property string src: root.image !== "" ? root.image
            : root.iconSrc === "" ? root.fileSrc : ""
        visible: src !== "" && picImage.status !== Image.Error
        radius: Appearance.radiusSm
        color: "transparent"
        Image {
            id: picImage
            anchors.fill: parent
            source: picture.src
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: root.size * 2
            sourceSize.height: root.size * 2
        }
    }
    IconImage {
        anchors.fill: parent
        visible: !root.hasImage && root.iconSrc !== ""
        source: root.iconSrc
        // Off the UI thread: an expanded group is dozens of cards, and some
        // app icons are big (Orca's custom one is an 824px PNG). Decoding them
        // synchronously made the Notification Center take 3 s to open.
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.hasImage && root.iconSrc === "" && (root.fileSrc === "" || picImage.status === Image.Error)
        radius: Appearance.radiusSm
        color: Appearance.accentSoft
        Icon { anchors.centerIn: parent; name: "notifications"; fill: 1; size: root.size * 0.55; color: Appearance.accent }
    }
}
