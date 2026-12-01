pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Item {
    id: root
    visible: false
    width: 0
    height: 0

    property int  totalCount:   0
    property int  pacmanCount:  0
    property int  aurCount:     0
    property int  flatpakCount: 0
    // Spinner stays up until the check finishes, and for at least 2s when
    // the user asked for it.
    readonly property bool checking: checkProc.running || minDisplayTimer.running
    // Only checks the user asked for are announced (Dynamic Island, the bar
    // icon appearing); the half-hourly background check stays silent.
    readonly property bool userChecking: checking && _manual
    property bool _manual: false
    property bool _pendingOnline: false
    onCheckingChanged: if (!checking) _manual = false

    // manual: true for user actions (the default), false for the timer.
    // Offline, the check waits for the network instead of hanging on it.
    function runCheck(manual) {
        if (manual === undefined) manual = true
        if (Demo.enabled) {
            if (manual) { _manual = true; minDisplayTimer.restart() }
            pacmanCount = Demo.updates.pacman; aurCount = Demo.updates.aur; flatpakCount = Demo.updates.flatpak
            totalCount = pacmanCount + aurCount + flatpakCount
            return
        }
        if (!NetworkService.connected) { _pendingOnline = true; return }
        if (manual) { _manual = true; minDisplayTimer.restart() }
        // Re-assigning running would kill a check already in flight
        if (!checkProc.running) checkProc.running = true
    }
    Connections {
        target: NetworkService
        function onConnectedChanged() {
            if (NetworkService.connected && root._pendingOnline) { root._pendingOnline = false; root.runCheck(false) }
        }
    }

    Timer {
        id: minDisplayTimer
        interval: 2000
    }

    Timer {
        interval:         1800000
        running:          true
        repeat:           true
        triggeredOnStart: true
        onTriggered: root.runCheck(false)
    }

    Process {
        id: checkProc
        // Each source is time-limited: on a flaky network (or right after
        // resume) these can wait minutes, which left "Checking" up for good.
        command: ["sh", "-c",
            "p=$(timeout 60 checkupdates 2>/dev/null | wc -l); " +
            "a=$(timeout 30 yay -Qua 2>/dev/null | wc -l); " +
            "f=$(timeout 30 flatpak remote-ls --updates 2>/dev/null | wc -l); " +
            "echo \"$p $a $f\""
        ]
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.trim().split(/\s+/)
                root.pacmanCount  = parseInt(parts[0]) || 0
                root.aurCount     = parseInt(parts[1]) || 0
                root.flatpakCount = parseInt(parts[2]) || 0
                root.totalCount   = root.pacmanCount + root.aurCount + root.flatpakCount
            }
        }
    }

    // Same flow as the old bar's click: a terminal running yay then flatpak,
    // re-checking once the window closes.
    function runUpdate() {
        if (updater.running || Demo.enabled) return
        updater.running = true
    }
    Process {
        id: updater
        command: [Settings.tools.terminal, "--title", "System Update", "sh", "-c",
                  "fastfetch; yay && flatpak update; echo; echo '--- Done. Press Enter to close ---'; read _"]
        onExited: root.runCheck()
    }
    readonly property bool updating: updater.running
}
