import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Lumen & Tools"
    Section {
        title: "AI assistant (Lemonade)"
        FieldRow { label: "Server URL"; value: Settings.tools.lemonadeUrl; onCommitted: (v) => Settings.tools.lemonadeUrl = v }
        SettingRow {
            label: LemonadeService.serverRunning ? "Server running" : "Server stopped"
            sublabel: LemonadeService.loadedModel ? "Model: " + LemonadeService.loadedModel : ""
            last: true
            RowLayout {
                Button { text: "Refresh"; onClicked: LemonadeService.refreshStatus() }
                Button {
                    text: LemonadeService.serverRunning ? "Stop" : "Start"
                    onClicked: LemonadeService.serverRunning ? LemonadeService.stopServer() : LemonadeService.startServer()
                }
            }
        }
    }
    Label { text: "System prompt"; font.weight: Font.DemiBold; Layout.leftMargin: 4 }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 110
        radius: Appearance.radiusMd
        color: Appearance.card
        border.width: 1
        border.color: Appearance.separator
        TextEdit {
            id: prompt
            anchors.fill: parent
            anchors.margins: 10
            text: Settings.tools.aiSystemPrompt
            color: Appearance.fg
            font.family: Appearance.font
            font.pixelSize: Appearance.fsBody
            wrapMode: TextEdit.Wrap
            selectionColor: Appearance.alpha(Appearance.accent, 0.4)
            onActiveFocusChanged: if (!activeFocus && text !== Settings.tools.aiSystemPrompt) Settings.tools.aiSystemPrompt = text
        }
    }
    Section {
        title: "Tools"
        FieldRow { label: "Terminal"; sublabel: "Used for btop, updates and terminal apps"; value: Settings.tools.terminal; onCommitted: (v) => Settings.tools.terminal = v }
        FieldRow { label: "Portainer URL"; value: Settings.tools.portainerUrl; onCommitted: (v) => Settings.tools.portainerUrl = v }
        FieldRow { label: "Spotlight files start in"; placeholder: "~"; value: Settings.tools.launcherStartDir; onCommitted: (v) => Settings.tools.launcherStartDir = v; last: true }
    }
}
