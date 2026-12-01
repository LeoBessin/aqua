// Aqua — SDDM login screen matching the aqua lock screen
// (~/.config/quickshell/aqua/lock/LockSurface.qml).
//
//   shade  sharp wallpaper, date and big clock, frosted Calendar and Battery
//          cards. Click or start typing to continue.
//   auth   the wallpaper blurs and dims, the avatar and password pill rise;
//          user / session / keyboard-layout chips sit under the field.
// Sleep / Restart / Shut Down are along the bottom on both pages (Restart and
// Shut Down need a second click). SDDM creates one of these per screen.
//
// The login logic is carried over from the previous glasslock theme: SDDM's
// user/session models mirrored into arrays, sddm.login(), the failure shake,
// a 25 s no-response timeout and the 30 s idle return to the clock.
//
// Everything read at runtime must be readable by the sddm user (not $HOME):
// the wallpaper and the generated colours come from /var/lib/sddm-wallpaper,
// written there by the aqua shell (see theme.conf).

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "components"

Item {
    id: root
    width: 1920
    height: 1080

    // ── State ────────────────────────────────────────────────────────────
    property bool   revealed: false
    property string buffer: ""
    property bool   busy: false
    property string message: ""
    property bool   messageIsError: false
    property bool   capsInferred: false
    readonly property bool capsOn: (typeof keyboard !== "undefined" && keyboard && keyboard.capsLock) || capsInferred

    property var users: []        // [{ name, realName, icon }]
    property var sessions: []     // [name]
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    readonly property var currentUser: users[userIndex] || ({ name: userModel.lastUser, realName: "", icon: "" })
    readonly property string displayName: currentUser.realName !== "" ? currentUser.realName : currentUser.name
    // SDDM hands every user without a picture its stock silhouette
    // (<FacesDir or theme>/faces/.face.icon). That isn't a real picture: show
    // the initial instead, like the lock screen does.
    readonly property string faceUrl: {
        const i = currentUser.icon || ""
        if (i === "" || /\/faces\/\.face\.icon$/.test(i)) return ""
        return i.indexOf("/") === 0 ? "file://" + i : i
    }

    readonly property var layouts: {
        const out = []
        if (typeof keyboard === "undefined" || !keyboard || !keyboard.layouts) return out
        for (let i = 0; i < keyboard.layouts.length; i++)
            out.push(keyboard.layouts[i].shortName || keyboard.layouts[i].longName)
        return out
    }

    // Accent from the shell's generated scheme (falls back to macOS blue).
    property color accent: "#0a84ff"
    property color accentText: "#ffffff"
    function readColors() {
        if (!config.Colors) return
        const x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            try { const j = JSON.parse(x.responseText); if (j.dark && j.dark.primary) { root.accent = j.dark.primary; root.accentText = j.dark.on_primary || "#ffffff" } } catch (e) {}
        }
        x.open("GET", "file://" + config.Colors)
        x.send()
    }

    Repeater {
        model: userModel
        delegate: Item {
            Component.onCompleted: {
                const u = root.users.slice()
                u[index] = { name: model.name, realName: model.realName || "", icon: model.icon || "" }
                root.users = u
            }
        }
    }
    Repeater {
        model: sessionModel
        delegate: Item {
            Component.onCompleted: {
                const s = root.sessions.slice()
                s[index] = model.name
                root.sessions = s
            }
        }
    }

    FontLoader { source: "fonts/SFPRODISPLAYREGULAR.OTF" }
    FontLoader { source: "fonts/SFPRODISPLAYMEDIUM.OTF" }
    FontLoader { source: "fonts/SFPRODISPLAYBOLD.OTF" }

    // ── Auth ─────────────────────────────────────────────────────────────
    function submit() {
        if (busy) return
        busy = true
        message = ""
        messageIsError = false
        sddm.login(currentUser.name, buffer, sessionIndex)
    }
    function clearBuffer() { buffer = ""; capsInferred = false }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.clearBuffer()
            root.message = "Incorrect password"
            root.messageIsError = true
            shake.restart()
        }
        function onLoginSucceeded() { busyTimeout.stop() }
    }
    // Never leave the pulse going forever if the daemon stays silent.
    Timer {
        id: busyTimeout
        interval: 25000
        running: root.busy
        onTriggered: {
            root.busy = false
            root.message = "No response from the login service"
            root.messageIsError = true
        }
    }
    // The auth page falls back to the clock when left alone, like the lock screen.
    Timer {
        id: idleReturn
        interval: 30000
        running: root.revealed && !root.busy && root.buffer === "" && !root.chipOpen
        onTriggered: root.revealed = false
    }
    function reveal() { revealed = true; idleReturn.restart() }

    readonly property bool chipOpen: userChip.open || sessionChip.open || layoutChip.open
    Component.onCompleted: { root.forceActiveFocus(); readColors() }

    // ── Transition ───────────────────────────────────────────────────────
    property real progress: revealed ? 1 : 0
    Behavior on progress { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    // ── Wallpaper ────────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: "#000000" }
    Image {
        id: wall
        anchors.fill: parent
        source: config.Background ? "file://" + config.Background : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        scale: 1 + root.progress * 0.04
    }
    MultiEffect {
        anchors.fill: wall
        source: wall
        scale: wall.scale
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.1
        opacity: root.progress
        visible: opacity > 0.01 && wall.status === Image.Ready
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.12 + root.progress * 0.22 }
    MouseArea {
        anchors.fill: parent
        onClicked: { if (root.chipOpen) { userChip.open = sessionChip.open = layoutChip.open = false } else root.reveal(); root.forceActiveFocus() }
    }

    // ── Clock ────────────────────────────────────────────────────────────
    QtObject { id: clock; property date now: new Date() }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }

    ColumnLayout {
        id: clockCol
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.09 - root.progress * 20
        spacing: -6
        scale: 1 - root.progress * 0.12
        transformOrigin: Item.Top
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#55000000"; shadowBlur: 0.6; shadowVerticalOffset: 2 }

        Txt {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(clock.now, "dddd d MMMM")
            color: "#e6ffffff"
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
        Txt {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(clock.now, "HH:mm")
            color: "#eeffffff"
            font.pixelSize: 128
            font.weight: Font.Bold
            font.letterSpacing: -2
        }
    }

    // ── Widgets (shade only) ─────────────────────────────────────────────
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clockCol.bottom
        anchors.topMargin: 26
        spacing: 16
        opacity: 1 - root.progress
        visible: opacity > 0.01
        MiniCalendar { backdrop: wall }
        BatteryCard { backdrop: wall; path: config.BatteryPath || "/sys/class/power_supply/BAT0" }
    }

    // ── Account + password ───────────────────────────────────────────────
    ColumnLayout {
        id: auth
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: power.top
        anchors.bottomMargin: 48 - (1 - root.progress) * 30
        spacing: 12
        opacity: root.progress
        visible: opacity > 0.01

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 84; implicitHeight: 84; radius: 42
            // Same avatar as aqua's System Settings: the accent, lighter at the top.
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(root.accent, 1.2) }
                GradientStop { position: 1; color: root.accent }
            }
            Image {
                id: face
                anchors.fill: parent
                anchors.margins: 1
                source: root.faceUrl
                fillMode: Image.PreserveAspectCrop
                visible: false
                layer.enabled: true
            }
            Rectangle { id: faceMask; anchors.fill: face; radius: width / 2; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: face
                source: face
                visible: face.status === Image.Ready
                maskEnabled: true
                maskSource: faceMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
            Txt {
                anchors.centerIn: parent
                visible: face.status !== Image.Ready
                text: root.displayName.charAt(0).toUpperCase()
                color: root.accentText
                font.pixelSize: 34
                font.weight: Font.DemiBold
            }
        }
        Txt {
            Layout.alignment: Qt.AlignHCenter
            text: root.displayName
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        // Password pill: dots, busy pulse, Caps Lock glyph; shakes on failure.
        Rectangle {
            id: pill
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 236
            implicitHeight: 34
            radius: 17
            color: "#2effffff"
            border.width: 1
            border.color: root.messageIsError ? "#aaff6961" : "#40ffffff"
            transform: Translate { id: shakeX }

            Txt {
                anchors.centerIn: parent
                visible: root.buffer.length === 0 && !root.busy
                text: "Enter Password"
                color: "#88ffffff"
            }
            Row {
                anchors.centerIn: parent
                spacing: 6
                visible: root.buffer.length > 0 && !root.busy
                Repeater {
                    model: Math.min(root.buffer.length, 18)
                    Rectangle { width: 7; height: 7; radius: 3.5; color: "#ffffff" }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                visible: root.busy
                width: 10; height: 10; radius: 5
                color: "#ffffff"
                SequentialAnimation on opacity {
                    running: root.busy
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.2; duration: 500 }
                    NumberAnimation { from: 0.2; to: 1; duration: 500 }
                }
            }
            Glyph {
                anchors.right: parent.right
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                visible: root.capsOn
                name: "keyboard_capslock"
                size: 16
                color: "#ccffffff"
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.capsOn && root.buffer.length > 0 && !root.busy
                width: 26; height: 26; radius: 13
                color: arrowMa.containsMouse ? root.accent : "#40ffffff"
                Glyph { anchors.centerIn: parent; name: "arrow_forward"; size: 16 }
                MouseArea { id: arrowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.submit() }
            }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeX; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -8; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
            }
        }

        Txt {
            Layout.alignment: Qt.AlignHCenter
            text: root.message !== "" ? root.message : root.capsOn ? "Caps Lock is on" : "Enter your password to log in"
            color: root.messageIsError ? "#ffb4ab" : "#aaffffff"
            font.pixelSize: 12
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            spacing: 8
            Chip {
                id: userChip
                visible: root.users.length > 1
                accent: root.accent
                icon: "person"
                text: root.displayName
                items: root.users.map(u => u.realName || u.name)
                currentIndex: root.userIndex
                onPicked: (i) => { root.userIndex = i; root.clearBuffer(); root.message = "" }
                onClosed: root.forceActiveFocus()
            }
            Chip {
                id: sessionChip
                accent: root.accent
                icon: "desktop_windows"
                text: root.sessions[root.sessionIndex] || "Session"
                items: root.sessions
                currentIndex: root.sessionIndex
                onPicked: (i) => root.sessionIndex = i
                onClosed: root.forceActiveFocus()
            }
            Chip {
                id: layoutChip
                visible: root.layouts.length > 0
                accent: root.accent
                icon: "keyboard"
                text: root.layouts[keyboard.currentLayout] || ""
                items: root.layouts
                currentIndex: keyboard.currentLayout
                onPicked: (i) => keyboard.currentLayout = i
                onClosed: root.forceActiveFocus()
            }
        }
    }

    // Shade hint
    Txt {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: power.top
        anchors.bottomMargin: 40
        opacity: (1 - root.progress) * 0.75
        text: "Click or start typing to log in"
        font.pixelSize: 12
    }

    // ── Power ────────────────────────────────────────────────────────────
    RowLayout {
        id: power
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        spacing: 34
        visible: !root.busy
        PowerButton { visible: sddm.canSuspend; icon: "bedtime"; label: "Sleep"; onActivated: sddm.suspend() }
        PowerButton { visible: sddm.canHibernate; icon: "mode_standby"; label: "Hibernate"; onActivated: sddm.hibernate() }
        PowerButton { visible: sddm.canReboot; icon: "restart_alt"; label: "Restart"; confirm: true; onActivated: sddm.reboot() }
        PowerButton { visible: sddm.canPowerOff; icon: "power_settings_new"; label: "Shut Down"; confirm: true; onActivated: sddm.powerOff() }
    }

    // ── Keyboard (ported from the lock screen) ───────────────────────────
    focus: true
    Keys.onPressed: (event) => {
        event.accepted = true
        if (root.revealed) idleReturn.restart()

        const chorded = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter
        const isPrintable = !chorded && event.text.length > 0 && event.text.charCodeAt(0) >= 0x20

        if (!root.revealed) {
            if (isEnter) { root.reveal(); return }
            if (!isPrintable) return
            root.reveal()
        }
        if (root.busy) return
        if (isEnter) { root.submit(); return }

        switch (event.key) {
        case Qt.Key_Backspace:
            if (event.modifiers & Qt.ControlModifier) root.clearBuffer()
            else root.buffer = root.buffer.slice(0, -1)
            return
        case Qt.Key_Escape:
            if (root.chipOpen) { userChip.open = sessionChip.open = layoutChip.open = false; return }
            if (root.buffer.length > 0) root.clearBuffer()
            else { root.message = ""; root.messageIsError = false; root.revealed = false }
            return
        }
        if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_U || event.key === Qt.Key_W)) {
            root.clearBuffer()
            return
        }
        if (!isPrintable) return
        // Fallback for when the keyboard backend can't report Caps Lock.
        if (/^[A-Za-z]$/.test(event.text)) {
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0
            root.capsInferred = (event.text === event.text.toUpperCase()) !== shift
        }
        if (root.messageIsError) { root.message = ""; root.messageIsError = false }
        root.buffer += event.text
    }
}
