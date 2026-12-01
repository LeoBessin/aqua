pragma Singleton
// LumenService.qml — Lumen's chats: conversations, streaming, persistence.
//
// Chats talk to the local Lemonade server (LemonadeService) through its
// OpenAI-compatible /v1/chat/completions with stream:true, read as SSE from curl
// (logic carried over from the old AI panel). Living in a service, a reply
// keeps streaming — and the Dynamic Island keeps showing it — with the window
// closed.
//
// All conversations are kept in ~/.local/state/aqua/lumen-chats.json:
//   [{ id, title, model, updated, messages: [{ role, content, raw }] }]
// `raw` is what is sent back to the model (a JSON string of content parts when
// an image was attached); `content` is what is shown. The old panel's single
// session (~/.local/share/quickshell/ai_session.json) is imported once as the
// first chat.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property var chats: []                 // newest first
    property string currentId: ""
    readonly property var current: chats.find(c => c.id === currentId) || null
    readonly property var messages: current ? current.messages : []
    property bool streaming: false
    property string model: ""              // model for new messages
    property bool loaded: false

    Binding { target: LemonadeService; property: "streaming"; value: root.streaming }

    // ── Chats ─────────────────────────────────────────────────────────────
    function newChat() {
        if (current && current.messages.length === 0) return      // reuse an empty one
        var c = { id: "c" + Date.now(), title: "New Chat", model: model, updated: Date.now(), messages: [] }
        chats = [c].concat(chats)
        currentId = c.id
        save()
    }
    function select(id) { if (!streaming) currentId = id }
    function deleteChat(id) {
        if (streaming && id === currentId) stop()
        chats = chats.filter(c => c.id !== id)
        if (currentId === id) currentId = chats.length ? chats[0].id : ""
        save()
    }
    function clearAll() { if (streaming) stop(); chats = []; currentId = ""; save() }

    function _update(id, fn) {
        chats = chats.map(c => {
            if (c.id !== id) return c
            var n = Object.assign({}, c, { messages: c.messages.slice() })
            fn(n)
            return n
        })
    }
    function relativeDay(ms) {
        var d = new Date(ms), now = new Date()
        var days = Math.floor((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000)
        if (days === 0) return Qt.formatTime(d, "HH:mm")
        if (days === 1) return "Yesterday"
        if (days < 7) return Qt.formatDate(d, "dddd")
        return Qt.formatDate(d, "d MMM")
    }

    // ── Sending ───────────────────────────────────────────────────────────
    // imageB64: base64 of an attached image (vision models only), or "".
    function send(text, imageB64) {
        text = (text || "").trim()
        if (!text || streaming || !LemonadeService.serverRunning || !model) return false
        if (!current) newChat()
        var id = currentId
        var withImage = !!imageB64 && LemonadeService.isVisionModel(model)
        var userRaw = withImage
            ? JSON.stringify([{ type: "text", text: text },
                              { type: "image_url", image_url: { url: "data:image/jpeg;base64," + imageB64 } }])
            : text

        var api = [{ role: "system", content: Settings.tools.aiSystemPrompt }]
        current.messages.forEach(m => {
            var c = m.raw || m.content
            try { c = JSON.parse(c) } catch (e) {}
            api.push({ role: m.role, content: c })
        })
        api.push({ role: "user", content: withImage ? JSON.parse(userRaw) : text })

        _update(id, c => {
            c.messages.push({ role: "user", content: text, raw: userRaw, image: withImage })
            c.messages.push({ role: "assistant", content: "", raw: "" })
            if (c.title === "New Chat") c.title = text.split("\n")[0].substring(0, 48)
            c.model = model
            c.updated = Date.now()
        })
        chats = [current].concat(chats.filter(c => c.id !== id))   // bubble to top
        _streamId = id
        _full = ""
        streaming = true

        if (Demo.enabled) { _full = ""; demoStream.start(); return true }

        var body = JSON.stringify({ model: model, messages: api, stream: true })
        // Body on stdin, not argv: images make it large.
        chatProc.command = ["curl", "-s", "-N", "-X", "POST", LemonadeService.baseUrl + "/v1/chat/completions",
                            "-H", "Content-Type: application/json", "--data-binary", "@-"]
        _body = body
        chatProc.running = true
        return true
    }
    function stop() {
        if (demoStream.running) { demoStream.stop(); _demoDone() }
        if (chatProc.running) chatProc.running = false
    }

    // Demo mode: Demo's canned reply, streamed a few characters at a time
    // like a real one. Nothing is saved.
    Timer {
        id: demoStream
        interval: 30
        repeat: true
        onTriggered: {
            var reply = Demo.lumen.reply
            root._full = reply.substring(0, root._full.length + 4)
            var full = root._full
            root._update(root._streamId, c => {
                var last = c.messages[c.messages.length - 1]
                c.messages[c.messages.length - 1] = Object.assign({}, last, { content: full, raw: full })
            })
            root.delta()
            if (full.length >= reply.length) { stop(); root._demoDone() }
        }
    }
    function _demoDone() {
        streaming = false
        _streamId = ""
        delta()
    }

    property string _streamId: ""
    property string _full: ""
    property string _body: ""
    signal delta

    Process {
        id: chatProc
        stdinEnabled: true
        onStarted: { write(root._body); stdinEnabled = false }
        stdout: SplitParser {
            onRead: (line) => {
                var l = line.trim()
                if (!l.startsWith("data: ")) return
                var data = l.substring(6)
                if (data === "[DONE]") return
                try {
                    var d = JSON.parse(data).choices[0].delta.content
                    if (!d) return
                    root._full += d
                    var full = root._full
                    root._update(root._streamId, c => {
                        var last = c.messages[c.messages.length - 1]
                        c.messages[c.messages.length - 1] = Object.assign({}, last, { content: full, raw: full })
                    })
                    root.delta()
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (running) return
            stdinEnabled = true
            var full = root._full
            root._update(root._streamId, c => {
                var last = c.messages[c.messages.length - 1]
                if (last && last.role === "assistant" && !full)
                    c.messages[c.messages.length - 1] = Object.assign({}, last, { content: "(no response)", raw: "(no response)" })
            })
            root.streaming = false
            root._streamId = ""
            root.save()
            root.delta()
        }
    }

    // ── Model ─────────────────────────────────────────────────────────────
    // Follow whatever Lemonade has loaded; load the last-used model once the
    // server is up and nothing is loaded yet (as the old panel did).
    Connections {
        target: LemonadeService
        function onLoadedModelChanged() { if (LemonadeService.loadedModel) root.model = LemonadeService.loadedModel }
        function onServerRunningChanged() { root._autoLoad() }
    }
    function _autoLoad() {
        if (loaded && LemonadeService.serverRunning && !LemonadeService.loadedModel && model)
            LemonadeService.loadModel(model)
    }
    function useModel(name) {
        model = name
        if (LemonadeService.serverRunning && LemonadeService.loadedModel !== name) LemonadeService.loadModel(name)
    }

    // ── Persistence ───────────────────────────────────────────────────────
    readonly property string _path: Quickshell.env("HOME") + "/.local/state/aqua/lumen-chats.json"
    function save() {
        if (!loaded || Demo.enabled) return
        store.setText(JSON.stringify({ model: model, currentId: currentId, chats: chats }))
    }
    FileView {
        id: store
        path: Demo.enabled ? "" : root._path
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                var j = JSON.parse(text())
                root.chats = j.chats || []
                root.currentId = j.currentId || (root.chats.length ? root.chats[0].id : "")
                if (j.model) root.model = j.model
            } catch (e) {}
            root.loaded = true
            root._autoLoad()
        }
        onLoadFailed: if (!Demo.enabled) legacy.path = Quickshell.env("HOME") + "/.local/share/quickshell/ai_session.json"
    }
    // First run: import the old panel's single session as the first chat.
    FileView {
        id: legacy
        path: ""        // only set when there is no chats file yet
        printErrors: false
        onLoaded: {
            try {
                var j = JSON.parse(text())
                var msgs = (j.messages || []).map(m => ({ role: m.role, content: m.content, raw: m.raw || "" }))
                if (msgs.length) {
                    var first = msgs.find(m => m.role === "user")
                    root.chats = [{ id: "c" + Date.now(), title: first ? first.content.split("\n")[0].substring(0, 48) : "Chat",
                                    model: j.model || "", updated: Date.now(), messages: msgs }]
                    root.currentId = root.chats[0].id
                }
                if (j.model) root.model = j.model
            } catch (e) {}
            root.loaded = true
            root.save()
            root._autoLoad()
        }
        onLoadFailed: { root.loaded = true; root._autoLoad() }
    }
    Component.onCompleted: {
        if (Demo.enabled) {
            chats = Demo.lumenChats()
            currentId = chats.length ? chats[0].id : ""
            model = Demo.lumen.model
            loaded = true
            return
        }
        if (LemonadeService.loadedModel) model = LemonadeService.loadedModel; LemonadeService.refreshStatus()
    }
}
