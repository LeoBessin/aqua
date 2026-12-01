.pragma library
// data.js: everything demo mode shows instead of the machine's own data.
//
// Read by services/Demo.qml only when the shell runs with AQUA_DEMO=1. Every
// name, title and message here is invented: no real people, accounts,
// networks, devices or places. Times are relative ("minutes ago"), so a
// capture made on any day reads the same.

var user = {
    name:     "demo",
    realName: "Demo User",
    host:     "aqua",
    home:     "/home/demo"
}

// The About page, in place of fastfetch.
var about = {
    host:   "Demo Laptop 14",
    os:     "Arch Linux",
    cpu:    "8-core processor @ 4.8 GHz",
    gpu:    "Integrated graphics",
    memory: "16.0 GB",
    kernel: "6.12.0-arch1-1",
    wm:     "niri"
}

// Notifications. `ago` is in minutes; `unread` ones count on the bell.
// `push` is the queue `qs -c aqua ipc call demo notify` sends live, one per call.
var notifications = [
    { app: "Calendar", icon: "x-office-calendar",       ago: 4,   unread: true,
      summary: "Design review in 15 minutes", body: "Studio 2 · with Ines and Tom" },
    { app: "Messages", icon: "internet-chat",           ago: 9,   unread: true,
      summary: "Ines Laurent", body: "Pushed the new icons, can you take a look before lunch?" },
    { app: "Mail",     icon: "mail-unread",             ago: 26,  unread: true,
      summary: "Invoice 0142 from Paper Lantern Studio", body: "Your November invoice is attached." },
    { app: "Messages", icon: "internet-chat",           ago: 41,  unread: false,
      summary: "Tom Okafor", body: "Train is late, starting at 10:20 instead." },
    { app: "Files",    icon: "system-file-manager",     ago: 75,  unread: false,
      summary: "Copy finished", body: "photos-2026.zip copied to Downloads" },
    { app: "Updates",  icon: "system-software-update",  ago: 130, unread: false,
      summary: "17 updates available", body: "12 packages, 3 from the AUR, 2 Flatpaks" }
]
var push = [
    { app: "Messages", icon: "internet-chat",      summary: "Ines Laurent", body: "Lunch at the usual place?" },
    { app: "Calendar", icon: "x-office-calendar",  summary: "Standup now", body: "Room 3 · 15 minutes" },
    { app: "Mail",     icon: "mail-unread",        summary: "Your order has shipped", body: "Desk lamp, arriving Thursday" }
]

// Now playing. Covers are generated files in demo/art (see the README there).
var tracks = [
    { title: "Low Tide",    artist: "Harbour Lights",  album: "Paper Boats",     length: 214, art: "cover-1.png" },
    { title: "Northbound",  artist: "The Quiet Hours", album: "Long Way Round",  length: 187, art: "cover-2.png" },
    { title: "Glasshouse",  artist: "Mira Sol",        album: "Indoor Weather",  length: 242, art: "cover-3.png" }
]
var player = { identity: "Music", startAt: 63 }

// Weather: an invented town, fixed readings. WMO weather codes.
var weather = {
    city: "Port Avel", lat: 0, lon: 0,
    temp: 17, feels: 16, code: 2, humidity: 64, wind: 11,
    hourly: [ { t: 17, c: 2 }, { t: 18, c: 2 }, { t: 18, c: 1 }, { t: 17, c: 1 }, { t: 15, c: 0 }, { t: 14, c: 0 },
              { t: 13, c: 0 }, { t: 12, c: 3 }, { t: 12, c: 3 }, { t: 11, c: 61 }, { t: 11, c: 61 }, { t: 10, c: 3 } ],
    daily: [ { lo: 10, hi: 19, c: 2 }, { lo: 11, hi: 21, c: 1 }, { lo: 12, hi: 20, c: 3 },
             { lo: 9,  hi: 16, c: 63 }, { lo: 8, hi: 15, c: 80 }, { lo: 9, hi: 18, c: 2 } ],
    sunrise: "07:48", sunset: "17:36"
}

// Wi-Fi. `secure` false is an open network.
var wifi = [
    { name: "Lighthouse",        signal: 0.86, connected: true,  known: true,  secure: true },
    { name: "Lighthouse-Guest",  signal: 0.71, connected: false, known: false, secure: true },
    { name: "Cafe Corner",       signal: 0.52, connected: false, known: true,  secure: false },
    { name: "Studio 2",          signal: 0.44, connected: false, known: false, secure: true },
    { name: "Printer-Setup",     signal: 0.21, connected: false, known: false, secure: false }
]

// Bluetooth. `icon` is the BlueZ icon name; `battery` 0..1, or -1 for none.
var bluetooth = {
    adapter: "aqua",
    devices: [
        { name: "Studio Buds",   icon: "audio-headphones", address: "02:00:00:00:00:01", connected: true,  paired: true,  battery: 0.76 },
        { name: "Wave Keyboard", icon: "input-keyboard",   address: "02:00:00:00:00:02", connected: true,  paired: true,  battery: 0.58 },
        { name: "Desk Speaker",  icon: "audio-card",       address: "02:00:00:00:00:03", connected: false, paired: true,  battery: -1 },
        { name: "Trackpad Mini", icon: "input-mouse",      address: "02:00:00:00:00:04", connected: false, paired: false, battery: -1 }
    ]
}

// Package updates.
var updates = { pacman: 12, aur: 3, flatpak: 2 }

// Authenticator. The secrets are throwaway keys (the first two are the
// well-known test keys from RFC 6238 and the Google Authenticator docs), so
// the codes are real TOTP codes for accounts that do not exist.
var totp = [
    { id: "demo1", issuer: "Northwind",     label: "demo@example.com", secret: "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", digits: 6, period: 30, algo: "SHA1" },
    { id: "demo2", issuer: "Paper Lantern", label: "demo",             secret: "JBSWY3DPEHPK3PXP",                 digits: 6, period: 30, algo: "SHA1" },
    { id: "demo3", issuer: "Cloudnest",     label: "demo@example.org", secret: "KRSXG5CTMVRXEZLUKN2XAZLSKNSWG4TF", digits: 6, period: 30, algo: "SHA1" },
    { id: "demo4", issuer: "Harbor Mail",   label: "demo@example.net", secret: "MFRGGZDFMZTWQ2LKNNWG23TPOBYXE43U", digits: 6, period: 30, algo: "SHA1" }
]

// Lumen. `ago` is in minutes. The model names are placeholders.
var lumen = {
    model:  "demo-model-4b",
    models: [ "demo-model-4b", "demo-model-8b" ],
    reply:  "This is demo mode, so this answer is canned. In a normal session Lumen streams the reply "
          + "from a local Lemonade server, a few tokens at a time, and the Dynamic Island shows it "
          + "arriving while the window is closed.",
    chats: [
        { id: "demo-c1", title: "Regex for ISO dates", ago: 12, messages: [
            { role: "user", content: "A regex that matches dates like 2026-03-14?" },
            { role: "assistant", content: "```\n^\\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\\d|3[01])$\n```\nIt checks the month and day ranges, not the calendar: 2026-02-31 still matches." }
        ] },
        { id: "demo-c2", title: "Shorter commit message", ago: 190, messages: [
            { role: "user", content: "Make this shorter: \"Changed the way the dock computes the magnification so that it doesn't jump\"" },
            { role: "assistant", content: "Dock: smooth the magnification curve" }
        ] },
        { id: "demo-c3", title: "Sourdough timing", ago: 1600, messages: [
            { role: "user", content: "If I feed the starter at 9pm, when do I mix the dough?" },
            { role: "assistant", content: "Around 7am, once it has doubled and a spoonful floats. In a cold kitchen, give it until 9." }
        ] }
    ]
}

// The island's Shelf. `art` items point at a file in demo/art.
var shelf = [
    { kind: "file", art: "cover-2.png", name: "moodboard.png", size: 482133 },
    { kind: "file", path: "/home/demo/Documents/brief.pdf", name: "brief.pdf", size: 1288490 },
    { kind: "link", text: "https://example.com/specs/island", name: "example.com/specs/island" },
    { kind: "text", text: "Meeting moved to 15:00", name: "Meeting moved to 15:00" }
]

// Spotlight's clipboard history (text only).
var clipboard = [
    "git rebase -i HEAD~3",
    "Meeting moved to 15:00",
    "https://example.com/specs/island",
    "#3b82f6",
    "demo@example.com",
    "qs -c aqua ipc call island expand media"
]

// Spotlight's file browser: the same listing for every folder.
var files = [
    { name: "Desktop",   dir: true }, { name: "Documents", dir: true }, { name: "Downloads", dir: true },
    { name: "Music",     dir: true }, { name: "Pictures",  dir: true }, { name: "Projects",  dir: true },
    { name: "notes.md",  dir: false }, { name: "todo.txt", dir: false }
]

// Window titles shown by the menu bar, Dock menus and Spotlight, by app id.
// Anything not listed shows its app's name.
var windowTitles = {
    "kitty":               "~/Projects",
    "org.gnome.Nautilus":  "Documents",
    "firefox":             "Example Domain",
    "chromium":            "Example Domain",
    "brave-browser":       "Example Domain"
}
