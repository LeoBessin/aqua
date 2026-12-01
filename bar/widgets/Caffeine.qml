// Caffeine.qml — click toggles (default duration from Settings), right-click
// picks a duration. The countdown shows while a timer runs.
import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    onClicked: {
        if (CaffeineState.active) CaffeineState.deactivate()
        else if (Settings.power.caffeineDefaultMinutes > 0) CaffeineState.activateFor(Settings.power.caffeineDefaultMinutes)
        else CaffeineState.activateIndefinite()
    }
    onRightClicked: togglePopover("menu", { items: [
        { label: "Off", checked: !CaffeineState.active, action: () => CaffeineState.deactivate() },
        { separator: true },
        { label: "Indefinitely", checked: CaffeineState.active && CaffeineState.durationMinutes < 0, action: () => CaffeineState.activateIndefinite() },
        { label: "30 minutes", action: () => CaffeineState.activateFor(30) },
        { label: "1 hour", action: () => CaffeineState.activateFor(60) },
        { label: "2 hours", action: () => CaffeineState.activateFor(120) }
    ] })
    BarIcon {
        name: "coffee"
        fill: CaffeineState.active ? 1 : 0
        color: CaffeineState.active ? Appearance.orange : Appearance.fg
    }
    BarText {
        visible: CaffeineState.active && CaffeineState.durationMinutes > 0
        text: CaffeineState.remainingLabel
        mono: true
        font.pixelSize: Appearance.fsSmall
    }
}
