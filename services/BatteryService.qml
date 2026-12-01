pragma Singleton
// BatteryService.qml — every battery the machine can see, as one flat list.
//
// Two sources, merged:
//
//   1. UPower.devices — the laptop pack plus anything upowerd tracks natively
//      (HID++ mice, and Bluetooth peripherals through its own BlueZ backend).
//   2. `bluetoothctl info` on connected devices, for the ones that only publish
//      org.bluez.Battery1 and never reach upowerd. Anything already named by
//      source 1 is dropped, so a device seen twice is still one row.
//
// Source 1 is live (D-Bus property changes re-evaluate the binding); source 2
// is polled, because bluetoothctl is a one-shot with no signal to listen to.
import QtQuick
import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: root
    visible: false
    width: 0
    height: 0

    // Bluetooth batteries move over hours, not seconds — a slow poll is plenty
    // and this can sit running for the length of a lock.
    property int pollMs: 60000

    // ── Icons ─────────────────────────────────────────────────────────────
    // Material Symbols Rounded codepoints (Theme.iconFamily).
    function _iconForType(t) {
        switch (t) {
        case UPowerDeviceType.Mouse:            return ""  // mouse
        case UPowerDeviceType.Keyboard:         return ""  // keyboard
        case UPowerDeviceType.Touchpad:         return ""  // trackpad_input
        case UPowerDeviceType.Headset:          return ""  // headset_mic
        case UPowerDeviceType.Headphones:       return ""  // headphones
        case UPowerDeviceType.Speakers:         return ""  // speaker
        case UPowerDeviceType.OtherAudio:       return ""  // speaker
        case UPowerDeviceType.Phone:            return ""  // mobile
        case UPowerDeviceType.Tablet:           return ""  // tablet
        case UPowerDeviceType.Pda:              return ""  // tablet
        case UPowerDeviceType.GamingInput:      return ""  // sports_esports
        case UPowerDeviceType.Toy:              return ""  // sports_esports
        case UPowerDeviceType.Pen:              return ""  // stylus
        case UPowerDeviceType.Wearable:         return ""  // watch
        case UPowerDeviceType.Camera:           return ""  // photo_camera
        case UPowerDeviceType.Video:            return ""  // videocam
        case UPowerDeviceType.Printer:          return ""  // print
        case UPowerDeviceType.Scanner:          return ""  // scanner
        case UPowerDeviceType.RemoteControl:    return ""  // radio
        case UPowerDeviceType.Monitor:          return ""  // monitor
        case UPowerDeviceType.Computer:         return ""  // computer
        case UPowerDeviceType.Modem:            return ""  // router
        case UPowerDeviceType.Network:          return ""  // router
        case UPowerDeviceType.Ups:              return ""  // power
        case UPowerDeviceType.BluetoothGeneric: return ""  // bluetooth_connected
        default:                                return ""  // devices_other
        }
    }

    // BlueZ's freedesktop icon names, for devices upowerd never saw.
    function _iconForBluez(name) {
        if (name.indexOf("headset") >= 0)   return ""  // headset_mic
        if (name.indexOf("headphone") >= 0) return ""  // headphones
        if (name.indexOf("audio") >= 0)     return ""  // speaker
        if (name.indexOf("mouse") >= 0)     return ""  // mouse
        if (name.indexOf("keyboard") >= 0)  return ""  // keyboard
        if (name.indexOf("gaming") >= 0)    return ""  // sports_esports
        if (name.indexOf("tablet") >= 0)    return ""  // stylus
        if (name.indexOf("phone") >= 0)     return ""  // mobile
        if (name.indexOf("computer") >= 0)  return ""  // computer
        if (name.indexOf("printer") >= 0)   return ""  // print
        if (name.indexOf("camera") >= 0)    return ""  // photo_camera
        if (name.indexOf("watch") >= 0)     return ""  // watch
        return ""                                       // bluetooth_connected
    }

    function _typeLabel(t) {
        switch (t) {
        case UPowerDeviceType.Mouse:      return "Mouse"
        case UPowerDeviceType.Keyboard:   return "Keyboard"
        case UPowerDeviceType.Touchpad:   return "Touchpad"
        case UPowerDeviceType.Headset:    return "Headset"
        case UPowerDeviceType.Headphones: return "Headphones"
        case UPowerDeviceType.Speakers:   return "Speakers"
        case UPowerDeviceType.Phone:      return "Phone"
        case UPowerDeviceType.Tablet:     return "Tablet"
        case UPowerDeviceType.Pen:        return "Pen"
        case UPowerDeviceType.Wearable:   return "Wearable"
        case UPowerDeviceType.Ups:        return "UPS"
        case UPowerDeviceType.Battery:    return "Battery"
        default:                          return "Device"
        }
    }

    // ── Mains ─────────────────────────────────────────────────────────────
    // Whether a charger is attached, read straight out of sysfs because neither
    // thing upowerd offers can answer it:
    //
    //   * UPowerDevice has no `online`, so the line-power device carries no
    //     usable state in Quickshell (it is skipped in `devices` below).
    //   * UPower.onBattery is derived from battery *state*, not from the
    //     charger. When this pack reports sysfs "Not charging" upowerd sees
    //     nothing discharging and flips onBattery to false — false in exactly
    //     the case that needs it to be true. Measured over two minutes on
    //     battery: 30 of 60 samples read state=pending-charge with
    //     onBattery=false, while ADP0/online sat at 0 the whole time.
    //
    // Supplies are enumerated once at startup; each one's `online` is then
    // polled through its own FileView — a two-byte read, no process spawn.
    property int acPollMs: 2000
    property bool acOnline: false
    property var _acPaths: []

    Process {
        id: acScan
        running: true
        // One path per supply that can power the machine. The firmware's
        // `Mains` adapter (ADP0) goes online for any charger, USB-C PD
        // included, so when one exists it is the only source read. USB ports
        // are a fallback for machines without it: the UCSI driver reports a
        // port `online` as soon as *any* device is attached while it is a
        // sink (USB-C earbuds, a dongle), with no power flowing — that drew a
        // charging bolt on battery. So those are read through voltage_now,
        // which stays 0 unless a charger actually negotiated power.
        command: ["sh", "-c",
            "mains=; usb=; " +
            "for d in /sys/class/power_supply/*/; do " +
              "case $(cat \"$d/type\" 2>/dev/null) in " +
                "Mains) [ -r \"$d/online\" ] && mains=\"$mains${d}online \";; " +
                "USB|USB_PD|USB_PD_DRP|BrickID) [ -r \"$d/voltage_now\" ] && usb=\"$usb${d}voltage_now \";; " +
              "esac; " +
            "done; " +
            "for f in ${mains:-$usb}; do printf '%s\\n' \"$f\"; done"
        ]

        stdout: SplitParser {
            onRead: (line) => {
                if (line !== "") root._acPaths = root._acPaths.concat([line])
            }
        }
    }

    Instantiator {
        id: acFiles
        model: root._acPaths
        delegate: FileView {
            required property string modelData
            path: modelData
            // sysfs attributes emit no inotify events, so this is polled rather
            // than watched; blocking reads keep text() in step with the poll
            // instead of trailing it, and a two-byte sysfs read is free.
            blockLoading:  true
            blockAllReads: true
            printErrors:   false
        }
    }

    function _readAc() {
        let on = false
        for (let i = 0; i < acFiles.count; i++) {
            const f = acFiles.objectAt(i)
            if (!f) continue
            f.reload()
            // `online` reads 1; a USB `voltage_now` reads microvolts (> 0).
            if (parseInt(f.text().trim()) > 0) on = true
        }
        root.acOnline = on
    }

    Timer {
        interval:         root.acPollMs
        running:          acFiles.count > 0
        repeat:           true
        triggeredOnStart: true
        onTriggered:      root._readAc()
    }

    // ── Charging state ────────────────────────────────────────────────────
    // PendingCharge is upowerd's reading of sysfs "Not charging". This pack
    // emits it in bursts *while on battery* — the charge start/end thresholds
    // (75/80%) keep the embedded controller flipping — so on its own it is no
    // proof of a charger, and taking it at face value flashed a bolt and a
    // green charging glyph on an unplugged laptop.
    //
    // It means "plugged in, holding at the threshold" only with mains actually
    // live. Scoped to power supplies: a peripheral charging over USB is not
    // one, and has to keep reading as charging while the laptop is on its pack.
    function _isCharging(d) {
        if (d.state === UPowerDeviceState.Charging) return true
        if (d.state !== UPowerDeviceState.PendingCharge) return false
        return !d.powerSupply || root.acOnline
    }

    // ── Merged device list ────────────────────────────────────────────────
    // Plain JS objects, so consumers can hand them straight to a Repeater:
    //   { key, name, icon, percent, charging, full, isLaptop }
    // The laptop pack leads; everything else follows in name order, which keeps
    // the row from reshuffling as percentages tick.
    readonly property var devices: {
        const out  = []
        const seen = ({})
        const list = UPower.devices ? UPower.devices.values : []

        for (let i = 0; i < list.length; i++) {
            const d = list[i]
            if (!d || !d.ready) continue
            if (d.type === UPowerDeviceType.LinePower) continue
            // A device with no charge and no presence flag is a stub upowerd
            // keeps around for an unplugged bay — not something to draw.
            if (!d.isPresent && d.percentage <= 0) continue

            const name = d.model !== "" ? d.model : root._typeLabel(d.type)
            seen[name.toLowerCase()] = true

            out.push({
                key:      d.nativePath !== "" ? d.nativePath : name,
                name:     d.isLaptopBattery ? "Laptop" : name,
                icon:     d.isLaptopBattery ? "" /* laptop_mac */
                                            : root._iconForType(d.type),
                percent:  Math.round(d.percentage * 100),
                charging: root._isCharging(d),
                full:     d.state === UPowerDeviceState.FullyCharged && (!d.powerSupply || root.acOnline),
                isLaptop: d.isLaptopBattery
            })
        }

        for (let j = 0; j < root._btExtras.length; j++) {
            const b = root._btExtras[j]
            if (seen[b.name.toLowerCase()]) continue
            out.push(b)
        }

        // Demo mode: the laptop pack stays real, peripherals come from Demo.
        if (Demo.enabled) {
            for (let k = out.length - 1; k >= 0; k--) if (!out[k].isLaptop) out.splice(k, 1)
            const demo = Demo.batteryDevices
            for (let m = 0; m < demo.length; m++)
                out.push({ key: demo[m].address, name: demo[m].name, icon: root._iconForBluez(demo[m].icon),
                           percent: Math.round(demo[m].battery * 100), charging: false, full: false, isLaptop: false })
        }

        out.sort((a, b) => {
            if (a.isLaptop !== b.isLaptop) return a.isLaptop ? -1 : 1
            return a.name.localeCompare(b.name)
        })
        return out
    }

    readonly property int count: devices.length

    // ── BlueZ poll ────────────────────────────────────────────────────────
    property var _btExtras: []
    property var _btBuf: []

    function refresh() {
        if (!btProc.running) {
            root._btBuf = []
            btProc.running = true
        }
    }

    Process {
        id: btProc
        // One tab-separated line per connected device that reports a battery:
        //   MAC \t percent \t bluez-icon \t alias
        command: ["sh", "-c",
            "bluetoothctl devices Connected 2>/dev/null | awk '{print $2}' | " +
            "while read -r m; do " +
              "i=$(bluetoothctl info \"$m\" 2>/dev/null); " +
              "p=$(printf '%s\\n' \"$i\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]\\+\\)).*/\\1/p' | head -1); " +
              "[ -z \"$p\" ] && continue; " +
              "n=$(printf '%s\\n' \"$i\" | sed -n 's/^[[:space:]]*Alias:[[:space:]]*//p' | head -1); " +
              "c=$(printf '%s\\n' \"$i\" | sed -n 's/^[[:space:]]*Icon:[[:space:]]*//p' | head -1); " +
              "printf '%s\\t%s\\t%s\\t%s\\n' \"$m\" \"$p\" \"$c\" \"$n\"; " +
            "done"
        ]

        stdout: SplitParser {
            onRead: (line) => {
                const f = line.split("\t")
                if (f.length < 4) return
                const pct = parseInt(f[1])
                if (isNaN(pct)) return
                root._btBuf = root._btBuf.concat([{
                    key:      f[0],
                    name:     f[3] !== "" ? f[3] : f[0],
                    icon:     root._iconForBluez(f[2].toLowerCase()),
                    percent:  pct,
                    // BlueZ reports a level, never a direction. Nothing here is
                    // ever drawn as charging, which is the honest default.
                    charging: false,
                    full:     false,
                    isLaptop: false
                }])
            }
        }

        // Commit as one swap so the row never renders a half-built list.
        onRunningChanged: if (!running) root._btExtras = root._btBuf
    }

    Timer {
        interval:         root.pollMs
        running:          true
        repeat:           true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // ── Laptop pack summary (menu bar, island, Control Center) ────────────
    // Charging uses the same rule as _isCharging: PendingCharge only counts
    // with mains attached (see the note on acOnline). So does FullyCharged:
    // upowerd reports it for this pack at 99% with the charger unplugged (sysfs
    // "Not charging", ADP0 online 0), which drew a bolt on battery.
    readonly property var laptop: UPower.displayDevice
    readonly property bool hasLaptop: laptop !== null && laptop.isLaptopBattery
    readonly property int laptopPercent: laptop ? Math.round(laptop.percentage * 100) : 0
    readonly property bool laptopFull: laptop ? laptop.state === UPowerDeviceState.FullyCharged && acOnline : false
    readonly property bool laptopCharging: laptop ? (laptop.state === UPowerDeviceState.Charging
                                                     || ((laptop.state === UPowerDeviceState.FullyCharged
                                                          || laptop.state === UPowerDeviceState.PendingCharge) && acOnline)) : false
    readonly property string laptopTime: {
        if (!laptop) return ""
        var s = laptopCharging ? laptop.timeToFull : laptop.timeToEmpty
        if (!s || s <= 0) return ""
        var h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60)
        return (h > 0 ? h + " h " : "") + m + " min"
    }
    function levelColor(pct, charging) {
        // Returned as role names; the UI maps them to Appearance colours.
        if (charging) return "green"
        if (pct <= 15) return "red"
        if (pct <= 30) return "yellow"
        return "fg"
    }
}
