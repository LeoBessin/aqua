// MenuBar.qml — the top bar, one per screen. Three zones rendered from
// Settings.bar.left/center/right through WidgetRegistry; the center zone is
// truly centred (the Dynamic Island sits over it).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    readonly property bool floating: Settings.bar.style === "floating"
    readonly property bool plain: Settings.bar.style === "transparent"   // no background, outline or hairline
    readonly property int inset: Appearance.barGap
    readonly property bool shown: !Settings.bar.autoHide || hover.hovered || ShellState.popover !== ""

    anchors { top: true; left: true; right: true }
    implicitHeight: Appearance.barHeight + inset
    exclusiveZone: Settings.bar.autoHide ? 0 : implicitHeight
    color: "transparent"
    surfaceFormat.opaque: false

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aqua-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // No BackgroundEffect here: the bar is intentionally unblurred.

    // Caffeine: the Wayland idle inhibitor needs a surface; the bar is always up.
    IdleInhibitor {
        enabled: CaffeineState.active
        window: root
    }

    HoverHandler { id: hover }

    Item {
        id: body
        anchors.fill: parent
        anchors.leftMargin: root.inset
        anchors.rightMargin: root.inset
        anchors.topMargin: root.inset
        opacity: root.shown ? 1 : 0
        transform: Translate { y: root.shown ? 0 : -Appearance.barHeight }
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }

        // Transparent style: a soft shade from the top edge fading out at the
        // bar's bottom, like macOS, so the bar stays legible on bright walls.
        Rectangle {
            anchors.fill: parent
            visible: root.plain && Settings.bar.shade
            gradient: Gradient {
                GradientStop { position: 0.0; color: Appearance.barShadeTop }
                GradientStop { position: 1.0; color: Appearance.alpha(Appearance.barShadeTop, 0) }
            }
        }
        Rectangle {
            id: bg
            visible: !root.plain
            anchors.fill: parent
            radius: root.floating ? Appearance.radiusMd : 0
            color: Appearance.liquidGlass ? "transparent" : Appearance.barGlass
            border.width: !Appearance.liquidGlass && (root.floating || Settings.bar.showBorder) ? 1 : 0
            border.color: Appearance.separator
            Behavior on color { ColorAnimation { duration: Appearance.durMed } }
        }
        // Liquid glass: the bar only ever sits over the wallpaper (it reserves its
        // space), so it refracts the wallpaper itself rather than a blur.
        Loader {
            anchors.fill: parent
            active: Appearance.liquidGlass && !root.plain
            sourceComponent: LiquidGlass {
                color: Appearance.barGlass
                radius: bg.radius
                backdrop: wall
                screenPos: Qt.point(body.x, body.y)
            }
        }
        WallpaperBackdrop {
            id: wall
            screen: root.modelData
            active: Appearance.liquidGlass && !root.plain
        }
        // Hairline under a flush bar, like the macOS menu bar.
        Rectangle {
            visible: !root.floating && !root.plain && !Appearance.liquidGlass
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Appearance.alpha("#000000", Appearance.dark ? 0.35 : 0.06)
        }

        Zone {
            ids: Settings.bar.left
            anchors.left: parent.left
            anchors.leftMargin: Appearance.barPad - Appearance.barItemPad + 4
        }
        Zone {
            ids: Settings.bar.center
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Zone {
            ids: Settings.bar.right
            anchors.right: parent.right
            anchors.rightMargin: Appearance.barPad - Appearance.barItemPad + 4
        }
    }

    component Zone: RowLayout {
        id: zone
        property var ids: []
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.barSpacing
        Repeater {
            model: zone.ids
            delegate: Loader {
                required property string modelData
                readonly property var meta: WidgetRegistry.get(modelData)
                Layout.fillHeight: true
                active: meta !== null
                visible: item !== null && item.show
                source: meta ? Qt.resolvedUrl("widgets/" + meta.file) : ""
                onLoaded: {
                    item.barScreen = root.screen
                    item.barWindow = root
                    item.widgetId = modelData
                }
            }
        }
    }
}
