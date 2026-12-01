import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components
import ".."

Page {
    id: page
    title: "Dock"
    property string addQuery: ""

    Section {
        ToggleRow { label: "Show the Dock"; checked: Settings.dock.enabled; onToggled: (c) => Settings.dock.enabled = c }
        ToggleRow { label: "Automatically hide and show"; checked: Settings.dock.autoHide; onToggled: (c) => Settings.dock.autoHide = c }
        SliderRow {
            label: "Size"
            from: 32; to: 72; stepSize: 1; suffix: " px"
            value: Settings.dock.iconSize
            onMoved: (v) => Settings.dock.iconSize = Math.round(v)
        }
        SliderRow {
            label: "Magnification"
            from: 1; to: 2.2; decimals: 2; suffix: "×"
            value: Settings.dock.magnification
            onMoved: (v) => Settings.dock.magnification = v
        }
        ToggleRow { label: "Show open apps that aren't kept"; checked: Settings.dock.showRunning; onToggled: (c) => Settings.dock.showRunning = c }
        ToggleRow { label: "Show Launchpad"; checked: Settings.dock.showLaunchpad; onToggled: (c) => Settings.dock.showLaunchpad = c; last: true }
    }

    function setPinned(list) { Settings.dock.pinned = list }

    Section {
        title: "Kept in Dock"
        footer: "Right-click an app in the Dock to keep or remove it too."
        Repeater {
            model: Settings.dock.pinned
            delegate: SettingRow {
                required property string modelData
                required property int index
                readonly property var entry: DesktopEntries.byId(modelData)
                label: entry ? entry.name : modelData + " (not installed)"
                sublabel: modelData
                RowLayout {
                    spacing: 2
                    IconImage { implicitSize: 24; source: AppsService.iconFor(entry) }
                    IconButton {
                        icon: "arrow_upward"; iconSize: 15
                        onClicked: { var p = Settings.dock.pinned.slice(); if (index > 0) { p.splice(index - 1, 0, p.splice(index, 1)[0]); page.setPinned(p) } }
                    }
                    IconButton {
                        icon: "arrow_downward"; iconSize: 15
                        onClicked: { var p = Settings.dock.pinned.slice(); if (index < p.length - 1) { p.splice(index + 1, 0, p.splice(index, 1)[0]); page.setPinned(p) } }
                    }
                    IconButton { icon: "remove_circle"; iconSize: 16; iconColor: Appearance.red; onClicked: page.setPinned(Settings.dock.pinned.filter(x => x !== modelData)) }
                }
            }
        }
        SettingRow {
            label: "Add an app"
            last: page.addQuery === ""
            TextField { implicitWidth: 240; icon: "search"; placeholder: "App name"; onTextChanged: page.addQuery = text }
        }
        Repeater {
            model: page.addQuery === "" ? [] : AppsService.list.filter(e => e.name.toLowerCase().indexOf(page.addQuery.toLowerCase()) >= 0
                                                                       && Settings.dock.pinned.indexOf(e.id) < 0).slice(0, 6)
            delegate: SettingRow {
                required property var modelData
                label: modelData.name
                sublabel: modelData.id
                clickable: true
                onClicked: page.setPinned(Settings.dock.pinned.concat([modelData.id]))
                RowLayout {
                    IconImage { implicitSize: 24; source: AppsService.iconFor(modelData) }
                    Icon { name: "add_circle"; size: 18; color: Appearance.green }
                }
            }
        }
    }
}
