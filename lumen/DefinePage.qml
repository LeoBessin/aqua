// DefinePage.qml — the macOS Dictionary app: a search field and language, the
// entry laid out underneath with a large headword, recent lookups as chips.
// Definitions come from Wiktionary's API (plain-text extracts) and are laid
// out by formatDefinition(), carried over from the old panel; its colours now
// come from the theme (`pal`) instead of the old fixed purple palette.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import qs.config
import qs.services
import qs.components

Item {
    id: root

    readonly property var languages: [
        { value: "en", label: "English" }, { value: "fr", label: "French" }, { value: "de", label: "German" },
        { value: "es", label: "Spanish" }, { value: "it", label: "Italian" }, { value: "pt", label: "Portuguese" },
        { value: "ru", label: "Russian" }, { value: "ja", label: "Japanese" }, { value: "zh", label: "Chinese" },
        { value: "ar", label: "Arabic" }, { value: "pl", label: "Polish" }, { value: "nl", label: "Dutch" }
    ]
    property string lang: "en"
    property string word: ""
    property string html: ""
    property bool loading: false
    property string error: ""
    property var recent: []                   // [{ word, lang }]

    // Theme colours for the formatter's HTML (opaque, so rich text renders them).
    readonly property var pal: ({
        fg: Appearance.fg.toString(),
        fg2: Appearance.mix(Appearance.fg, Appearance.window, 0.3).toString(),
        fg3: Appearance.mix(Appearance.fg, Appearance.window, 0.5).toString(),
        accent: Appearance.accent.toString(),
        accentSoft: Appearance.mix(Appearance.accent, Appearance.window, 0.78).toString(),
        sep: Appearance.mix(Appearance.fg, Appearance.window, 0.85).toString()
    })
    property string _raw: ""
    onPalChanged: if (_raw) html = formatDefinition(_raw)

    function formatDefinition(raw) {
        if (!raw || raw === "…") return raw

        // Parts of speech that get the badge treatment
        var posTitles = ["Noun","Verb","Adjective","Adverb","Pronoun","Preposition",
                         "Conjunction","Interjection","Phrase","Suffix","Prefix",
                         "Determiner","Numeral","Particle","Article","Symbol","Letter",
                         "Proper noun","Contraction","Verb form",
                         // French
                         "Verbe","Nom","Adjectif","Adverbe","Pronom","Préposition",
                         "Conjonction","Interjection","Locution",
                         // German/Spanish/Portuguese
                         "Substantiv","Adjektiv","Adverb","Verb","Sustantivo"]

        // Sections to suppress entirely (navigation noise)
        var skipTitles = ["Anagrammes","Anagrams","Translations","Traductions",
                          "Further reading","See also","References","External links",
                          "Collocations","Vocabulary","Conjugation","Conjugaison",
                          "Declension","Inflection","Quotations"]

        function isPOS(t) {
            for (var i = 0; i < posTitles.length; i++)
                if (t.indexOf(posTitles[i]) >= 0) return true
            return false
        }
        function shouldSkip(t) {
            for (var i = 0; i < skipTitles.length; i++)
                if (t.indexOf(skipTitles[i]) >= 0) return true
            return false
        }

        function esc(s) {
            return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;')
        }

        // Dim text in (parentheses) — grammar/register annotations
        function dimParens(s) {
            return esc(s).replace(/(\([^)]+\))/g,
                '<span style="color:' + pal.fg3 + ';">$1</span>')
        }

        // ── Parse into sections ──────────────────────────────────────────
        var lines = raw.split('\n')
        var sections = []
        var cur = null

        for (var li = 0; li < lines.length; li++) {
            var line = lines[li]
            var m4 = /^====\s*(.+?)\s*====\s*$/.exec(line)
            var m3 = !m4 ? /^===\s*(.+?)\s*===\s*$/.exec(line)  : null
            var m2 = !m4 && !m3 ? /^==\s*(.+?)\s*==\s*$/.exec(line) : null

            if (m4)      { cur = { lvl:4, title:m4[1], lines:[] }; sections.push(cur) }
            else if (m3) { cur = { lvl:3, title:m3[1], lines:[] }; sections.push(cur) }
            else if (m2) { cur = { lvl:2, title:m2[1], lines:[] }; sections.push(cur) }
            else if (cur) cur.lines.push(line)
        }

        // Drop empty non-language sections and suppressed titles
        sections = sections.filter(function(s) {
            if (s.lvl === 2) return true
            if (shouldSkip(s.title)) return false
            return s.lines.some(function(l) { return l.trim().length > 0 })
        })

        // ── Render HTML ──────────────────────────────────────────────────
        var html = ''
        var firstLang = true

        for (var si = 0; si < sections.length; si++) {
            var sec = sections[si]
            var nonempty = sec.lines.filter(function(l) { return l.trim().length > 0 })

            // ── Level 2: language header ─────────────────────────────────
            if (sec.lvl === 2) {
                if (!firstLang)
                    html += '<p style="margin:0;"> </p>'
                firstLang = false
                html += '<p style="margin:0 0 1px 0;">'
                html += '<span style="font-size:14px;font-weight:600;color:' + pal.accent + ';">'
                html += esc(sec.title)
                html += '</span></p>'
                html += '<p style="margin:0 0 7px 0;color:' + pal.sep + ';">──────────────────────</p>'

            // ── Level 3: named section ───────────────────────────────────
            } else if (sec.lvl === 3) {

                if (isPOS(sec.title)) {
                    // Part-of-speech badge + definitions
                    html += '<p style="margin:7px 0 3px 0;">'
                    html += '<span style="color:' + pal.accent + ';font-weight:600;background-color:' + pal.accentSoft + ';padding:1px 5px;border-radius:3px;">'
                    html += esc(sec.title)
                    html += '</span></p>'

                    if (nonempty.length > 0) {
                        // First non-empty line: headword (bold) + grammar info (dim)
                        var hw = nonempty[0].trim()
                        // Split at first ( or \  — whichever comes first after the word
                        var splitAt = hw.length
                        var pi = hw.indexOf('('), si2 = hw.indexOf('\\')
                        if (pi > 0 && pi < splitAt) splitAt = pi
                        if (si2 > 0 && si2 < splitAt) splitAt = si2
                        var wordPart = hw.slice(0, splitAt).trim()
                        var infoPart = splitAt < hw.length ? hw.slice(splitAt).trim() : ''

                        html += '<p style="margin:0 0 4px 0;">'
                        html += '<b style="color:' + pal.fg + ';font-size:13px;">' + esc(wordPart) + '</b>'
                        if (infoPart)
                            html += '&nbsp;<span style="color:' + pal.fg3 + ';font-size:11px;">' + esc(infoPart) + '</span>'
                        html += '</p>'

                        // Remaining lines: definitions as bullet points
                        for (var di = 1; di < nonempty.length; di++) {
                            html += '<p style="margin:1px 0 1px 10px;">'
                            html += '<span style="color:' + pal.fg3 + ';">&#x2022;</span>&nbsp;'
                            html += dimParens(nonempty[di].trim())
                            html += '</p>'
                        }
                    }

                } else if (sec.title.indexOf('Pronunciation') >= 0 ||
                           sec.title.indexOf('Prononciation') >= 0 ||
                           sec.title.indexOf('Aussprache') >= 0) {
                    // Pronunciation section
                    html += '<p style="margin:7px 0 2px 0;">'
                    html += '<span style="font-size:10px;font-weight:600;color:' + pal.fg3 + ';letter-spacing:1px;">PRONUNCIATION</span>'
                    html += '</p>'

                    for (var pron_i = 0; pron_i < nonempty.length; pron_i++) {
                        var pl = nonempty[pron_i].trim()
                        if (/^(Rhymes|Hyphen|Audio|Homophones|Homophone)/.test(pl)) continue
                        // French pronunciation lines like "France (Vosges) : écouter…" — skip audio refs
                        if (/écouter|ecouter|listen/.test(pl)) continue

                        var ipaM = pl.match(/IPA(?:\(key\))?:\s*(.+)/)
                        if (ipaM) {
                            var pre = pl.slice(0, pl.indexOf('IPA')).trim().replace(/:$/, '').trim()
                            html += '<p style="margin:1px 0;">'
                            if (pre)
                                html += '<span style="color:' + pal.fg3 + ';font-size:11px;">' + esc(pre) + '&ensp;</span>'
                            html += '<span style="font-family:monospace;color:' + pal.fg + ';">' + esc(ipaM[1]) + '</span>'
                            html += '</p>'
                        } else {
                            html += '<p style="margin:1px 0;color:' + pal.fg2 + ';font-size:11px;">' + esc(pl) + '</p>'
                        }
                    }

                } else {
                    // Generic section (Etymology, Alternative forms, etc.)
                    html += '<p style="margin:7px 0 2px 0;">'
                    html += '<span style="font-size:10px;font-weight:600;color:' + pal.fg3 + ';letter-spacing:1px;">'
                    html += esc(sec.title.toUpperCase())
                    html += '</span></p>'

                    if (sec.title.indexOf('Alternative') >= 0 ||
                        sec.title.indexOf('Formes') >= 0) {
                        // Alternative forms: comma list
                        html += '<p style="margin:0;color:' + pal.fg + ';">'
                        html += nonempty.map(function(l){ return esc(l.trim()) }).join(',&ensp;')
                        html += '</p>'
                    } else {
                        // Etymology, notes, etc.: flowing paragraph
                        html += '<p style="margin:0;color:' + pal.fg + ';line-height:150%;">'
                        html += dimParens(nonempty.map(function(l){ return l.trim() }).join(' '))
                        html += '</p>'
                    }
                }

            // ── Level 4: subsection (Synonyms, Antonyms, etc.) ───────────
            } else if (sec.lvl === 4) {
                html += '<p style="margin:5px 0 1px 6px;">'
                html += '<span style="font-size:10px;color:' + pal.fg3 + ';letter-spacing:1px;">'
                html += esc(sec.title.toUpperCase())
                html += '</span></p>'
                html += '<p style="margin:0 0 0 6px;color:' + pal.fg + ';">'
                html += nonempty.map(function(l){ return esc(l.trim()) }).join(',&ensp;')
                html += '</p>'
            }
        }

        return html || raw
    }

    Connections {
        target: ShellState
        function onLumenInputSerialChanged() {
            if (ShellState.lumenPage !== "define") return
            search.text = ShellState.lumenInput
            root.lookup(ShellState.lumenInput)
        }
    }

    function lookup(w) {
        w = (w || "").trim()
        if (!w || loading) return
        word = w
        error = ""
        html = ""
        _raw = ""
        loading = true
        var langLabel = (languages.find(l => l.value === lang) || { label: lang }).label
        var url = "https://" + lang + ".wiktionary.org/w/api.php?action=query&titles=" + encodeURIComponent(w)
                + "&prop=extracts&explaintext=true&format=json"
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            root.loading = false
            if (xhr.status !== 200) { root.error = "Couldn't reach Wiktionary (" + xhr.status + ")"; return }
            try {
                var pages = JSON.parse(xhr.responseText).query.pages
                var pid = Object.keys(pages)[0]
                var page = pages[pid]
                if (pid === "-1" || page.hasOwnProperty("missing")) { root.error = "No entry for “" + w + "” in " + langLabel + " Wiktionary"; return }
                var raw = (page.extract || "").trim()
                if (!raw) { root.error = "No definition available"; return }
                root._raw = raw
                root.html = root.formatDefinition(raw)
                root.recent = [{ word: w, lang: root.lang }].concat(root.recent.filter(r => !(r.word === w && r.lang === root.lang))).slice(0, 12)
            } catch (e) { root.error = "Couldn't read the response" }
        }
        xhr.open("GET", url)
        xhr.send()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 14

        Label { text: "Define"; font.pixelSize: Appearance.fsLarge - 4; font.weight: Font.Bold }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            TextField {
                id: search
                Layout.fillWidth: true
                large: true
                icon: "search"
                placeholder: "Look up a word"
                onAccepted: root.lookup(text)
            }
            Dropdown {
                implicitHeight: 40
                model: root.languages
                current: root.lang
                onSelected: (v) => { root.lang = v; if (root.word) { var w = root.word; root.word = ""; root.lookup(w) } }
            }
        }

        Flow {
            visible: root.recent.length > 0
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.recent
                Rectangle {
                    required property var modelData
                    width: chipRow.implicitWidth + 20
                    height: 26
                    radius: 13
                    color: chipMa.containsMouse ? Appearance.cardHover : Appearance.card
                    border.width: 1
                    border.color: Appearance.separator
                    RowLayout {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 4
                        Label { text: modelData.word; font.pixelSize: Appearance.fsSmall }
                        Label { text: modelData.lang.toUpperCase(); tertiary: true; font.pixelSize: 9 }
                    }
                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.lang = modelData.lang; search.text = modelData.word; root.lookup(modelData.word) }
                    }
                }
            }
        }

        // Entry
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Flickable {
                id: entry
                anchors.fill: parent
                anchors.margins: 22
                clip: true
                contentHeight: entryCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                ColumnLayout {
                    id: entryCol
                    width: entry.width
                    spacing: 10
                    visible: root.html !== ""
                    Label {
                        text: root.word
                        font.pixelSize: 34
                        font.weight: Font.Bold
                        Layout.fillWidth: true
                    }
                    Label {
                        text: (root.languages.find(l => l.value === root.lang) || { label: "" }).label + " · Wiktionary"
                        secondary: true
                        font.pixelSize: Appearance.fsSmall
                    }
                    Separator { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4 }
                    TextEdit {
                        Layout.fillWidth: true
                        text: root.html
                        textFormat: TextEdit.RichText
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        color: Appearance.fg
                        font.family: Appearance.font
                        font.pixelSize: Appearance.fsBody + 1
                        selectionColor: Appearance.alpha(Appearance.accent, 0.4)
                    }
                }
            }
            // Empty / loading / error
            ColumnLayout {
                anchors.centerIn: parent
                visible: root.html === ""
                spacing: 10
                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    name: root.loading ? "progress_activity" : root.error ? "search_off" : "menu_book"
                    size: 44
                    color: Appearance.fg3
                    RotationAnimator on rotation { running: root.loading; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.loading ? "Looking up “" + root.word + "”…" : root.error || "Look up any word in 12 languages"
                    secondary: true
                }
            }
        }
    }
}
