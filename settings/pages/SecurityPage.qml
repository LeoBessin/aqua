import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Privacy & Security"
    Section {
        title: "Authenticator"
        footer: "The vault is encrypted with gpg; its key lives in your keyring. Unlocking asks for your face (howdy) or password."
        ChoiceRow {
            label: "Lock automatically after"
            model: [{ label: "1 min", value: 1 }, { label: "5 min", value: 5 }, { label: "15 min", value: 15 }, { label: "Never", value: 0 }]
            current: Settings.security.totpAutoLockMinutes
            onSelected: (v) => Settings.security.totpAutoLockMinutes = v
        }
        ChoiceRow {
            label: "Clear copied codes after"
            model: [{ label: "15 s", value: 15 }, { label: "30 s", value: 30 }, { label: "60 s", value: 60 }, { label: "Never", value: 0 }]
            current: Settings.security.clipboardClearSeconds
            onSelected: (v) => Settings.security.clipboardClearSeconds = v
        }
        SettingRow {
            label: TotpVaultState.unlocked ? "Vault unlocked" : "Vault locked"
            last: true
            Button { visible: TotpVaultState.unlocked; text: "Lock Now"; onClicked: TotpVaultState.lockVault() }
        }
    }
}
