// lock-preview.qml — the lock surface in an ordinary overlay window, cycling
// through its states. Never locks anything; close with `qs kill -p <this file>`.
//   qs -p ~/.config/quickshell/aqua/lock-preview.qml
//   QS_PREVIEW_OUTPUT=HDMI-A-1 qs -p …   (pick a monitor)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.lock
import qs.services

ShellRoot {
    id: root
    FontLoader {
        source: "/usr/share/fonts/ttf-material-symbols-variable/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
    }
    property string wallpaper: ""
    property int stage: 0
    readonly property var stages: [
        { shown: false, dots: 0, busy: false, msg: "",                   err: false, caps: false, ms: 3600 },
        { shown: true,  dots: 0, busy: false, msg: "",                   err: false, caps: false, ms: 1600 },
        { shown: true,  dots: 6, busy: false, msg: "",                   err: false, caps: false, ms: 1200 },
        { shown: true,  dots: 8, busy: false, msg: "",                   err: false, caps: true,  ms: 1200 },
        { shown: true,  dots: 0, busy: true,  msg: "",                   err: false, caps: false, ms: 1600 },
        { shown: true,  dots: 0, busy: false, msg: "Incorrect password", err: true,  caps: false, ms: 1600 }
    ]
    readonly property var s: stages[stage]

    PanelWindow {
        screen: {
            const want = Quickshell.env("QS_PREVIEW_OUTPUT") || "eDP-1"
            for (const s of Quickshell.screens) if (s.name === want) return s
            return null
        }
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        color: "black"
        LockSurface {
            anchors.fill: parent
            wallpaper: root.wallpaper
            dotCount: root.s.dots
            busy: root.s.busy
            message: root.s.msg
            messageIsError: root.s.err
            capsOn: root.s.caps
            username: Demo.enabled ? Demo.username : (Quickshell.env("USER") ?? "")
            revealed: root.s.shown
            shakeTrigger: root.stage === 5 ? 1 : 0
        }
    }
    // QS_PREVIEW_ONCE=1 (Settings → Lock Screen → Preview): one full cycle, then quit.
    Timer {
        interval: root.s.ms
        running: Quickshell.env("QS_PREVIEW_STAGE") === ""
        repeat: true
        onTriggered: {
            if (root.stage === root.stages.length - 1 && Quickshell.env("QS_PREVIEW_ONCE") === "1") Qt.quit()
            root.stage = (root.stage + 1) % root.stages.length
        }
    }
    Component.onCompleted: { var st = parseInt(Quickshell.env("QS_PREVIEW_STAGE")); if (!isNaN(st)) stage = st }
    Process {
        running: true
        command: ["sh", "-c", "cat \"$HOME/.local/share/wallpapers/.current\" 2>/dev/null || true"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.wallpaper = "file://" + text.trim() }
    }
}
