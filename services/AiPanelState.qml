pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool panelOpen:   false
    property var  targetScreen: null
    property int  activeTab:   0     // 0=AI Chat, 1=Translate, 2=Dictionary

    function togglePanel(screen) {
        if (panelOpen && targetScreen === screen) {
            closePanel()
        } else {
            ShellState.closeAll()
            targetScreen = screen
            panelOpen    = true
        }
    }

    function closePanel() {
        panelOpen = false
    }

    Connections {
        target: ShellState
        function onCloseRequested() { root.closePanel() }
    }
}
