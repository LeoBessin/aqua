// NowPlaying.qml — media card: blurred art backdrop, artwork, title/artist,
// seekable progress and transport controls (shuffle, prev, play, next, repeat).
// `onDark` forces white text (island, lock screen).
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.config
import qs.services

Item {
    id: root
    property bool onDark: false
    property bool showBackdrop: true
    property bool compact: false
    implicitWidth: 320
    implicitHeight: MediaService.active ? body.implicitHeight + 28 : 0
    visible: MediaService.active

    readonly property color fgc: onDark || (showBackdrop && MediaService.artUrl) ? "#ffffff" : Appearance.fg
    readonly property color fg2c: Appearance.alpha(fgc, 0.65)

    ClippingRectangle {
        anchors.fill: parent
        visible: root.showBackdrop
        radius: Appearance.radiusLg
        color: Appearance.card
        Image {
            id: art
            anchors.fill: parent
            anchors.margins: -30
            source: MediaService.artUrl
            fillMode: Image.PreserveAspectCrop
            visible: false
            asynchronous: true
        }
        MultiEffect {
            anchors.fill: art
            source: art
            visible: MediaService.artUrl !== ""
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
            brightness: -0.25
            autoPaddingEnabled: false
        }
        Rectangle {
            anchors.fill: parent
            visible: MediaService.artUrl !== ""
            color: "#000000"
            opacity: 0.25
        }
    }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ClippingRectangle {
                implicitWidth: root.compact ? 44 : 56
                implicitHeight: implicitWidth
                radius: Appearance.radiusSm
                color: Appearance.control
                Image {
                    anchors.fill: parent
                    source: MediaService.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 128
                }
                Icon {
                    anchors.centerIn: parent
                    visible: MediaService.artUrl === ""
                    name: "music_note"
                    size: 26
                    color: root.fg2c
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Label {
                    text: MediaService.title || "Unknown"
                    color: root.fgc
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                Label {
                    visible: text !== ""
                    text: MediaService.artist
                    color: root.fg2c
                    font.pixelSize: Appearance.fsSmall
                    Layout.fillWidth: true
                }
                Label {
                    visible: text !== "" && !root.compact
                    text: MediaService.album
                    color: root.fg2c
                    font.pixelSize: Appearance.fsSmall
                    Layout.fillWidth: true
                }
            }
        }

        // Progress (seekable)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            visible: MediaService.length > 0
            Item {
                Layout.fillWidth: true
                implicitHeight: 12
                Rectangle {
                    id: bar
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: seekMa.containsMouse ? 6 : 4
                    radius: height / 2
                    color: Appearance.alpha(root.fgc, 0.2)
                    Behavior on height { NumberAnimation { duration: Appearance.durFast } }
                    Rectangle {
                        width: parent.width * Math.min(1, MediaService.position / Math.max(1, MediaService.length))
                        height: parent.height
                        radius: parent.radius
                        color: root.fgc
                    }
                }
                MouseArea {
                    id: seekMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => MediaService.seek(m.x / width)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Label { text: MediaService.fmt(MediaService.position); color: root.fg2c; font.pixelSize: Appearance.fsCaption; mono: true }
                Item { Layout.fillWidth: true }
                Label { text: "-" + MediaService.fmt(MediaService.length - MediaService.position); color: root.fg2c; font.pixelSize: Appearance.fsCaption; mono: true }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14
            IconButton {
                visible: !root.compact && MediaService.player && MediaService.player.shuffleSupported
                icon: "shuffle"; iconSize: 17
                iconColor: MediaService.player && MediaService.player.shuffle ? Appearance.accent : root.fg2c
                onClicked: MediaService.toggleShuffle()
            }
            IconButton { icon: "fast_rewind"; iconSize: 24; fill: 1; iconColor: root.fgc; onClicked: MediaService.previous() }
            IconButton { icon: MediaService.playing ? "pause" : "play_arrow"; iconSize: 30; fill: 1; iconColor: root.fgc; onClicked: MediaService.toggle() }
            IconButton { icon: "fast_forward"; iconSize: 24; fill: 1; iconColor: root.fgc; onClicked: MediaService.next() }
            IconButton {
                visible: !root.compact && MediaService.player && MediaService.player.loopSupported
                icon: MediaService.player && MediaService.player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                iconSize: 17
                iconColor: MediaService.player && MediaService.player.loopState !== MprisLoopState.None ? Appearance.accent : root.fg2c
                onClicked: MediaService.cycleLoop()
            }
        }
    }
}
