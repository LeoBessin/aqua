import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    show: CompositorService.keyboardLayouts.length > 0
    onClicked: CompositorService.switchLayout("next")
    onRightClicked: CompositorService.switchLayout("prev")
    BarText {
        // "English (US, intl., with dead keys)" → "US"
        text: {
            var l = CompositorService.keyboardLayout
            var m = /\(([^,)]+)/.exec(l)
            return (m ? m[1] : l.substring(0, 2)).toUpperCase()
        }
        font.pixelSize: Appearance.fsSmall
    }
}
