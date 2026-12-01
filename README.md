# aqua

A macOS-style desktop shell for the [niri](https://github.com/YaLTeR/niri) Wayland compositor,
written in QML on [Quickshell](https://quickshell.org). A menu bar, a Dynamic Island, a Dock,
Spotlight, a Control Center, a Notification Center, a lock screen and a System Settings app,
themed from the wallpaper with [matugen](https://github.com/InioX/matugen). It is the desktop
I work in every day, on Arch Linux.

![aqua in demo mode: menu bar, Dynamic Island and Dock over the wallpaper](assets/demo/hero.png)

## Demo

<!--
  TODO(video): GitHub only plays videos uploaded as attachments, not files in the repo.
  1. Run `scripts/demo-capture.sh video`, which writes assets/demo/aqua-demo.mp4.
  2. Drag that file into any GitHub issue or PR comment box and copy the
     https://github.com/user-attachments/assets/... link it produces.
  3. Replace TODO-VIDEO-URL below with it. (A bare user-attachments link on a line of
     its own also renders as an inline player, if you prefer that to the poster.)
-->
[![Demo video: a walk through aqua in demo mode](assets/demo/video-poster.png)](TODO-VIDEO-URL)

Every capture here runs in [demo mode](#demo-mode): the notifications, songs, networks,
devices and accounts on screen are invented.

| | |
|---|---|
| ![Control Center](assets/demo/control-center.png) | ![Dynamic Island, now playing](assets/demo/dynamic-island.png) |
| **Control Center.** Wi-Fi and Bluetooth lists, toggles, display and sound sliders, now playing. | **Dynamic Island.** Media, volume and brightness, charging, connections, notifications, the Shelf. |
| ![Spotlight](assets/demo/spotlight.png) | ![Notification Center](assets/demo/notification-center.png) |
| **Spotlight.** Apps, open windows, a calculator, files, clipboard history, emoji and glyphs. | **Notification Center.** Grouped by app, kept across restarts, with the weather card. |
| ![Lock screen](assets/demo/lock-screen.png) | ![System Settings](assets/demo/settings.png) |
| **Lock screen.** A clock with widgets, then password or face. | **System Settings.** Every option in one window, applied live. |

## Features

**Menu bar.** 26 widgets, each placed left, centre or right from Settings: workspaces,
window title, now playing, system stats, network speed, updates, weather, battery, Wi-Fi,
Bluetooth, sound, microphone, keyboard layout, the tray, a clock and more. Most open a popover.

**Dynamic Island.** A pill at the top centre that grows into an activity: the track playing,
a volume or brightness level, charging, a Bluetooth device or network joining, Caps Lock,
an update check, a theme change, a notification. Click it to expand.
The **Shelf** lives in it: drop files, links, text or images from a browser onto the island,
and drag them back out later. The list survives restarts.

**Dock.** Pinned apps and running windows grouped by app, magnification on hover, auto-hide,
and a Launchpad grid of every app.

**Spotlight.** `Mod+Space`. Apps ranked by how often you launch them, open windows, shell
commands and a calculator in one list. Prefixes switch mode: `/` files, `@` windows,
`>` clipboard history, `:` emoji, `;` Nerd Font glyphs.

**Control Center.** Wi-Fi with inline passwords, Bluetooth pairing, Focus (do not disturb),
Caffeine, Night Shift, display and keyboard brightness, output and input devices, media.
Modules are chosen and ordered in Settings.

**Notifications.** A full notification server: actions, images, markup. Banners show in the
island or as cards. History is grouped by app and saved to disk, apps can be muted, and
critical notifications still come through in Focus.

**Lock screen.** A separate Quickshell instance, so a crash in the shell can never drop the
lock. A clock with widgets (weather, calendar, batteries, notifications), then the password
page as soon as you type. Authentication is two-stage: the password through PAM, then face recognition
with [howdy](https://github.com/boltgolt/howdy) only when the password is rejected or empty.

**Authenticator.** TOTP codes under a key icon in the menu bar. The vault is encrypted with
gpg, its key lives in the system keyring, and it locks itself after a few minutes. Copied
codes are wiped from the clipboard. The niri rule in `contrib/` keeps it out of screencasts.

**Lumen.** A chat window for a local model served by
[Lemonade](https://github.com/lemonade-sdk/lemonade), with streamed replies, image input
for vision models, and saved conversations. Two more pages translate (with
[translate-shell](https://github.com/soimort/translate-shell)) and define words (from
Wiktionary).

**Theme.** Pick a wallpaper or a preset and matugen derives the palette. The shell recolours
live, and kitty, GTK 3 and 4, Qt (Kvantum and qt6ct) and niri's borders follow. Light and dark,
transparency, corner radius, window gaps, cursor theme: all in Settings → Appearance.

**Wallpapers.** A full-screen picker with live preview (`Mod+Shift+W`), timed rotation, and
animated transitions through `awww`.

**Login screen.** An optional SDDM theme that matches the lock screen. See below.

## Requirements

Developed on Arch Linux with Quickshell 0.3.2, niri 26.04 and matugen 4.2. Package names
below are Arch's.

| | |
|---|---|
| Required | `quickshell` (0.3.x), `niri` (26.04 or newer), `matugen`, `awww`, `jq`, `curl` |
| Fonts | `ttf-material-symbols-variable-git` (AUR; the shell loads it from `/usr/share/fonts/ttf-material-symbols-variable/`), `ttf-jetbrains-mono`, `ttf-jetbrains-mono-nerd`, `noto-fonts-emoji` |
| UI font | SF Pro Display by default. It is Apple's and not included: install it yourself, or pick another font in Settings → Appearance |
| Icons | Any icon theme. The screenshots use [WhiteSur](https://github.com/vinceliuice/WhiteSur-icon-theme) |
| Clipboard, Spotlight | `wl-clipboard`, `cliphist`, `rofimoji` (its emoji and glyph lists, read from its Python 3.14 install path) |
| Authenticator | `gnupg`, `libsecret` (`secret-tool`), `python` |
| Lock screen | PAM; `howdy` for face recognition (optional) |
| Updates | `pacman-contrib` (`checkupdates`), `yay`, `flatpak` |
| Optional | `brightnessctl`, `gammastep` (Night Shift), `lemonade-server` (Lumen chat), `translate-shell`, `fastfetch` (About page), `kvantum` and `qt6ct` (Qt theming), `kitty`, `nautilus` |

## Install

```sh
git clone https://github.com/LeoBessin/aqua ~/.config/quickshell/aqua
qs -c aqua
```

Then include the niri companion config from `~/.config/niri/config.kdl`. It starts the shell,
binds Spotlight, the Notification Center, the Control Center and the rest, and sets the layer
rules for blur. Put it first, so your own binds win, and the generated colours after your
layout:

```kdl
include "~/.config/quickshell/aqua/contrib/niri/aqua.kdl"
// ...your own config...
include "./aqua-colors.kdl"
```

Options live in `settings.json`, created on the first run. The Settings app (`Mod+I`) writes
it, and hand edits apply live.

The lock screen runs as its own instance. Point your idle daemon's lock command at it:

```sh
qs -p ~/.config/quickshell/aqua/lock.qml -n
```

Stage one authenticates with `/etc/pam.d/login`, stage two (face) with `/etc/pam.d/hyprlock`.
To release the lock from a TTY if something goes wrong:
`qs -p ~/.config/quickshell/aqua/lock.qml ipc call lock unlock` with `XDG_RUNTIME_DIR` set
to your session's.

### Login screen

Optional. The SDDM user cannot read your home directory, so the theme is copied to
`/usr/share/sddm/themes/aqua`, and the shell copies the current wallpaper and colours to
a shared directory:

```sh
sudo install -d -o "$USER" -g sddm -m 750 /var/lib/sddm-wallpaper
cp /path/to/SF-Pro-Display/SFPRODISPLAY{REGULAR,MEDIUM,BOLD}.OTF ~/.config/quickshell/aqua/greeter/sddm/fonts/
sudo ~/.config/quickshell/aqua/greeter/install.sh
```

The fonts are optional: without them the greeter falls back to the system font. To preview
the theme: `QML_XHR_ALLOW_FILE_READ=1 sddm-greeter-qt6 --test-mode --theme greeter/sddm`.

## Demo mode

```sh
qs kill -c aqua
AQUA_DEMO=1 qs -c aqua
```

With `AQUA_DEMO=1`, the parts of the shell that show personal data read invented data
instead: notifications, the song playing, weather and its town, Wi-Fi networks, Bluetooth
devices and their batteries, the update count, Authenticator accounts, Lumen chats and
replies, the Shelf, Spotlight's clipboard and file list, window titles, wallpaper names, the
About page and the user name. Real notifications are dropped, the tray is hidden, and nothing
is written to disk: the notification history, chats, Shelf and vault stay as they were.

The data is in [`demo/data.js`](demo/data.js). Two IPC calls help when recording:

```sh
qs -c aqua ipc call demo notify   # deliver the next demo notification
qs -c aqua ipc call demo next     # skip to the next demo track
```

`scripts/demo-capture.sh` produces every image in this README. It swaps the running shell
for a demo one, captures each surface with `grim`, records a scripted tour with `wf-recorder`
(or `wl-screenrec`, or `gpu-screen-recorder`), and restores the normal shell when it exits.

Demo mode covers what the shell draws, not the apps on screen or the wallpaper.

## Privacy

Weather needs a location. Unless you set latitude and longitude in Settings → Weather,
`scripts/locate.sh` sends the addresses of nearby Wi-Fi access points to
[BeaconDB](https://beacondb.net), looks the town up on OpenStreetMap's Nominatim, and falls
back to an IP lookup on ip-api.com (plain HTTP). The forecast comes from
[Open-Meteo](https://open-meteo.com), which needs no account. Other network use is what you
ask for: update checks, Lumen's Translate and Define pages, and images dropped from a browser
onto the Shelf.

## Notes

`CLAUDE.md` is the working guide to the code: layout, the theme pipeline, and the rules that
came out of bugs. A few of them:

- Chromium-based browsers drop data that reads back empty in `onDropped` on Wayland, though
  the formats are listed. The island copies the data when the drag enters instead.
- Animating a font glyph's size leaks memory: each size is a new glyph cache that Qt never
  frees. Hovering the Dock's Launchpad icon leaked about 3 GB in 5 seconds. Glyphs and SVG
  icons are drawn at full size and scaled instead.
- With niri's `xray` on, layer blur shows the wallpaper rather than the windows behind the
  glass, so every aqua surface sets `xray false` and blurs only its own card.

## Credits

Built on [Quickshell](https://quickshell.org) and [niri](https://github.com/YaLTeR/niri),
themed by [matugen](https://github.com/InioX/matugen). The Kvantum templates in
`matugen/templates/` are adapted from the [Rosé Pine Kvantum theme](https://github.com/rose-pine/kvantum),
itself based on [Catppuccin's](https://github.com/catppuccin/Kvantum), with the colours replaced
by matugen roles. Both are MIT; their notices are in [THIRD-PARTY-LICENSES](THIRD-PARTY-LICENSES).

macOS-style in look only. Not affiliated with or endorsed by Apple.

## Licence

[MIT](LICENSE), © Léo Bessin.
