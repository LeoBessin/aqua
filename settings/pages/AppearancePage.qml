import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Appearance"
    subtitle: "Light or dark, the accent colour, and how the theme follows your wallpaper."

    // Mode cards, macOS style.
    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Repeater {
            model: [{ v: "light", l: "Light" }, { v: "dark", l: "Dark" }, { v: "auto", l: "Auto" }]
            ColumnLayout {
                id: mc
                required property var modelData
                readonly property bool sel: Settings.appearance.mode === modelData.v
                spacing: 6
                Rectangle {
                    implicitWidth: 118; implicitHeight: 76
                    radius: Appearance.radiusMd
                    border.width: mc.sel ? 3 : 1
                    border.color: mc.sel ? Appearance.accent : Appearance.separator
                    clip: true
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: mc.modelData.v === "dark" ? "#1c1c1e" : "#f2f2f7" }
                        GradientStop { position: 0.5; color: mc.modelData.v === "dark" ? "#1c1c1e" : "#f2f2f7" }
                        GradientStop { position: 0.501; color: mc.modelData.v === "light" ? "#f2f2f7" : "#1c1c1e" }
                        GradientStop { position: 1; color: mc.modelData.v === "light" ? "#f2f2f7" : "#1c1c1e" }
                    }
                    Rectangle { x: 10; y: 10; width: 98; height: 8; radius: 3; color: Appearance.alpha(Appearance.accent, 0.9) }
                    Rectangle { x: 10; y: 26; width: 60; height: 38; radius: 6; color: mc.modelData.v === "dark" ? "#3a3a3c" : "#ffffff"; border.width: 1; border.color: "#33000000" }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.appearance.mode = mc.modelData.v }
                }
                Label { Layout.alignment: Qt.AlignHCenter; text: mc.modelData.l; font.weight: mc.sel ? Font.DemiBold : Font.Normal }
            }
        }
    }

    Section {
        title: "Theme"
        ChoiceRow {
            label: "Colours from"
            model: [{ label: "Wallpaper", value: "wallpaper" }, { label: "Accent colour", value: "preset" }]
            current: Settings.appearance.themeSource
            onSelected: (v) => Settings.appearance.themeSource = v
        }
        SettingRow {
            label: "Accent colour"
            sublabel: Settings.appearance.themeSource === "wallpaper" ? "Used when colours don't come from the wallpaper" : ThemeEngine.preset(Settings.appearance.preset).name
            Row {
                spacing: 8
                Repeater {
                    model: ThemeEngine.presets
                    Rectangle {
                        required property var modelData
                        width: 22; height: 22; radius: 11
                        color: modelData.color
                        border.width: Settings.appearance.preset === modelData.id ? 3 : 0
                        border.color: Appearance.alpha(Appearance.fg, 0.6)
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Settings.appearance.preset = modelData.id; Settings.appearance.themeSource = "preset" }
                        }
                    }
                }
            }
        }
        ChoiceRow {
            label: "Palette style"
            model: ThemeEngine.schemeTypes
            current: Settings.appearance.schemeType
            onSelected: (v) => Settings.appearance.schemeType = v
            last: true
        }
    }

    Section {
        title: "Materials"
        ChoiceRow {
            label: "Glass"
            model: [{ label: "Liquid", value: "liquid" }, { label: "Frosted", value: "frost" }]
            current: Settings.appearance.glassStyle
            onSelected: (v) => Settings.appearance.glassStyle = v
        }
        SliderRow {
            visible: Appearance.liquidGlass
            label: "Refraction"
            sublabel: "How far the glass edge bends the wallpaper (menu bar, Dock)"
            from: 0; to: 2; decimals: 2; suffix: "×"
            value: Settings.appearance.glassRefraction
            onMoved: (v) => Settings.appearance.glassRefraction = v
        }
        SliderRow {
            visible: Appearance.liquidGlass
            label: "Dispersion"
            sublabel: "Colour fringing where the edge bends the light"
            from: 0; to: 0.5; decimals: 2
            value: Settings.appearance.glassDispersion
            onMoved: (v) => Settings.appearance.glassDispersion = v
        }
        SliderRow {
            label: "Glass brightness"
            sublabel: "Lifts the glass colour toward grey (dark mode) or white (light mode)"
            from: 0; to: 1; decimals: 2
            value: Settings.appearance.glassBrightness
            onMoved: (v) => Settings.appearance.glassBrightness = v
        }
        SliderRow {
            label: "Glass opacity"
            sublabel: "How much of what's behind panels shows through. Over bright content panels stay dense enough for text to read"
            from: 0.4; to: 0.95; decimals: 2
            value: Settings.appearance.transparency
            onMoved: (v) => Settings.appearance.transparency = v
        }
        SliderRow {
            label: "Colour tint"
            sublabel: "0 is neutral grey like macOS; 1 takes on the theme's hue"
            from: 0; to: 1; decimals: 2
            value: Settings.appearance.tint
            onMoved: (v) => Settings.appearance.tint = v
        }
        SliderRow {
            label: "Corner roundness"
            from: 0.5; to: 1.6; decimals: 2; suffix: "×"
            value: Settings.appearance.radiusScale
            onMoved: (v) => Settings.appearance.radiusScale = v
        }
        ChoiceRow {
            label: "Font"
            model: [{ label: "SF Pro", value: "SF Pro Display" }, { label: "Inter", value: "Inter" }, { label: "Cantarell", value: "Cantarell" }]
            current: Settings.appearance.fontFamily
            onSelected: (v) => Settings.appearance.fontFamily = v
            last: true
        }
    }

    Section {
        title: "Windows"
        footer: Settings.appearance.applyNiri
            ? "Applied to niri as you drag. The top gap is measured from the menu bar."
            : "Turn on Niri window borders below to change these."
        SliderRow {
            label: "Border thickness"
            sublabel: "0 hides the border"
            enabled: Settings.appearance.applyNiri
            opacity: enabled ? 1 : 0.45
            from: 0; to: 8; stepSize: 1; suffix: " px"
            value: Settings.appearance.borderWidth
            onMoved: (v) => Settings.appearance.borderWidth = v
        }
        SliderRow {
            label: "Gap between windows"
            enabled: Settings.appearance.applyNiri
            opacity: enabled ? 1 : 0.45
            from: 0; to: 32; stepSize: 1; suffix: " px"
            value: Settings.appearance.windowGap
            onMoved: (v) => Settings.appearance.windowGap = v
        }
        SliderRow {
            label: "Gap to screen edge"
            enabled: Settings.appearance.applyNiri
            opacity: enabled ? 1 : 0.45
            from: 0; to: 48; stepSize: 1; suffix: " px"
            value: Settings.appearance.edgeGap
            onMoved: (v) => Settings.appearance.edgeGap = v
            last: true
        }
    }

    Section {
        title: "Cursor"
        footer: Settings.appearance.applyNiri
            ? "niri and most apps switch right away; apps that draw their own cursor (X11, some Qt) follow when reopened."
            : "Turn on Niri window borders below to change the cursor."
        SettingRow {
            label: "Theme"
            enabled: Settings.appearance.applyNiri
            opacity: enabled ? 1 : 0.45
            Dropdown {
                implicitWidth: 220
                model: ThemeEngine.cursorThemes
                current: Settings.appearance.cursorTheme
                onSelected: (v) => Settings.appearance.cursorTheme = v
            }
        }
        SliderRow {
            label: "Size"
            enabled: Settings.appearance.applyNiri
            opacity: enabled ? 1 : 0.45
            from: 16; to: 64; stepSize: 4; suffix: " px"
            value: Settings.appearance.cursorSize
            onMoved: (v) => Settings.appearance.cursorSize = v
            last: true
        }
    }

    Section {
        title: "Apply theme to"
        footer: "Colours are generated with matugen. Kitty reloads instantly; GTK and Qt apps (Dolphin, KDE Wallet) pick up the change when reopened. Your original gtk.css is kept as gtk.css.pre-aqua."
        ToggleRow { label: "Kitty"; icon: "terminal"; iconTint: "#3a3a3c"; checked: Settings.appearance.applyKitty; onToggled: (c) => Settings.appearance.applyKitty = c }
        ToggleRow { label: "GTK 3 & 4 apps"; icon: "web_asset"; iconTint: "#5e5ce6"; checked: Settings.appearance.applyGtk; onToggled: (c) => Settings.appearance.applyGtk = c }
        ToggleRow { label: "Qt & KDE apps"; icon: "widgets"; iconTint: "#0a84ff"; checked: Settings.appearance.applyQt; onToggled: (c) => Settings.appearance.applyQt = c }
        ToggleRow { label: "Niri window borders"; icon: "select_window"; iconTint: "#30d158"; checked: Settings.appearance.applyNiri; onToggled: (c) => Settings.appearance.applyNiri = c }
        SettingRow {
            label: ThemeEngine.busy ? "Generating…" : "Regenerate now"
            last: true
            Button { text: "Apply"; primary: true; enabled_: !ThemeEngine.busy; onClicked: ThemeEngine.regenerate() }
        }
    }
}
