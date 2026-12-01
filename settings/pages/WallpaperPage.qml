// WallpaperPage.qml — current wallpaper, folder browser grid, rotation.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Wallpaper"
    subtitle: "Choose a picture. With “Colours from Wallpaper”, the whole desktop re-themes to match."
    Component.onCompleted: if (WallpaperService.entries.length === 0) WallpaperService.browse("")

    RowLayout {
        Layout.fillWidth: true
        spacing: 18
        ClippingRectangle {
            implicitWidth: 260; implicitHeight: 162
            radius: Appearance.radiusMd
            color: Appearance.control
            Image {
                anchors.fill: parent
                source: WallpaperService.current ? "file://" + WallpaperService.current : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 520
                asynchronous: true
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Label {
                text: WallpaperService.current ? WallpaperService.current.substring(WallpaperService.current.lastIndexOf("/") + 1) : "No wallpaper"
                font.weight: Font.DemiBold
                font.pixelSize: Appearance.fsTitle
                Layout.fillWidth: true
            }
            Label { text: WallpaperService.all.length + " pictures"; secondary: true }
            RowLayout {
                spacing: 8
                Button { text: "Next"; icon: "skip_next"; onClicked: WallpaperService.next(false) }
                Button { text: "Shuffle"; icon: "shuffle"; onClicked: WallpaperService.next(true) }
                Button { text: "Open Picker"; icon: "photo_library"; primary: true
                         onClicked: { ShellState.settingsOpen = false; CompositorService.withFocusedScreen(sc => ShellState.openWallpicker(sc)) } }
            }
        }
    }

    Section {
        ChoiceRow {
            label: "Transition"
            model: [{ label: "Grow", value: "grow" }, { label: "Wave", value: "wave" }, { label: "Wipe", value: "wipe" },
                    { label: "Fade", value: "fade" }, { label: "None", value: "none" }]
            current: Settings.wallpaper.transition
            onSelected: (v) => Settings.wallpaper.transition = v
        }
        SliderRow {
            label: "Transition length"
            from: 0.3; to: 3; decimals: 1; suffix: " s"
            value: Settings.wallpaper.transitionDuration
            onMoved: (v) => Settings.wallpaper.transitionDuration = v
        }
        ChoiceRow {
            label: "Change picture"
            model: [{ label: "Never", value: 0 }, { label: "15 min", value: 15 }, { label: "30 min", value: 30 },
                    { label: "1 hour", value: 60 }, { label: "Daily", value: 1440 }]
            current: Settings.wallpaper.rotateMinutes
            onSelected: (v) => Settings.wallpaper.rotateMinutes = v
        }
        ToggleRow {
            label: "Random order"
            checked: Settings.wallpaper.rotateShuffle
            onToggled: (c) => Settings.wallpaper.rotateShuffle = c
        }
        FieldRow {
            label: "Folder"
            placeholder: "~/.local/share/wallpapers"
            value: Settings.wallpaper.directory
            onCommitted: (v) => { Settings.wallpaper.directory = v; WallpaperService.browse(""); WallpaperService.scanAll() }
            last: true
        }
    }

    // Browser
    RowLayout {
        Layout.fillWidth: true
        IconButton {
            visible: WallpaperService.browseDir !== "" && WallpaperService.browseDir !== WallpaperService.root_
            icon: "arrow_back"
            onClicked: WallpaperService.up()
        }
        Label {
            text: Demo.enabled ? "~/Pictures/Wallpapers"
                : (WallpaperService.browseDir || WallpaperService.root_).replace(WallpaperService.home, "~")
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
    }
    // Virtualised: a folder can hold hundreds of pictures.
    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: 560
        clip: true
        cellWidth: width / 4
        cellHeight: cellWidth * 10 / 16 + 30
        boundsBehavior: Flickable.StopAtBounds
        model: WallpaperService.entries
        delegate: Item {
            id: cell
            required property var modelData
            readonly property bool cur: modelData.path === WallpaperService.current
            width: grid.cellWidth
            height: grid.cellHeight
            ClippingRectangle {
                id: thumb
                x: 6; y: 6
                width: parent.width - 12
                height: width * 10 / 16
                radius: Appearance.radiusSm
                color: Appearance.control
                border.width: cell.cur ? 3 : 0
                border.color: Appearance.accent
                scale: ma.containsMouse ? 1.03 : 1
                Behavior on scale { NumberAnimation { duration: Appearance.durFast } }
                Image {
                    anchors.fill: parent
                    anchors.margins: cell.cur ? 3 : 0
                    visible: !cell.modelData.isDir
                    source: cell.modelData.isDir ? "" : "file://" + cell.modelData.path
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 320
                    asynchronous: true
                }
                Icon { anchors.centerIn: parent; visible: cell.modelData.isDir; name: "folder"; fill: 1; size: 40; color: Appearance.blue }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cell.modelData.isDir ? WallpaperService.browse(cell.modelData.path) : WallpaperService.set(cell.modelData.path)
                }
            }
            Label {
                anchors.top: thumb.bottom
                anchors.topMargin: 4
                width: parent.width
                text: cell.modelData.name.replace(/\.[^.]+$/, "").replace(/[-_]/g, " ")
                font.pixelSize: Appearance.fsCaption
                secondary: true
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
