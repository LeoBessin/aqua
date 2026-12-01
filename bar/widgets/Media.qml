import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    show: MediaService.active
    popover: "media"
    onMiddleClicked: MediaService.toggle()
    onScrolled: (d) => d > 0 ? MediaService.previous() : MediaService.next()
    BarIcon { name: MediaService.playing ? "graphic_eq" : "music_note"; size: Appearance.barIcon - 2 }
    BarText {
        text: MediaService.title + (MediaService.artist ? " — " + MediaService.artist : "")
        Layout.maximumWidth: 200
    }
}
