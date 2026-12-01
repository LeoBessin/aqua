import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Item {
    implicitWidth: 280
    implicitHeight: col.implicitHeight + 28
    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        RowLayout {
            Icon { name: "system_update_alt"; size: 22; color: Appearance.accent }
            ColumnLayout {
                spacing: 0
                Label { text: "Software Update"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle }
                Label {
                    text: UpdateService.checking ? "Checking…" : UpdateService.totalCount === 0 ? "Your system is up to date"
                        : UpdateService.totalCount + " updates available"
                    secondary: true
                    font.pixelSize: Appearance.fsSmall
                }
            }
        }
        Section {
            SettingRow { label: "Pacman"; Label { text: UpdateService.pacmanCount; secondary: true } }
            SettingRow { label: "AUR"; Label { text: UpdateService.aurCount; secondary: true } }
            SettingRow { label: "Flatpak"; last: true; Label { text: UpdateService.flatpakCount; secondary: true } }
        }
        RowLayout {
            Layout.fillWidth: true
            Button { text: "Check Now"; onClicked: UpdateService.runCheck(); enabled_: !UpdateService.checking }
            Item { Layout.fillWidth: true }
            Button {
                text: UpdateService.updating ? "Updating…" : "Update Now"
                primary: true
                enabled_: UpdateService.totalCount > 0 && !UpdateService.updating
                onClicked: { UpdateService.runUpdate(); ShellState.closePopover() }
            }
        }
    }
}
