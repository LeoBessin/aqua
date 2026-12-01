// lock.qml — aqua lock screen (separate instance from the shell, on purpose:
// a crashed shell must never take the session lock down with it).
//
// Run:      qs -p ~/.config/quickshell/aqua/lock.qml -n     (-n: refuse a second lock)
// Wired to: ~/.config/hypr/hypridle.conf → lock_cmd, reached by
//           `loginctl lock-session` (keybind, idle timeout, System menu → Lock).
// Unlock without auth (hypridle unlock_cmd, or recovery from a TTY):
//   XDG_RUNTIME_DIR=/run/user/1000 qs -p ~/.config/quickshell/aqua/lock.qml ipc call lock unlock
// Never `pkill qs`: killing a lock client without unlocking leaves the
// compositor's blank fallback surface up.
//
// Auth is ported unchanged from the previous lock (~/.config/quickshell/lock):
//   1. /etc/pam.d/login    — password only, no camera.
//   2. /etc/pam.d/hyprlock — howdy (face) then password; started ONLY after
//                            stage 1 rejects, or on an empty Enter. If it falls
//                            through to asking for a password we abort() rather
//                            than answer, so pam_faillock never counts two
//                            strikes for one wrong password.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.config
import qs.lock

ShellRoot {
    id: root

    FontLoader {
        source: "/usr/share/fonts/ttf-material-symbols-variable/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
    }

    // ── Shared state (above the per-screen surfaces) ─────────────────────
    property string password: ""
    property string wallpaper: ""
    property bool   busy: false
    property string message: ""
    property bool   messageIsError: false
    property bool   capsOn: false
    property int    shakeTrigger: 0

    // false = shade page (clock + widgets), true = auth page. Lives here rather
    // than in LockSurface so every monitor slides at the same time.
    property bool   revealed: false

    // The password typed for the attempt currently in flight. Held separately so
    // the visible buffer can be cleared without losing the in-flight value.
    property string submitted: ""

    // True when stage 2 was invoked directly by an empty Enter rather than by a
    // rejected password. Only changes the wording of a stage 2 failure.
    property bool faceOnly: false

    // ── Page transitions ─────────────────────────────────────────────────
    function reveal() {
        if (revealed) return
        revealed = true
        idleReturn.restart()
    }

    // Back to the clock page. The buffer goes with it: a half-typed password
    // must not survive an idle return and sit there for whoever walks up next.
    function shade() {
        idleReturn.stop()
        revealed = false
        password = ""
        message = ""
        messageIsError = false
    }

    // Any typing postpones the idle return.
    function touch() { if (revealed) idleReturn.restart() }

    function submit() {
        // Belt and braces — LockSurface already refuses to submit from the
        // shade page, and stage 2 would otherwise wake the camera from it.
        if (!revealed) return
        if (busy) return
        touch()
        message = ""
        messageIsError = false

        // Empty field: skip the password stage and go straight to the camera.
        if (password.length === 0) {
            busy = true
            faceOnly = true
            tryFace()
            return
        }

        busy = true
        faceOnly = false
        submitted = password

        // Stage 1: password only. No camera.
        if (!pamPassword.active) pamPassword.start()
    }

    // Stage 2: howdy. Reached either by an empty Enter or by a rejected password.
    function tryFace() {
        message = "Looking for your face…"
        messageIsError = false
        if (!pamFace.active) pamFace.start()
    }

    function fail(text) {
        touch()
        busy = false
        faceOnly = false
        submitted = ""
        password = ""
        messageIsError = true
        message = text
        shakeTrigger++
    }

    function succeed() {
        idleReturn.stop()
        busy = false
        faceOnly = false
        submitted = ""
        message = ""
        messageIsError = false
        lock.locked = false
    }

    // Stage 2 gave up. Report what the user actually attempted.
    function faceFailed() {
        fail(faceOnly ? "Face not recognised" : "Incorrect password")
    }

    // ── Lock ─────────────────────────────────────────────────────────────
    WlSessionLock {
        id: lock
        locked: true

        surface: WlSessionLockSurface {
            // Opaque base: the compositor must never see through this surface.
            color: "#000000"

            LockSurface {
                anchors.fill: parent

                wallpaper: root.wallpaper
                dotCount: root.password.length
                busy: root.busy
                message: root.message
                messageIsError: root.messageIsError
                capsOn: root.capsOn
                username: Quickshell.env("USER") ?? ""
                shakeTrigger: root.shakeTrigger
                revealed: root.revealed

                onTyped: (ch) => { if (!root.busy) { root.password += ch; root.touch() } }
                onBackspacePressed: if (!root.busy) { root.password = root.password.slice(0, -1); root.touch() }
                onClearPressed: if (!root.busy) { root.password = ""; root.touch() }
                onSubmitPressed: root.submit()
                onCapsDetected: (on) => root.capsOn = on
                onRevealRequested: root.reveal()
                onShadeRequested: root.shade()
            }
        }

        onLockedChanged: if (!locked) quit.start()
    }

    // An auth page left untouched drops back to the clock page. Never while an
    // attempt is in flight — howdy alone can outlast this interval.
    Timer {
        id: idleReturn
        interval: 30000
        onTriggered: if (!root.busy) root.shade()
    }

    // Give the compositor a moment to process the unlock before the process
    // exits. Dying while still locked would leave the fallback surface up.
    Timer {
        id: quit
        interval: 400
        onTriggered: Qt.quit()
    }

    // Release the lock without authenticating:
    //
    //   qs -p ~/.config/quickshell/aqua/lock.qml ipc call lock unlock
    //
    // This is what hypridle's unlock_cmd calls, so `loginctl unlock-session`
    // still works. Note it must NOT be `pkill qs` — that would kill the bar too,
    // and killing a lock client without unlocking leaves the compositor's blank
    // fallback surface up.
    //
    // Any process running as this user can call this. That is the same exposure
    // the previous setup had, where `pkill hyprlock` unlocked the session — the
    // lock defends against physical access, not local code execution.
    //
    // It is also the recovery path if this UI ever wedges. From a TTY (Ctrl+Alt+F2):
    //   XDG_RUNTIME_DIR=/run/user/1000 qs -p ~/.config/quickshell/aqua/lock.qml ipc call lock unlock
    IpcHandler {
        target: "lock"
        function unlock(): void {
            idleReturn.stop()
            root.message = ""
            root.busy = false
            lock.locked = false
        }
    }

    // ── Stage 1: password (no camera) ────────────────────────────────────
    PamContext {
        id: pamPassword
        configDirectory: "/etc/pam.d"
        config: "login"

        onResponseRequiredChanged: {
            if (pamPassword.responseRequired) pamPassword.respond(root.submitted)
        }

        onCompleted: (result) => {
            if (result === PamResult.Success)  { root.succeed(); return }
            if (result === PamResult.MaxTries) { root.fail("Too many attempts"); return }
            if (result === PamResult.Error)    { root.fail("Authentication error"); return }
            // Plain rejection — now, and only now, give the camera a turn.
            root.tryFace()
        }

        onError: (err) => root.fail("PAM: " + PamError.toString(err))
    }

    // ── Stage 2: howdy, only after a rejected password ───────────────────
    PamContext {
        id: pamFace
        configDirectory: "/etc/pam.d"
        config: "hyprlock"

        onResponseRequiredChanged: {
            // howdy declined and PAM has fallen through to `include login`,
            // which now wants a password. Abort rather than answer: on the
            // empty-Enter path there is no password to give, and on the
            // rejected-password path it is already known to be wrong — sending
            // it again would cost a second pam_faillock strike for one mistake.
            if (pamFace.responseRequired) {
                pamFace.abort()
                root.faceFailed()
            }
        }

        onCompleted: (result) => {
            if (result === PamResult.Success) root.succeed()
            else if (result === PamResult.MaxTries) root.fail("Too many attempts")
            else root.faceFailed()
        }

        // abort() surfaces here too; faceFailed() has already run in that case,
        // so only report if the attempt is somehow still in flight.
        onError: (err) => {
            if (root.busy) root.faceFailed()
        }
    }

    // ── Wallpaper ────────────────────────────────────────────────────────
    // Same Process+SplitParser pattern the bar's NotificationCenter uses to read
    // the marker. One-shot at startup: a wallpaper change while locked is not
    // picked up, which is fine for a surface nobody is looking at.
    Process {
        running: true
        command: ["sh", "-c", "cat \"$HOME/.local/share/wallpapers/.current\" 2>/dev/null || true"]
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim()
                if (p !== "") root.wallpaper = "file://" + p
            }
        }
    }
}
