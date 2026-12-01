pragma Singleton
// Colors.qml — the generated Material scheme, read from matugen's output.
//
// matugen/templates/colors.json writes BOTH the light and the dark scheme for the
// current seed, so flipping Appearance between light and dark is instant and never
// waits on a matugen run. Until the first run (or if the file is broken) the
// built-in graphite fallback below is used, so the shell never renders unstyled.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string path: Quickshell.env("HOME") + "/.local/state/aqua/colors.json"

    // Monotonic counter bumped on every successful load; ThemeEngine watches it
    // to know a generation finished.
    property int generation: 0
    property string seed: "#8e8e93"

    property var dark:  _fallbackDark
    property var light: _fallbackLight

    // Graphite — neutral greys with a blue accent, close to macOS defaults.
    readonly property var _fallbackDark: ({
        primary: "#0a84ff", on_primary: "#ffffff", primary_container: "#0a3d7a", on_primary_container: "#d6e6ff",
        secondary: "#bec6dc", secondary_container: "#3e4759", tertiary: "#dcbce0", tertiary_container: "#563e5c",
        surface: "#1c1c1e", surface_dim: "#141416", surface_bright: "#3a3a3c",
        surface_container_lowest: "#0e0e10", surface_container_low: "#1c1c1e", surface_container: "#232325",
        surface_container_high: "#2c2c2e", surface_container_highest: "#3a3a3c",
        on_surface: "#f2f2f7", on_surface_variant: "#aeaeb2", outline: "#8e8e93", outline_variant: "#48484a",
        error: "#ff453a"
    })
    readonly property var _fallbackLight: ({
        primary: "#007aff", on_primary: "#ffffff", primary_container: "#d6e6ff", on_primary_container: "#001b3d",
        secondary: "#565e71", secondary_container: "#dae2f9", tertiary: "#705574", tertiary_container: "#fad8fd",
        surface: "#f5f5f7", surface_dim: "#e5e5ea", surface_bright: "#ffffff",
        surface_container_lowest: "#ffffff", surface_container_low: "#f9f9fb", surface_container: "#f2f2f7",
        surface_container_high: "#e5e5ea", surface_container_highest: "#d1d1d6",
        on_surface: "#1c1c1e", on_surface_variant: "#48484a", outline: "#8e8e93", outline_variant: "#c7c7cc",
        error: "#ff3b30"
    })

    function _apply(text) {
        try {
            var j = JSON.parse(text)
            if (!j.dark || !j.light) throw "missing schemes"
            root.dark = Object.assign({}, _fallbackDark, j.dark)
            root.light = Object.assign({}, _fallbackLight, j.light)
            if (j.seed) root.seed = j.seed
            root.generation++
        } catch (e) {
            console.warn("Colors: ignoring malformed", root.path, "—", e)
        }
    }

    FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root._apply(text())
    }
}
