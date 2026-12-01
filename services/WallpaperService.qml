pragma Singleton
// WallpaperService.qml — browse, set and rotate wallpapers (awww).
//
// The current wallpaper is the path in ~/.local/share/wallpapers/.current — the
// same marker restore-wallpaper reads at login and the old shell used, so both
// stay in sync. The file is watched, so a wallpaper set from anywhere is seen.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string root_: Settings.wallpaper.directory || (home + "/.local/share/wallpapers")
    readonly property string markerPath: home + "/.local/share/wallpapers/.current"
    property string current: ""

    // Browser state: entries of `browseDir`, folders first.
    property string browseDir: ""
    property var entries: []          // [{ path, name, isDir }]
    property bool loading: lister.running
    property var all: []              // every image under root_, for next/shuffle

    signal wallpaperSet(string path)

    function browse(dir) {
        browseDir = dir || root_
        lister.running = false
        lister.running = true
    }
    function up() {
        if (browseDir === root_) return
        browse(browseDir.substring(0, browseDir.lastIndexOf("/")) || root_)
    }

    // pos: "x,y" in screen pixels for the grow transition, or "center".
    function set(path, pos) {
        if (!path) return
        root.current = path
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/apply-wallpaper.sh", path,
                                 Settings.wallpaper.transition, String(Settings.wallpaper.transitionDuration),
                                 pos || "center"])
        root.wallpaperSet(path)
    }
    function next(shuffle) {
        if (all.length === 0) { scanAll(); return }
        var i = all.indexOf(current)
        var n = shuffle ? Math.floor(Math.random() * all.length) : (i + 1) % all.length
        if (shuffle && all.length > 1 && all[n] === current) n = (n + 1) % all.length
        set(all[n])
    }
    function scanAll() { scanner.running = false; scanner.running = true }

    FileView {
        path: root.markerPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var p = text().trim()
            if (p && p !== root.current) root.current = p
        }
    }

    Process {
        id: lister
        command: ["find", root.browseDir || root.root_, "-mindepth", "1", "-maxdepth", "1", "-not", "-name", ".*",
                  "(", "-type", "d", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg",
                  "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")", "-printf", "%y\t%p\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = []
                text.split("\n").forEach(l => {
                    if (!l) return
                    var t = l.split("\t")
                    out.push({ path: t[1], name: t[1].substring(t[1].lastIndexOf("/") + 1), isDir: t[0] === "d" })
                })
                out.sort((a, b) => (b.isDir - a.isDir) || a.name.localeCompare(b.name, undefined, { numeric: true }))
                // Demo mode: real file and folder names are replaced with numbered ones.
                root.entries = Demo.enabled ? out.map((e, i) => Object.assign({}, e, { name: Demo.wallpaperName(e, i) })) : out
            }
        }
    }
    Process {
        id: scanner
        command: ["find", root.root_, "-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg",
                  "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector {
            onStreamFinished: root.all = text.split("\n").filter(p => p).sort()
        }
    }
    Component.onCompleted: scanAll()

    Timer {
        interval: Math.max(1, Settings.wallpaper.rotateMinutes) * 60000
        running: Settings.wallpaper.rotateMinutes > 0
        repeat: true
        onTriggered: root.next(Settings.wallpaper.rotateShuffle)
    }
}
