// WallpaperBackdrop.qml — the current wallpaper as a texture for LiquidGlass.
// Never drawn itself. `drawRect` is where awww puts the image on the screen
// (its default resize, "crop": cover the screen, centred), in screen pixels.
// One per window; give it the window's screen.
import QtQuick
import qs.services

Image {
    id: root

    required property var screen
    property bool active: true      // false: nothing loaded

    readonly property bool ready: status === Image.Ready && implicitWidth > 0 && implicitHeight > 0
    readonly property real _scale: ready ? Math.max(screen.width / implicitWidth, screen.height / implicitHeight) : 1
    readonly property rect drawRect: Qt.rect((screen.width - implicitWidth * _scale) / 2,
                                             (screen.height - implicitHeight * _scale) / 2,
                                             implicitWidth * _scale, implicitHeight * _scale)

    visible: false
    width: 1; height: 1
    source: active && WallpaperService.current !== "" ? "file://" + WallpaperService.current : ""
    // The glass always blurs it, so half the screen size is plenty (and keeps the texture small).
    sourceSize: Qt.size(Math.ceil(screen.width / 2), Math.ceil(screen.height / 2))
    asynchronous: true
    cache: false
    mipmap: true
    smooth: true
}
