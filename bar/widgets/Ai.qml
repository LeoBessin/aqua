// Ai.qml — Lumen (local AI chat, Translate, Define): click toggles its window;
// a green dot while the Lemonade server runs, a pulse while a reply streams.
import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    highlighted: ShellState.lumenOpen
    onClicked: ShellState.toggleLumen("")
    onRightClicked: togglePopover("menu", { items: [
        { label: "New Chat", icon: "edit_square", action: () => { LumenService.newChat(); ShellState.openLumen("chat") } },
        { label: "Translate", icon: "translate", action: () => ShellState.openLumen("translate") },
        { label: "Define", icon: "menu_book", action: () => ShellState.openLumen("define") }
    ] })
    BarIcon {
        id: spark
        name: "auto_awesome"
        fill: root.highlighted || LumenService.streaming ? 1 : 0
        SequentialAnimation on opacity {
            running: LumenService.streaming
            loops: Animation.Infinite
            onRunningChanged: if (!running) spark.opacity = 1
            NumberAnimation { to: 0.4; duration: 600; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine }
        }
        Rectangle {
            visible: LemonadeService.serverRunning
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: -1
            width: 6; height: 6; radius: 3
            color: Appearance.green
        }
    }
}
