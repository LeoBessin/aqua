import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Battery"
    Card {
        Layout.fillWidth: true
        visible: BatteryService.count > 0
        implicitHeight: col.implicitHeight + 28
        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12
            RowLayout {
                BatteryGlyph { percent: BatteryService.laptopPercent; charging: BatteryService.laptopCharging; scale: 1.4 }
                Item { implicitWidth: 6 }
                ColumnLayout {
                    spacing: 0
                    Label { text: BatteryService.laptopPercent + "%"; font.pixelSize: Appearance.fsHeading; font.weight: Font.DemiBold }
                    Label {
                        text: (BatteryService.acOnline ? "Power adapter" : "Battery")
                              + (BatteryService.laptopTime ? " · " + BatteryService.laptopTime + (BatteryService.laptopCharging ? " until full" : " left") : "")
                        secondary: true
                    }
                }
            }
            BatteryRings { Layout.alignment: Qt.AlignHCenter; ring: 54 }
        }
    }
    Section {
        title: "Caffeine"
        ChoiceRow {
            label: "Menu bar click keeps awake for"
            model: [{ label: "Until off", value: -1 }, { label: "30 min", value: 30 }, { label: "1 hour", value: 60 }, { label: "2 hours", value: 120 }]
            current: Settings.power.caffeineDefaultMinutes
            onSelected: (v) => Settings.power.caffeineDefaultMinutes = v
        }
        ToggleRow {
            label: "Caffeine"
            sublabel: CaffeineState.active ? (CaffeineState.durationMinutes > 0 ? CaffeineState.remainingLabel + " left" : "On until turned off") : "Off"
            checked: CaffeineState.active
            onToggled: (c) => c ? CaffeineState.activateIndefinite() : CaffeineState.deactivate()
            last: true
        }
    }
    Section {
        title: "Session"
        FieldRow {
            label: "Lock command"
            sublabel: "Default runs your lock screen through logind/hypridle"
            value: (Settings.power.lockCommand || []).join(" ")
            onCommitted: (v) => Settings.power.lockCommand = v.trim() ? v.trim().split(/\s+/) : ["loginctl", "lock-session"]
        }
        SettingRow {
            label: "Power"
            last: true
            RowLayout {
                spacing: 6
                Button { text: "Lock"; icon: "lock"; onClicked: PowerService.lock() }
                Button { text: "Sleep"; icon: "bedtime"; onClicked: PowerService.suspend() }
                ConfirmButton { label: "Restart"; icon: "restart_alt"; onConfirmed: PowerService.reboot() }
                ConfirmButton { label: "Shut Down"; icon: "power_settings_new"; onConfirmed: PowerService.poweroff() }
            }
        }
    }

    // Two-click destructive action: the first click arms it for 3 s.
    component ConfirmButton: Button {
        id: cb
        property bool armed: false
        property string label: ""
        signal confirmed
        text: armed ? "Confirm" : label
        destructive: armed
        onClicked: {
            if (armed) { armed = false; confirmed() }
            else { armed = true; disarm.restart() }
        }
        Timer { id: disarm; interval: 3000; onTriggered: cb.armed = false }
    }
}
