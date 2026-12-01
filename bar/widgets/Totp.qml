import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    highlighted: TotpVaultState.panelOpen && TotpVaultState.targetScreen === barScreen
    onClicked: TotpVaultState.togglePanel(barScreen, anchorX())
    BarIcon {
        name: TotpVaultState.unlocked ? "lock_open" : "key"
        fill: root.highlighted ? 1 : 0
        color: TotpVaultState.unlocked ? Appearance.yellow : Appearance.fg
    }
}
