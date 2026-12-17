# aqua — macOS-style Quickshell environment (niri)

Run: `qs -c aqua` (shell) · `qs -p ~/.config/quickshell/aqua/lock.qml -n` (lock, separate instance).
The previous shell lives untouched in `../bar` and `../lock` as a fallback.

## Layout

```
shell.qml            entry: per-screen Variants + IpcHandlers
lock.qml             lock screen entry (WlSessionLock + two-stage PAM); lock-preview.qml = safe preview
settings.json        all user options (written by the Settings app; hand edits apply live)
config/              Settings (FileView+JsonAdapter), Appearance (every visual token), Colors (matugen output)
services/            singletons: CompositorService (niri event-stream), Notif, Volume (+mic), Brightness,
                     KeyboardBrightness, CapsLock, Network, Bluetooth, Battery, Weather, Updates, Caffeine,
                     Lemonade, TotpVault, Media, SystemStats, Apps, Power, NightShift, Wallpaper, ThemeEngine,
                     LauncherState, ShellState (which popover/panel is open), AiPanelState
components/          design system: Icon, Label, GlassRect, Card, Button, IconButton, Toggle, Slider,
                     SegmentedControl, TextField, Section, SettingRow, Tile, MenuList, ScrollArea, Ring,
                     BatteryGlyph, WeatherCard, CalendarGrid, BatteryRings, NowPlaying,
                     LiquidGlass + WallpaperBackdrop (see "Liquid glass" below)
shaders/             liquidglass.frag + committed .qsb (rebuild: scripts/build-shaders.sh)
bar/                 MenuBar, BarItem (base), WidgetRegistry (all widgets + their options), widgets/
island/              DynamicIsland (per screen), IslandState (activities, event queue, Shelf), ShelfTile, Ear, Equalizer
popovers/            PopoverHost (per screen; renders ShellState.popover) + every bar popover
controlcenter/       ControlCenter, WifiList, BluetoothList, DeviceList
notifications/       NotificationCenter, NotifGroup, NotifCard, NotifIcon, Banners
dock/  launcher/     Dock; Spotlight (+ Launchpad)
wallpaper/           WallpaperPicker: quick picker with live full-screen preview (Mod+Shift+W)
lumen/               Lumen window (LumenWindow + Chat/Translate/Define pages); chats live in
                     services/LumenService (~/.local/state/aqua/lumen-chats.json)
panels/totp/         VaultPopover: the Authenticator popup under the bar's key icon. Its own window
                     (namespace aqua-totp) so niri can block it from screencasts; vault in TotpVaultState
settings/            SettingsWindow + pages/
matugen/templates/   colors.json (both schemes), kitty.conf, gtk.css, niri.kdl
scripts/             apply-theme.sh, apply-wallpaper.sh, shelf-fetch.sh (browser image drops), dev-swap.sh,
                     setup-nautilus.sh (Finder-like sidebar favourites + gsettings, re-runnable),
                     locate.sh, totp_*, open_portainer.sh
contrib/niri/aqua.kdl  autostart, IPC binds, layer rules, Settings float rule — include from niri config
greeter/sddm/        SDDM login theme (plain Qt Quick, self-contained: the sddm user can't read $HOME,
                     so fonts are bundled and wallpaper/colours come from /var/lib/sddm-wallpaper).
                     Test: `QML_XHR_ALLOW_FILE_READ=1 sddm-greeter-qt6 --test-mode --theme greeter/sddm`
                     Install/update: `sudo greeter/install.sh`
```

## Rules

1. **Imports**: `import qs.config`, `qs.services`, `qs.components` (module paths from the config root,
   no qmldir needed; singletons need `pragma Singleton`). Sibling dirs: `import ".."`.
2. **Never import `QtQuick.Controls` unqualified** next to `qs.components` — `Label`, `Button`,
   `Slider`, `TextField` clash. Use `import QtQuick.Controls as QQC`. (Ported `panels/` files import
   Controls and therefore do not import `qs.components`.)
3. **No magic values**: colours, sizes, fonts, durations come from `Appearance`. Colours are derived
   from `Colors` (matugen) + `Settings.appearance` — never stored.
4. **8-digit hex is `#AARRGGBB`** in QML. `#ffffff1f` is opaque yellow, not 12% white. Prefer
   `Appearance.alpha(c, a)`.
5. **`var` settings don't notify on mutation**: assign a fresh copy
   (`Settings.dock.pinned = list.concat([id])`). Per-widget options: `Settings.option/setOption`.
6. **Overlay windows compare `modelData.name`, not `screen.name`**, and don't name a property
   `active` — both caused binding loops when the window maps.
7. **`transient` is a reserved QML word**, and never use an Item property name as an `id`
   (`top`, `bottom`, `left`, `width`…): inside child items the property wins, silently.
8. **Do not set `FloatingWindow.minimumSize`**: with quickshell 0.3.2 built against Qt 6.11 and the
   system on 6.12 it hits a missing private symbol and kills the process. Rebuild quickshell to lift.
9. **Fullscreen overlays blur only their card** (`BackgroundEffect.blurRegion`); the niri layer rules
   in `contrib/niri/aqua.kdl` set `xray false` (otherwise niri blurs the wallpaper, not the windows).
10. Ported workarounds that must stay: BatteryService sysfs mains polling + PendingCharge rule;
    WeatherService `_apiMs`, fixed ListModel roles, `running` guard; tray `opener.menu` re-assign
    (AboutToShow); NotifService full server capabilities, Chromium `/tmp` icon swap, `_liveRefs`.
11. Bar widgets: subclass `BarItem`, hide with `show: false` (not `visible`), register in
    `WidgetRegistry` with options; they then appear in Settings → Menu Bar automatically.
12. **Dragging out to other apps (Wayland)**: detect the drag in the item's own MouseArea, then
    set `Drag.active = true`, call `Drag.startDrag()`, set it back to false (see `island/ShelfTile.qml`).
    Binding `Drag.active` to a DragHandler gets the drag cancelled as soon as the compositor takes the
    pointer, and `startDrag()` refuses to run unless the drag is already active.
13. **Drops from Chromium-based browsers (Wayland)**: the drop's data reads back empty in
    `onDropped` even though the formats are listed. Read it with `getDataAsString/ArrayBuffer`
    in `onEntered` and use that copy when the drop is empty (island DropArea). Brave also offers
    the file itself as `application/octet-stream;name="…"`, which is preferred over re-downloading.
14. Popovers: add the file to `PopoverHost.registry`, open with
    `ShellState.togglePopover(name, screen, anchorX, data)`. Content may set `placement`
    ("anchor" | "right" | "bottom"), `radius`, `glass`, or `bare: true` (no panel at all —
    the content floats its own glass cards and lists their blur `Region`s in `blurRegions`; see the
    Notification Center, the Control Center's main page (`Card { glass: true }` + its `region`),
    and Banners for the same per-card blur).
15. **Never animate an `IconImage`'s size**: every resize re-rasterizes the SVG (WhiteSur icons are
    heavy). Render at the largest size and animate `scale` (see the Dock). Repeaters over lists that
    change often use `ScriptModel` with stable keys, or every change rebuilds all delegates.
    The same goes for `Icon` (a font glyph): never animate its `size`/`fill` or a Text's
    `font.pixelSize` — each distinct value is a new glyph cache Qt never frees (the dock's Launchpad
    glyph leaked ~3 GB per 5 s of hover). Draw at full size and animate `scale`.
16. **App icons may be live**: `AppsService.icon/iconFor` ask `liveIcon()` first, so the Dock,
    Spotlight and Launchpad all follow it. Orca swaps its own icon from inside the app, and on
    Wayland that only reaches its own windows — the desktop entry keeps naming the packaged logo —
    so the file it writes (`~/.config/orca/app-icon/custom.png`) is watched and drawn instead.
    The url carries a revision because Qt caches pixmaps by url and would keep the replaced image.

## Liquid glass

Settings → Appearance → Glass: Liquid | Frosted (`appearance.glassStyle`). Liquid swaps GlassRect's
fill and rims for `LiquidGlass` (shaders/liquidglass.frag: domed bevel, IOR-1.52 refraction with
R/G/B dispersion, key + back highlights, Fresnel rim, shaded edge; the look of lerp's glass, written
from scratch since lerp is GPL). Without a backdrop it is an overlay on niri's blur (lighting only:
niri doesn't hand a client its backdrop). With `backdrop: WallpaperBackdrop` + `screenPos` it refracts
the wallpaper (cover-cropped like awww); only correct where nothing but the wallpaper is behind:
the bar, and the Dock when it doesn't auto-hide. Tokens: `Appearance.glass*`.
Edit the .frag → run `scripts/build-shaders.sh` (QML loads the .qsb).
**Legibility floor**: the shell can't see what is behind overlay glass, so `Appearance.glass`/`glassStrong`
(`_legibleGlass`) are made just dense enough for `fg` to keep `glassContrast` (4.5:1) over the worst case
(white page behind dark glass, black behind light glass). It keeps the tint the glass adds the same, so over the
friendly backdrop it looks unchanged. Glass with no text on it uses `glassClear` (the slider's opacity as set).
Corners follow macOS 26: radius tokens are rounder and **concentric** — a shape inset by `p` inside
a rounded parent gets `Appearance.concentric(outer, p)` (CC: Xl − 10 = Md; menus: radiusMenuItem +
menuInset = radiusMenu). Buttons and segmented controls are capsules (`height / 2`).

## Theme pipeline

Wallpaper / preset / mode change → `ThemeEngine.regenerate()` → `scripts/apply-theme.sh` → matugen:
`~/.local/state/aqua/colors.json` (shell recolours live), and if enabled
`~/.config/kitty/aqua-colors.conf` (SIGUSR1), `~/.config/gtk-{3,4}.0/gtk.css` (original kept as
`gtk.css.pre-aqua`), Qt: Kvantum theme `~/.config/Kvantum/aqua/` (templates kvantum.kvconfig/.svg are
the old wallbash theme with its Rosé Pine colours swapped for matugen roles) + qt6ct palette
`~/.config/qt6ct/colors/aqua.conf`, both selected on first run (Qt apps need a restart; D-Bus-started ones such as KDE Wallet's prompt
get `QT_QPA_PLATFORMTHEME=qt6ct` from `~/.config/environment.d/aqua-qt.conf`, not niri's environment), `~/.config/niri/aqua-colors.kdl` (only replaced if `niri validate` passes). That niri file also carries
the window layout (Settings → Appearance → Windows: border width, gaps, edge gap as struts = edge − gaps);
sliders call `ThemeEngine.applyLayout()` → `apply-theme.sh --layout-only`, which refills the last matugen
render (`~/.local/state/aqua/niri-colors.in.kdl`) without re-running matugen. `layout.kdl`'s `gaps 6` is
the fallback when Niri borders are off.
The cursor (Settings → Appearance → Cursor) rides the same `--layout-only` path: `cursor {}` in that
niri file (overrides `input.kdl`; niri exports XCURSOR_*), plus gsettings, gtk settings.ini and
`~/.local/share/icons/default` (and `~/.icons/default` if present). Theme list = icon dirs with `cursors/`.
Nautilus is the file explorer: gtk.css ends with `.nautilus-window` rules (translucent sidebar, solid
view) and contrib/niri/aqua.kdl blurs behind it.

## Develop

```fish
scripts/dev-swap.sh aqua      # stop the old bar, start aqua (one notification daemon at a time)
scripts/dev-swap.sh bar       # back to the old bar
qs -c aqua ipc call <target> <fn> …   # targets: notifications control launcher totp ai workspaces shelf osd
                                       # (ai: toggle, open <page>, ask|translate|define <text>)
                                       # caffeine updates island
                                       # settings wallpaper theme shell
qs -p ~/.config/quickshell/aqua/lock-preview.qml        # lock UI without locking
qs -c aqua ipc call shell reload       # hot reload can miss edits (e.g. sed -i swaps the inode)
cat (ls -td /run/user/1000/quickshell/by-id/*/ | head -1)/log.log
```
Lock recovery from a TTY: `XDG_RUNTIME_DIR=/run/user/1000 qs -p ~/.config/quickshell/aqua/lock.qml ipc call lock unlock`.
