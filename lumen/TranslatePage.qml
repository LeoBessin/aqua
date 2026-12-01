// TranslatePage.qml — the macOS Translate app: languages across the top with a
// swap button, the text on the left, the translation on the right, recent
// translations underneath. Translates as you type (after a short pause), or
// right away with Enter. Uses translate-shell: `trans -b -no-ansi [src]:tgt`.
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

    property var languages: []                 // [{ label, value }] from `trans -list-all`
    property string source: "auto"
    property string target: "en"
    property string result: ""
    property bool busy: false
    property var recent: []                    // [{ src, tgt, input, output }]
    property string _lastInput: ""

    Component.onCompleted: langProc.running = true
    Connections {
        target: ShellState
        function onLumenInputSerialChanged() {
            if (ShellState.lumenPage !== "translate") return
            input.text = ShellState.lumenInput
            debounce.stop()
            root._lastInput = ""
            root.translate()
        }
    }

    function translate() {
        var t = input.text.trim()
        if (!t) { result = ""; return }
        if (t === _lastInput && result) return
        _lastInput = t
        busy = true
        trans.running = false
        trans.command = ["trans", "-b", "-no-ansi", (source === "auto" ? "" : source) + ":" + target, t]
        trans.running = true
    }
    function remember() {
        if (!_lastInput || !result) return
        var r = recent.filter(x => !(x.input === _lastInput && x.tgt === target))
        recent = [{ src: source, tgt: target, input: _lastInput, output: result }].concat(r).slice(0, 12)
    }
    function swap() {
        if (source === "auto") return
        var s = source
        source = target
        target = s
        var out = result
        input.text = out
    }
    function label(code) {
        if (code === "auto") return "Detect Language"
        var l = languages.find(x => x.value === code)
        return l ? l.label : code
    }

    Process {
        id: langProc
        command: ["trans", "-list-all"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = []
                text.split("\n").forEach(line => {
                    var p = line.trim().split(/\s{2,}/)
                    if (p.length >= 2 && p[0] && p[1]) out.push({ label: p[1].trim(), value: p[0].trim() })
                })
                out.sort((a, b) => a.label.localeCompare(b.label))
                root.languages = out
            }
        }
    }
    Process {
        id: trans
        stdout: StdioCollector {
            onStreamFinished: {
                root.result = text.trim() || "(no translation)"
                root.busy = false
                root.remember()
            }
        }
    }
    Timer { id: debounce; interval: 700; onTriggered: root.translate() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            Label { text: "Translate"; font.pixelSize: Appearance.fsLarge - 4; font.weight: Font.Bold; Layout.fillWidth: true }
        }

        // Languages
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Dropdown {
                Layout.fillWidth: true
                Layout.maximumWidth: 9999
                implicitWidth: 0
                searchable: true
                menuWidth: 280
                model: [{ label: "Detect Language", value: "auto", icon: "auto_awesome" }].concat(root.languages)
                current: root.source
                onSelected: (v) => { root.source = v; root._lastInput = ""; root.translate() }
            }
            IconButton {
                icon: "swap_horiz"
                iconSize: 20
                flat: false
                enabled: root.source !== "auto"
                opacity: enabled ? 1 : 0.35
                onClicked: root.swap()
            }
            Dropdown {
                Layout.fillWidth: true
                implicitWidth: 0
                searchable: true
                menuWidth: 280
                model: root.languages
                current: root.target
                onSelected: (v) => { root.target = v; root._lastInput = ""; root.translate() }
            }
        }

        // Panes
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            spacing: 10

            Card {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6
                    Flickable {
                        id: inFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentHeight: input.implicitHeight
                        QQC.TextArea.flickable: QQC.TextArea {
                            id: input
                            placeholderText: "Enter text"
                            placeholderTextColor: Appearance.fg3
                            wrapMode: TextEdit.Wrap
                            color: Appearance.fg
                            font.family: Appearance.font
                            font.pixelSize: Appearance.fsTitle + 3
                            selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                            background: null
                            padding: 0
                            onTextChanged: { if (text.trim()) debounce.restart(); else { root.result = ""; root._lastInput = "" } }
                            Keys.onReturnPressed: (e) => {
                                if (e.modifiers & Qt.ShiftModifier) e.accepted = false
                                else { debounce.stop(); root._lastInput = ""; root.translate() }
                            }
                        }
                    }
                    RowLayout {
                        Label { text: input.length + " / 5000"; tertiary: true; font.pixelSize: Appearance.fsCaption; Layout.fillWidth: true }
                        IconButton { visible: input.text !== ""; icon: "close"; iconSize: 15; onClicked: input.text = "" }
                    }
                }
            }
            Card {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Appearance.alpha(Appearance.accent, Appearance.dark ? 0.10 : 0.06)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6
                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentHeight: out.implicitHeight
                        TextEdit {
                            id: out
                            width: parent.width
                            text: root.result
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: root.busy ? Appearance.fg3 : Appearance.fg
                            font.family: Appearance.font
                            font.pixelSize: Appearance.fsTitle + 3
                            selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                        }
                        Label {
                            visible: root.result === ""
                            text: root.busy ? "Translating…" : "Translation"
                            tertiary: true
                            font.pixelSize: Appearance.fsTitle + 3
                        }
                    }
                    RowLayout {
                        Label {
                            text: root.label(root.target)
                            tertiary: true
                            font.pixelSize: Appearance.fsCaption
                            Layout.fillWidth: true
                        }
                        Button {
                            id: copyBtn
                            property bool done: false
                            visible: root.result !== "" && !root.busy
                            text: done ? "Copied" : "Copy"
                            icon: done ? "check" : "content_copy"
                            onClicked: { Quickshell.execDetached(["wl-copy", root.result]); done = true; copyReset.restart() }
                            Timer { id: copyReset; interval: 1400; onTriggered: copyBtn.done = false }
                        }
                    }
                }
            }
        }

        // Recent
        RowLayout {
            visible: root.recent.length > 0
            Layout.fillWidth: true
            Label { text: "Recent"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Button { text: "Clear"; onClicked: root.recent = [] }
        }
        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 162)
            visible: root.recent.length > 0
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: root.recent
            QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 48
                radius: Appearance.radiusMd
                color: rma.containsMouse ? Appearance.cardHover : Appearance.card
                border.width: 1
                border.color: Appearance.separator
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12
                    Label { text: modelData.input; Layout.fillWidth: true; Layout.preferredWidth: 1 }
                    Icon { name: "arrow_forward"; size: 15; color: Appearance.fg3 }
                    Label { text: modelData.output; secondary: true; Layout.fillWidth: true; Layout.preferredWidth: 1 }
                    Label { text: modelData.tgt.toUpperCase(); tertiary: true; font.pixelSize: Appearance.fsCaption }
                }
                MouseArea {
                    id: rma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.source = modelData.src
                        root.target = modelData.tgt
                        input.text = modelData.input
                        root.result = modelData.output
                        root._lastInput = modelData.input
                        debounce.stop()
                    }
                }
            }
        }
    }
}
