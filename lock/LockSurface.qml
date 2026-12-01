// LockSurface.qml — what each monitor shows while locked (macOS style).
//
// Two states, synced across monitors by lock.qml's `revealed`:
//   shade   sharp wallpaper, big clock and date, optional widgets
//   auth    the wallpaper blurs and dims, the avatar and password pill rise
// No authentication can start from the shade — a stray keypress on a closed
// lid must not wake the camera. Typing a character reveals and types it.
//
// Keys (unchanged from the old lock): Enter submits (empty Enter = face only);
// Backspace, Ctrl+Backspace / Ctrl+U / Ctrl+W clear; Esc clears, then shades.
// Password dots are drawn, not a TextInput, so several monitors never fight
// over focus.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root

    property string wallpaper: ""
    property int    dotCount: 0
    property bool   busy: false
    property string message: ""
    property bool   messageIsError: false
    property bool   capsOn: false
    property string username: ""
    property int    shakeTrigger: 0
    property bool   revealed: false

    signal typed(string ch)
    signal backspacePressed()
    signal clearPressed()
    signal submitPressed()
    signal capsDetected(bool on)
    signal revealRequested()
    signal shadeRequested()

    focus: true

    property real progress: revealed ? 1 : 0
    Behavior on progress { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    readonly property bool caps: capsOn || CapsLockService.on

    // ── Wallpaper ─────────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: "#000000" }
    Image {
        id: wall
        anchors.fill: parent
        source: root.wallpaper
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
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.12 + root.progress * 0.22
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.revealRequested()
    }

    // ── Clock ─────────────────────────────────────────────────────────────
    SystemClock { id: clock; precision: SystemClock.Seconds }

    ColumnLayout {
        id: clockCol
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.09 - root.progress * 20
        spacing: -6
        scale: 1 - root.progress * 0.12
        transformOrigin: Item.Top

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#55000000"
            shadowBlur: 0.6
            shadowVerticalOffset: 2
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(clock.date, "dddd d MMMM")
            color: "#e6ffffff"
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            color: "#eeffffff"
            font.pixelSize: 128
            font.weight: Font.Bold
            font.letterSpacing: -2
        }
    }

    // ── Widgets (shade only) ─────────────────────────────────────────────
    // Frosted cards chosen in Settings → Lock Screen; they fade out as the
    // password page rises.
    LockWidgets {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clockCol.bottom
        anchors.topMargin: 26
        maxWidth: Math.min(740, root.width - 80)
        backdrop: wall
        visible: Settings.lock.showWidgets && opacity > 0.01
        opacity: 1 - root.progress
    }

    // ── Account + password ────────────────────────────────────────────────
    ColumnLayout {
        id: auth
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.1 - (1 - root.progress) * 30
        spacing: 12
        opacity: root.progress

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 76; implicitHeight: 76; radius: 38
            // Same avatar as System Settings: the accent, lighter at the top.
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(Appearance.accent, 1.2) }
                GradientStop { position: 1; color: Appearance.accent }
            }
            Image {
                id: face
                anchors.fill: parent
                anchors.margins: 1
                source: Demo.enabled ? "" : "file://" + Quickshell.env("HOME") + "/.face"
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: faceMask
                }
            }
            Rectangle { id: faceMask; anchors.fill: face; radius: width / 2; visible: false; layer.enabled: true }
            Label {
                anchors.centerIn: parent
                visible: face.status !== Image.Ready
                text: root.username.charAt(0).toUpperCase()
                color: Appearance.onAccent
                font.pixelSize: 32
                font.weight: Font.DemiBold
            }
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.username
            color: "#ffffff"
            font.pixelSize: Appearance.fsTitle + 1
            font.weight: Font.DemiBold
        }

        // The pill: dots, busy pulse, caps indicator; shakes on failure.
        Rectangle {
            id: pill
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 230
            implicitHeight: 34
            radius: 17
            color: "#2effffff"
            border.width: 1
            border.color: root.messageIsError ? "#aaff6961" : "#40ffffff"
            transform: Translate { id: shakeX }

            Label {
                anchors.centerIn: parent
                visible: root.dotCount === 0 && !root.busy
                text: "Enter Password"
                color: "#88ffffff"
            }
            Row {
                anchors.centerIn: parent
                spacing: 6
                visible: root.dotCount > 0
                Repeater {
                    model: Math.min(root.dotCount, 18)
                    Rectangle { width: 7; height: 7; radius: 3.5; color: "#ffffff" }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                visible: root.busy && root.dotCount === 0
                width: 10; height: 10; radius: 5
                color: "#ffffff"
                SequentialAnimation on opacity {
                    running: root.busy
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.2; duration: 500 }
                    NumberAnimation { from: 0.2; to: 1; duration: 500 }
                }
            }
            Icon {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: root.caps
                name: "keyboard_capslock"
                size: 16
                color: "#ccffffff"
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.caps && root.dotCount > 0 && !root.busy
                width: 26; height: 26; radius: 13
                color: "#40ffffff"
                Icon { anchors.centerIn: parent; name: "arrow_forward"; size: 16; color: "#ffffff" }
                MouseArea { anchors.fill: parent; onClicked: root.submitPressed() }
            }

            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeX; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -8; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.message !== "" ? root.message
                : root.caps ? "Caps Lock is on"
                : "Enter your password, or press Enter for Face ID"
            color: root.messageIsError ? "#ffb4ab" : "#aaffffff"
            font.pixelSize: Appearance.fsSmall
        }
    }

    // Shade hint
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        opacity: (1 - root.progress) * 0.75
        text: "Click or start typing to unlock"
        color: "#ffffff"
        font.pixelSize: Appearance.fsSmall
    }

    // ── Keyboard ──────────────────────────────────────────────────────────
    Keys.onPressed: (event) => {
        event.accepted = true
        const chorded = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter
        const isPrintable = !chorded && event.text.length > 0 && event.text.charCodeAt(0) >= 0x20

        if (!root.revealed) {
            if (isEnter) { root.revealRequested(); return }
            if (!isPrintable) return
            root.revealRequested()
        }
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.submitPressed(); return
        case Qt.Key_Backspace:
            if (event.modifiers & Qt.ControlModifier) root.clearPressed()
            else root.backspacePressed()
            return
        case Qt.Key_Escape:
            if (root.dotCount > 0) root.clearPressed()
            else root.shadeRequested()
            return
        }
        if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_U || event.key === Qt.Key_W)) {
            root.clearPressed(); return
        }
        if (!isPrintable) return
        if (/^[A-Za-z]$/.test(event.text)) {
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0
            root.capsDetected((event.text === event.text.toUpperCase()) !== shift)
        }
        root.typed(event.text)
    }
    onShakeTriggerChanged: if (shakeTrigger > 0) shake.restart()
}
