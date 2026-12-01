// VaultPopover.qml — the Authenticator: a small popup under the menu bar's key
// icon, like the macOS Passwords menu-bar extra. One per screen.
//
//   locked    Face ID-style prompt: howdy starts scanning as soon as it opens
//             (via `sudo -k -S -v`, whose PAM stack has pam_howdy first);
//             typing the password answers the same prompt.
//   codes     one row per account: issuer avatar, code, countdown ring.
//             Click copies (cleared from the clipboard after the configured
//             delay); hover for delete (second click within 3 s confirms).
//   add       paste an otpauth:// URI to fill everything, or type it in.
//
// It is its own window (not the shared popover host) so the niri rule on its
// namespace, aqua-totp, can keep it out of screencasts without blanking every
// other menu. The vault itself (gpg + keyring key, auto-lock) is
// TotpVaultState's, unchanged.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property bool isOpen: TotpVaultState.panelOpen && TotpVaultState.targetScreen !== null
                                   && TotpVaultState.targetScreen.name === modelData.name
    property string view: "codes"            // codes | add (when unlocked)
    property string query: ""

    onIsOpenChanged: {
        if (isOpen) {
            visible = true
            hideTimer.stop()
            view = "codes"
            query = ""
            if (TotpVaultState.unlocked) TotpVaultState.refreshCodes()
            else beginAuth()
            focusTimer.restart()
        } else {
            cancelAuth()
            hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 180; onTriggered: root.visible = false }
    Timer { id: focusTimer; interval: 60; onTriggered: TotpVaultState.unlocked ? keys.forceActiveFocus() : pw.forceFocus() }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    surfaceFormat.opaque: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aqua-totp"
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: card; radius: Appearance.radiusLg }

    // ── Authentication (unchanged flow from the old panel) ────────────────
    property bool authenticating: false
    property string authError: ""
    function beginAuth() {
        // Demo mode: no sudo/howdy prompt; the demo vault opens directly.
        if (Demo.enabled) { authError = ""; authenticating = false; TotpVaultState.unlockVault(); focusTimer.restart(); return }
        authError = ""
        authenticating = true
        auth.running = false
        auth.command = ["sudo", "-k", "-S", "-v"]
        auth.stdinEnabled = true
        auth.running = true
    }
    function cancelAuth() { auth.running = false; authenticating = false }
    function submitPassword() {
        if (!authenticating) beginAuth()
        auth.write(pw.text + "\n")
        pw.text = ""
    }
    Process {
        id: auth
        stdinEnabled: true
        onExited: (code) => {
            root.authenticating = false
            if (code === 0) { root.authError = ""; TotpVaultState.unlockVault(); focusTimer.restart() }
            else if (root.isOpen) { root.authError = "Not recognised — try your password again"; shake.restart() }
        }
    }

    // ── Helpers ───────────────────────────────────────────────────────────
    function parseOtpAuthUri(uri) {
        var m = uri.trim().match(/^otpauth:\/\/totp\/([^?]*)\?(.*)$/i)
        if (!m) return null
        var label = decodeURIComponent(m[1])
        var params = {}
        m[2].split("&").forEach((pair) => {
            var kv = pair.split("=")
            if (kv.length >= 2) params[decodeURIComponent(kv[0])] = decodeURIComponent(kv.slice(1).join("=").replace(/\+/g, " "))
        })
        if (!params.secret) return null
        var issuer = params.issuer || ""
        var account = label
        var c = label.indexOf(":")
        if (c >= 0) {
            account = label.substring(c + 1).trim()
            if (!issuer) issuer = label.substring(0, c).trim()
        }
        return { label: account, issuer: issuer, secret: params.secret.replace(/\s+/g, "").toUpperCase(),
                 digits: parseInt(params.digits) || 6, period: parseInt(params.period) || 30,
                 algo: (params.algorithm || "SHA1").toUpperCase() }
    }
    function pretty(code) {
        if (!code) return "••• •••"
        var h = Math.ceil(code.length / 2)
        return code.substring(0, h) + " " + code.substring(h)
    }
    readonly property var avatarColors: ["#0a84ff", "#30d158", "#ff9f0a", "#ff375f", "#bf5af2", "#64d2ff", "#ffd60a", "#ac8e68"]
    function avatarColor(s) {
        var h = 0
        for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0
        return avatarColors[h % avatarColors.length]
    }
    readonly property var filtered: {
        var out = []
        var q = query.toLowerCase()
        for (var i = 0; i < TotpVaultState.entries.count; i++) {
            var e = TotpVaultState.entries.get(i)
            if (!q || (e.issuer + " " + e.label).toLowerCase().indexOf(q) >= 0)
                out.push({ id: e.id, issuer: e.issuer, label: e.label, period: e.period || 30 })
        }
        return out
    }

    // ── Card ──────────────────────────────────────────────────────────────
    MouseArea { anchors.fill: parent; onClicked: TotpVaultState.closePanel() }
    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: root.view === "add" ? root.view = "codes" : TotpVaultState.closePanel()
    }

    GlassRect {
        id: card
        readonly property real w: 340
        readonly property real h: Math.min(body.implicitHeight + 24, root.height - 20)
        readonly property real ax: TotpVaultState.anchorX >= 0 ? TotpVaultState.anchorX : root.width - 260
        width: w
        height: h
        x: Math.max(8, Math.min(root.width - w - 8, ax - w / 2))
        // Drops down from behind the bar, like the other bar popovers.
        property real drop: root.isOpen ? 1 : 0
        Behavior on drop { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        y: 6 - (1 - drop) * (h + 16)
        opacity: drop > 0.01 ? 1 : 0
        radius: Appearance.radiusLg
        color: Appearance.glass
        Behavior on height { NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    implicitWidth: 28; implicitHeight: 28; radius: 8
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#ffd60a" }
                        GradientStop { position: 1; color: "#ff9f0a" }
                    }
                    Icon { anchors.centerIn: parent; name: "key"; fill: 1; size: 17; color: "#ffffff" }
                }
                ColumnLayout {
                    spacing: -1
                    Layout.fillWidth: true
                    Label { text: root.view === "add" ? "Add Account" : "Authenticator"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle }
                    Label {
                        visible: TotpVaultState.unlocked && root.view === "codes"
                        text: TotpVaultState.entries.count + (TotpVaultState.entries.count === 1 ? " account" : " accounts")
                        secondary: true
                        font.pixelSize: Appearance.fsCaption
                    }
                }
                IconButton {
                    visible: TotpVaultState.unlocked
                    icon: root.view === "add" ? "close" : "add"
                    iconSize: 18
                    onClicked: root.view = root.view === "add" ? "codes" : "add"
                }
                IconButton {
                    visible: TotpVaultState.unlocked
                    icon: "lock"
                    iconSize: 17
                    onClicked: { TotpVaultState.lockVault(); TotpVaultState.closePanel() }
                }
            }

            // ── Locked ────────────────────────────────────────────────────
            ColumnLayout {
                visible: !TotpVaultState.unlocked
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.bottomMargin: 4
                spacing: 10
                Icon {
                    id: lockGlyph
                    Layout.alignment: Qt.AlignHCenter
                    name: root.authenticating ? "face" : "lock"
                    size: 40
                    color: root.authError ? Appearance.red : Appearance.accent
                    SequentialAnimation on opacity {
                        running: root.authenticating
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) lockGlyph.opacity = 1
                        NumberAnimation { to: 0.45; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                    }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.authenticating ? "Look at the camera, or enter your password" : "Authenticator is locked"
                    secondary: true
                }
                TextField {
                    id: pw
                    Layout.fillWidth: true
                    password: true
                    icon: "password"
                    placeholder: "Password"
                    onAccepted: root.submitPassword()
                    transform: Translate { id: shakeX }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: shakeX; property: "x"; to: -10; duration: 50 }
                        NumberAnimation { target: shakeX; property: "x"; to: 10; duration: 70 }
                        NumberAnimation { target: shakeX; property: "x"; to: -6; duration: 70 }
                        NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
                    }
                }
                Label {
                    visible: root.authError !== ""
                    Layout.alignment: Qt.AlignHCenter
                    text: root.authError
                    color: Appearance.red
                    font.pixelSize: Appearance.fsSmall
                }
                Button {
                    Layout.fillWidth: true
                    primary: true
                    text: root.authenticating ? "Unlock" : "Try Again"
                    onClicked: pw.text ? root.submitPassword() : root.beginAuth()
                }
            }

            // ── Codes ─────────────────────────────────────────────────────
            TextField {
                visible: TotpVaultState.unlocked && root.view === "codes" && TotpVaultState.entries.count > 4
                Layout.fillWidth: true
                icon: "search"
                placeholder: "Search"
                onTextChanged: root.query = text
            }
            ColumnLayout {
                visible: TotpVaultState.unlocked && root.view === "codes" && TotpVaultState.entries.count === 0
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                spacing: 8
                Icon { Layout.alignment: Qt.AlignHCenter; name: "shield_lock"; size: 36; color: Appearance.fg3 }
                Label { Layout.alignment: Qt.AlignHCenter; text: "No accounts yet"; secondary: true }
                Button { Layout.alignment: Qt.AlignHCenter; text: "Add Account"; icon: "add"; onClicked: root.view = "add" }
            }
            ListView {
                id: list
                visible: TotpVaultState.unlocked && root.view === "codes" && root.filtered.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 380)
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: root.filtered
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property string code: TotpVaultState.codes[modelData.id] || ""
                    readonly property int secsLeft: modelData.period - (TotpVaultState.nowSec % modelData.period)
                    property bool copied: false
                    property bool armed: false
                    width: ListView.view.width
                    height: 54
                    radius: Appearance.radiusMd
                    color: rma.containsMouse ? Appearance.hover : "transparent"
                    Timer { id: copiedT; interval: 1200; onTriggered: row.copied = false }
                    Timer { id: armT; interval: 3000; onTriggered: row.armed = false }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 10
                        Rectangle {
                            implicitWidth: 32; implicitHeight: 32; radius: 16
                            color: root.avatarColor(row.modelData.issuer || row.modelData.label)
                            Label {
                                anchors.centerIn: parent
                                text: (row.modelData.issuer || row.modelData.label || "?").charAt(0).toUpperCase()
                                color: "#ffffff"
                                font.weight: Font.Bold
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Label {
                                Layout.fillWidth: true
                                text: row.modelData.issuer || row.modelData.label
                                font.weight: Font.DemiBold
                            }
                            Label {
                                Layout.fillWidth: true
                                visible: !!row.modelData.issuer
                                text: row.modelData.label
                                secondary: true
                                font.pixelSize: Appearance.fsCaption
                            }
                        }
                        Label {
                            text: row.copied ? "Copied" : root.pretty(row.code)
                            mono: !row.copied
                            font.pixelSize: row.copied ? Appearance.fsSmall : Appearance.fsTitle + 3
                            font.weight: Font.DemiBold
                            font.letterSpacing: row.copied ? 0 : 1
                            color: row.copied ? Appearance.green : row.secsLeft <= 5 ? Appearance.red : Appearance.fg
                        }
                        Item {
                            implicitWidth: 24; implicitHeight: 24
                            Ring {
                                anchors.fill: parent
                                stroke: 2.5
                                value: row.secsLeft / row.modelData.period
                                color: row.secsLeft <= 5 ? Appearance.red : Appearance.accent
                                Label {
                                    anchors.centerIn: parent
                                    text: row.secsLeft
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    secondary: true
                                }
                            }
                        }
                    }
                    MouseArea {
                        id: rma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { if (row.code) { TotpVaultState.copyCode(row.code); row.copied = true; copiedT.restart() } }
                    }
                    // Delete: appears on hover, top-left like a macOS close button.
                    Rectangle {
                        visible: rma.containsMouse || delMa.containsMouse || row.armed
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 2
                        width: row.armed ? delLabel.implicitWidth + 16 : 16
                        height: 16
                        radius: 8
                        color: row.armed ? Appearance.red : Appearance.control
                        Behavior on width { NumberAnimation { duration: Appearance.durFast } }
                        Icon { visible: !row.armed; anchors.centerIn: parent; name: "close"; size: 11; color: Appearance.fg2 }
                        Label { id: delLabel; visible: row.armed; anchors.centerIn: parent; text: "Delete"; color: "#ffffff"; font.pixelSize: 10; font.weight: Font.Bold }
                        MouseArea {
                            id: delMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (row.armed) TotpVaultState.deleteEntry(row.modelData.id)
                                else { row.armed = true; armT.restart() }
                            }
                        }
                    }
                }
            }
            Label {
                visible: TotpVaultState.unlocked && root.view === "codes" && TotpVaultState.entries.count > 0
                Layout.alignment: Qt.AlignHCenter
                text: "Click a code to copy it"
                tertiary: true
                font.pixelSize: Appearance.fsCaption
            }

            // ── Add ───────────────────────────────────────────────────────
            ColumnLayout {
                id: addForm
                visible: TotpVaultState.unlocked && root.view === "add"
                Layout.fillWidth: true
                spacing: 8
                property string algo: "SHA1"
                property string uriError: ""
                function reset() {
                    uri.text = ""; issuer.text = ""; account.text = ""; secret.text = ""
                    digits.text = "6"; period.text = "30"; algo = "SHA1"; uriError = ""
                }
                readonly property bool canSave: account.text.trim() !== "" && secret.text.trim() !== ""

                TextField {
                    id: uri
                    Layout.fillWidth: true
                    icon: "link"
                    placeholder: "Paste an otpauth:// link"
                    onTextChanged: {
                        if (!text.trim()) { addForm.uriError = ""; return }
                        var p = root.parseOtpAuthUri(text)
                        if (!p) { addForm.uriError = "That isn't an otpauth://totp/ link"; return }
                        addForm.uriError = ""
                        issuer.text = p.issuer; account.text = p.label; secret.text = p.secret
                        digits.text = String(p.digits); period.text = String(p.period)
                        addForm.algo = ["SHA1", "SHA256", "SHA512"].indexOf(p.algo) >= 0 ? p.algo : "SHA1"
                    }
                }
                Label { visible: addForm.uriError !== ""; text: addForm.uriError; color: Appearance.red; font.pixelSize: Appearance.fsCaption }
                Label { text: "or enter it yourself"; tertiary: true; font.pixelSize: Appearance.fsCaption; Layout.alignment: Qt.AlignHCenter }
                TextField { id: issuer; Layout.fillWidth: true; placeholder: "Service (e.g. GitHub)" }
                TextField { id: account; Layout.fillWidth: true; placeholder: "Account (e.g. you@example.com)" }
                TextField { id: secret; Layout.fillWidth: true; placeholder: "Secret key (base32)"; password: true }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    TextField { id: digits; implicitWidth: 56; text: "6"; placeholder: "Digits" }
                    TextField { id: period; implicitWidth: 56; text: "30"; placeholder: "Secs" }
                    SegmentedControl {
                        Layout.fillWidth: true
                        model: [{ label: "SHA1", value: "SHA1" }, { label: "SHA256", value: "SHA256" }, { label: "SHA512", value: "SHA512" }]
                        current: addForm.algo
                        onSelected: (v) => addForm.algo = v
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Item { Layout.fillWidth: true }
                    Button { text: "Cancel"; onClicked: { addForm.reset(); root.view = "codes" } }
                    Button {
                        text: "Add"
                        primary: true
                        enabled_: addForm.canSave
                        onClicked: {
                            TotpVaultState.addEntry({
                                label: account.text.trim(), issuer: issuer.text.trim(),
                                secret: secret.text.trim().replace(/\s+/g, "").toUpperCase(),
                                digits: parseInt(digits.text) || 6, period: parseInt(period.text) || 30,
                                algo: addForm.algo
                            })
                            addForm.reset()
                            root.view = "codes"
                        }
                    }
                }
            }
        }
    }
}
