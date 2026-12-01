import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components
import ".."

Page {
    id: page
    title: "About"
    property var info: ({})
    Process {
        running: true
        command: ["fastfetch", "--format", "json", "--structure", "Host:CPU:GPU:Memory:Disk:OS:Kernel:Uptime:WM"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var out = {}
                    JSON.parse(text).forEach(m => { if (m.result) out[m.type] = m.result })
                    page.info = out
                } catch (e) {}
            }
        }
    }
    function fmtBytes(b) { return b ? (b / 1073741824).toFixed(1) + " GB" : "" }

    RowLayout {
        Layout.fillWidth: true
        spacing: 20
        Label {
            text: ""
            font.family: Appearance.fontNerd
            font.pixelSize: 84
            color: Appearance.accent
        }
        ColumnLayout {
            spacing: 2
            Label { text: page.info.Host ? (page.info.Host.name || "Computer") : "Computer"; font.pixelSize: Appearance.fsLarge; font.weight: Font.Bold }
            Label { text: page.info.OS ? page.info.OS.prettyName : ""; secondary: true }
        }
    }
    Section {
        SettingRow { label: "Processor"; Label { text: page.info.CPU ? page.info.CPU.cpu : "…"; secondary: true } }
        SettingRow { label: "Graphics"; Label { text: page.info.GPU && page.info.GPU.length ? page.info.GPU[0].name : "…"; secondary: true } }
        SettingRow { label: "Memory"; Label { text: page.info.Memory ? page.fmtBytes(page.info.Memory.total) : "…"; secondary: true } }
        SettingRow { label: "Kernel"; Label { text: page.info.Kernel ? page.info.Kernel.release : "…"; secondary: true } }
        SettingRow { label: "Window manager"; Label { text: page.info.WM ? (page.info.WM.prettyName || page.info.WM.processName) + " " + (page.info.WM.version || "") : "niri"; secondary: true } }
        SettingRow { label: "Shell"; last: true; Label { text: "aqua on Quickshell"; secondary: true } }
    }
    Section {
        SettingRow {
            label: "Configuration"
            sublabel: Quickshell.shellDir
            RowLayout {
                Button { text: "Open Folder"; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellDir]) }
                Button { text: "settings.json"; onClicked: Quickshell.execDetached(["xdg-open", Settings.path]) }
            }
        }
        SettingRow {
            label: "Reload the shell"
            last: true
            Button { text: "Reload"; primary: true; onClicked: PowerService.reloadShell() }
        }
    }
}
