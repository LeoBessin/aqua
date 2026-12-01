// ChatPage.qml — a Lumen conversation, macOS chat-app style: your messages as
// accent bubbles on the right, replies as plain Markdown on the left with
// copyable code blocks, and a rounded composer at the bottom.
//
// The conversation lives in LumenService; this page mirrors it into a
// ListModel so a streaming reply only updates its own row (re-assigning the
// whole array on every token would rebuild the list and lose the scroll).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

Item {
    id: root

    // ── Mirror ────────────────────────────────────────────────────────────
    ListModel { id: msgs }          // roles: role, content, image
    property string _shownId: "-"
    function sync() {
        var ms = LumenService.messages
        if (LumenService.currentId !== _shownId || ms.length < msgs.count) {
            msgs.clear()
            _shownId = LumenService.currentId
        }
        var grew = false
        for (var i = 0; i < ms.length; i++) {
            if (i < msgs.count) {
                if (msgs.get(i).content !== ms[i].content) msgs.setProperty(i, "content", ms[i].content)
            } else {
                msgs.append({ role: ms[i].role, content: ms[i].content || "", image: !!ms[i].image })
                grew = true
            }
        }
        if (grew || LumenService.streaming) Qt.callLater(() => list.positionViewAtEnd())
    }
    Connections {
        target: LumenService
        function onMessagesChanged() { root.sync() }
        function onCurrentIdChanged() { root.sync() }
    }
    Component.onCompleted: sync()
    Connections {
        target: ShellState
        function onLumenInputSerialChanged() {
            if (ShellState.lumenPage !== "chat") return
            input.text = ShellState.lumenInput
            input.forceActiveFocus()
            input.cursorPosition = input.length
        }
    }

    // Fenced code becomes its own block with a Copy button.
    function segments(text) {
        var out = []
        var parts = (text || "").split("```")
        for (var i = 0; i < parts.length; i++) {
            if (i % 2 === 0) { if (parts[i].trim().length) out.push({ code: false, text: parts[i], lang: "" }) }
            else {
                var lines = parts[i].split("\n")
                var code = lines.slice(1).join("\n").replace(/\n$/, "")
                out.push({ code: true, text: code, lang: lines[0].trim() })
            }
        }
        return out
    }
    function copy(text) { Quickshell.execDetached(["wl-copy", text]) }

    // ── Attachment ────────────────────────────────────────────────────────
    property string attachPath: ""
    property string attachB64: ""
    readonly property bool vision: LemonadeService.isVisionModel(LumenService.model)
    function attach(path) {
        attachPath = path
        attachB64 = ""
        b64.command = ["base64", "-w0", path]
        b64.running = true
    }
    Process {
        id: b64
        stdout: StdioCollector { onStreamFinished: root.attachB64 = text.trim() }
    }

    function send() {
        if (LumenService.send(input.text, attachB64)) {
            input.text = ""
            attachPath = ""
            attachB64 = ""
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            Layout.leftMargin: 22
            Layout.rightMargin: 14
            spacing: 10
            ColumnLayout {
                spacing: -1
                Layout.fillWidth: true
                Label {
                    text: LumenService.current ? LumenService.current.title : "New Chat"
                    font.pixelSize: Appearance.fsTitle
                    font.weight: Font.Bold
                    Layout.fillWidth: true
                }
                Label {
                    text: LumenService.model || "No model selected"
                    secondary: true
                    font.pixelSize: Appearance.fsCaption
                }
            }
            IconButton {
                visible: msgs.count > 0
                icon: "delete"
                iconSize: 18
                onClicked: LumenService.deleteChat(LumenService.currentId)
            }
            IconButton { icon: "edit_square"; iconSize: 18; onClicked: LumenService.newChat() }
        }
        Separator { Layout.fillWidth: true }

        // Server banner
        Rectangle {
            visible: !LemonadeService.serverRunning && LemonadeService.statusChecked
            Layout.fillWidth: true
            Layout.margins: 14
            implicitHeight: 44
            radius: Appearance.radiusMd
            color: Appearance.alpha(Appearance.orange, 0.14)
            border.width: 1
            border.color: Appearance.alpha(Appearance.orange, 0.35)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 8
                Icon { name: "power_off"; size: 18; color: Appearance.orange }
                Label { text: "The local AI server isn't running."; Layout.fillWidth: true }
                Button {
                    text: LemonadeService.starting ? "Starting…" : "Start Lemonade"
                    primary: true
                    enabled_: !LemonadeService.starting
                    onClicked: LemonadeService.startServer()
                }
            }
        }

        // Messages
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Empty state
            ColumnLayout {
                anchors.centerIn: parent
                visible: msgs.count === 0
                spacing: 14
                LumenMark { Layout.alignment: Qt.AlignHCenter; size: 56 }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "How can I help?"
                    font.pixelSize: Appearance.fsLarge - 4
                    font.weight: Font.Bold
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Runs entirely on this machine."
                    secondary: true
                }
                GridLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8
                    Repeater {
                        model: [
                            { i: "lightbulb", t: "Explain a concept", p: "Explain in simple terms: " },
                            { i: "terminal", t: "Write a shell command", p: "Write a shell one-liner that " },
                            { i: "summarize", t: "Summarize text", p: "Summarize this:\n\n" },
                            { i: "bug_report", t: "Fix my code", p: "Find the bug in this code:\n\n```\n\n```" }
                        ]
                        Rectangle {
                            required property var modelData
                            implicitWidth: 220
                            implicitHeight: 44
                            radius: Appearance.radiusMd
                            color: sma.containsMouse ? Appearance.cardHover : Appearance.card
                            border.width: 1
                            border.color: Appearance.separator
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                spacing: 10
                                Icon { name: modelData.i; size: 18; color: Appearance.accent }
                                Label { text: modelData.t; Layout.fillWidth: true }
                            }
                            MouseArea {
                                id: sma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { input.text = modelData.p; input.forceActiveFocus(); input.cursorPosition = modelData.p.indexOf("\n\n```\n") >= 0 ? modelData.p.length - 4 : modelData.p.length }
                            }
                        }
                    }
                }
            }

            ListView {
                id: list
                anchors.fill: parent
                visible: msgs.count > 0
                clip: true
                spacing: 18
                topMargin: 18
                bottomMargin: 18
                model: msgs
                boundsBehavior: Flickable.StopAtBounds
                QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                delegate: Item {
                    id: msg
                    required property string role
                    required property string content
                    required property bool image
                    required property int index
                    readonly property bool mine: role === "user"
                    readonly property bool typing: !mine && content === "" && LumenService.streaming && index === msgs.count - 1
                    width: ListView.view.width
                    implicitHeight: mine ? bubble.height : reply.implicitHeight

                    // You
                    Rectangle {
                        id: bubble
                        visible: msg.mine
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        width: Math.min(ut.implicitWidth + 28, parent.width * 0.7)
                        height: ut.implicitHeight + 18 + (msg.image ? 22 : 0)
                        radius: 18
                        color: Appearance.accent
                        TextEdit {
                            id: ut
                            x: 14; y: 9
                            width: parent.width - 28
                            text: msg.mine ? msg.content : ""
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: Appearance.onAccent
                            font.family: Appearance.font
                            font.pixelSize: Appearance.fsBody + 1
                            selectionColor: Appearance.alpha(Appearance.onAccent, 0.3)
                        }
                        RowLayout {
                            visible: msg.image
                            anchors.left: ut.left
                            anchors.top: ut.bottom
                            anchors.topMargin: 4
                            spacing: 4
                            Icon { name: "image"; size: 14; color: Appearance.onAccent }
                            Label { text: "Image attached"; color: Appearance.onAccent; font.pixelSize: Appearance.fsCaption }
                        }
                    }

                    // Lumen
                    RowLayout {
                        id: reply
                        visible: !msg.mine
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 22
                        anchors.rightMargin: 40
                        spacing: 12
                        LumenMark { size: 24; Layout.alignment: Qt.AlignTop }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            // Typing indicator
                            Row {
                                visible: msg.typing
                                spacing: 5
                                Layout.topMargin: 6
                                Repeater {
                                    model: 3
                                    Rectangle {
                                        required property int index
                                        width: 7; height: 7; radius: 3.5
                                        color: Appearance.fg3
                                        SequentialAnimation on opacity {
                                            running: msg.typing
                                            loops: Animation.Infinite
                                            PauseAnimation { duration: index * 160 }
                                            NumberAnimation { to: 0.25; duration: 320 }
                                            NumberAnimation { to: 1; duration: 320 }
                                        }
                                    }
                                }
                            }
                            Repeater {
                                model: msg.mine ? [] : root.segments(msg.content)
                                delegate: Loader {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    sourceComponent: modelData.code ? codeC : textC
                                    Component {
                                        id: textC
                                        TextEdit {
                                            text: modelData.text
                                            textFormat: TextEdit.MarkdownText
                                            readOnly: true
                                            selectByMouse: true
                                            wrapMode: TextEdit.Wrap
                                            color: Appearance.fg
                                            font.family: Appearance.font
                                            font.pixelSize: Appearance.fsBody + 1
                                            selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                                            onLinkActivated: (l) => Qt.openUrlExternally(l)
                                        }
                                    }
                                    Component {
                                        id: codeC
                                        Rectangle {
                                            implicitHeight: codeCol.implicitHeight
                                            radius: Appearance.radiusMd
                                            color: Appearance.dark ? "#141416" : "#f2f2f5"
                                            border.width: 1
                                            border.color: Appearance.separator
                                            ColumnLayout {
                                                id: codeCol
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                spacing: 0
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    Layout.leftMargin: 12
                                                    Layout.rightMargin: 6
                                                    Layout.topMargin: 4
                                                    Label { text: modelData.lang || "code"; tertiary: true; font.pixelSize: Appearance.fsCaption; Layout.fillWidth: true }
                                                    Button {
                                                        id: cpy
                                                        property bool done: false
                                                        text: done ? "Copied" : "Copy"
                                                        icon: done ? "check" : "content_copy"
                                                        implicitHeight: 24
                                                        onClicked: { root.copy(modelData.text); done = true; cpyReset.restart() }
                                                        Timer { id: cpyReset; interval: 1400; onTriggered: cpy.done = false }
                                                    }
                                                }
                                                TextEdit {
                                                    Layout.fillWidth: true
                                                    Layout.margins: 12
                                                    Layout.topMargin: 4
                                                    text: modelData.text
                                                    readOnly: true
                                                    selectByMouse: true
                                                    wrapMode: TextEdit.WrapAnywhere
                                                    color: Appearance.fg
                                                    font.family: Appearance.fontMono
                                                    font.pixelSize: Appearance.fsSmall + 1
                                                    selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            // Copy whole reply
                            Row {
                                visible: !msg.typing && msg.content !== "" && !(LumenService.streaming && msg.index === msgs.count - 1)
                                spacing: 2
                                IconButton { icon: "content_copy"; iconSize: 14; iconColor: Appearance.fg3; onClicked: root.copy(msg.content) }
                            }
                        }
                    }
                }
            }
        }

        // Composer
        Rectangle {
            id: composer
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 18
            implicitHeight: Math.min(200, inputFlick.contentHeight + 22) + (root.attachPath ? 30 : 0)
            radius: 20
            color: Appearance.card
            border.width: drop.containsDrag ? 2 : 1
            border.color: drop.containsDrag ? Appearance.accent : input.activeFocus ? Appearance.alpha(Appearance.accent, 0.5) : Appearance.separator

            // Drop an image onto the composer to attach it (vision models).
            DropArea {
                id: drop
                anchors.fill: parent
                enabled: root.vision
                onDropped: (d) => {
                    if (d.hasUrls && String(d.urls[0]).startsWith("file://"))
                        root.attach(decodeURIComponent(String(d.urls[0]).substring(7)))
                }
            }

            RowLayout {
                id: attachRow
                visible: root.attachPath !== ""
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.leftMargin: 14
                anchors.topMargin: 8
                spacing: 6
                Icon { name: "image"; size: 15; color: Appearance.accent }
                Label { text: root.attachPath.substring(root.attachPath.lastIndexOf("/") + 1); font.pixelSize: Appearance.fsSmall; Layout.maximumWidth: 300 }
                IconButton { icon: "close"; iconSize: 13; onClicked: { root.attachPath = ""; root.attachB64 = "" } }
            }

            RowLayout {
                anchors.fill: parent
                anchors.topMargin: root.attachPath ? 30 : 0
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 6
                IconButton {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 6
                    visible: root.vision
                    icon: "add_photo_alternate"
                    iconSize: 18
                    iconColor: Appearance.fg2
                    onClicked: pathField.visible = !pathField.visible
                }
                Flickable {
                    id: inputFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 11
                    Layout.bottomMargin: 11
                    contentHeight: input.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    QQC.TextArea.flickable: QQC.TextArea {
                        id: input
                        placeholderText: LemonadeService.serverRunning ? "Message Lumen" : "Start the server to chat"
                        placeholderTextColor: Appearance.fg3
                        wrapMode: TextEdit.Wrap
                        color: Appearance.fg
                        font.family: Appearance.font
                        font.pixelSize: Appearance.fsBody + 1
                        selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                        padding: 0
                        leftPadding: 6
                        background: null
                        Keys.onReturnPressed: (e) => {
                            if (e.modifiers & Qt.ShiftModifier) e.accepted = false
                            else root.send()
                        }
                        Keys.onEnterPressed: root.send()
                    }
                }
                // Send / stop
                Rectangle {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 7
                    readonly property bool canSend: input.text.trim() !== "" && LemonadeService.serverRunning && !!LumenService.model
                    implicitWidth: 30; implicitHeight: 30; radius: 15
                    color: LumenService.streaming ? Appearance.fg : canSend ? Appearance.accent : Appearance.control
                    Icon {
                        anchors.centerIn: parent
                        name: LumenService.streaming ? "stop" : "arrow_upward"
                        fill: 1
                        size: 18
                        color: LumenService.streaming ? Appearance.window : parent.canSend ? Appearance.onAccent : Appearance.fg3
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: LumenService.streaming ? LumenService.stop() : root.send()
                    }
                }
            }
        }
        // Path entry for an image (alternative to dropping one).
        TextField {
            id: pathField
            visible: false
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.bottomMargin: 12
            icon: "image"
            placeholder: "Path to an image, then Enter (or drop one on the field above)"
            onAccepted: { if (text.trim()) root.attach(text.trim()); text = ""; visible = false }
        }
    }
}
