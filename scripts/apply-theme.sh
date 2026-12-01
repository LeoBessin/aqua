#!/bin/sh
# apply-theme.sh — generate the colour scheme with matugen and write it out.
#
#   apply-theme.sh (--image PATH | --color HEX) [--mode dark|light] [--type scheme-…]
#                  [--kitty 0|1] [--gtk 0|1] [--qt 0|1] [--niri 0|1]
#                  [--border PX] [--gaps PX] [--edge PX] [--cursor THEME] [--cursor-size PX]
#   apply-theme.sh --layout-only [--border PX] [--gaps PX] [--edge PX] [--cursor THEME] [--cursor-size PX]
#
# Always writes ~/.local/state/aqua/colors.json (both light and dark schemes; the
# shell watches it and recolours live). The other targets are opt-in:
#   kitty → ~/.config/kitty/aqua-colors.conf, then SIGUSR1 to reload kitty
#   gtk   → ~/.config/gtk-{3,4}.0/gtk.css (originals kept as gtk.css.pre-aqua)
#   qt    → Kvantum theme ~/.config/Kvantum/aqua/ and qt6ct palette
#           ~/.config/qt6ct/colors/aqua.conf; both get selected (the previous
#           kvantum.kvconfig / qt6ct.conf are kept once as *.pre-aqua). Qt apps
#           pick it up when restarted.
#   niri  → ~/.config/niri/aqua-colors.kdl, kept only if `niri validate` passes.
#           Also carries the window layout: border width, gap between windows and
#           gap to the screen edge (0 border = off), and the cursor theme/size.
#           The cursor also goes to GTK (gsettings + settings.ini) and to the
#           `default` icon theme that X11/Qt apps fall back on.
# --layout-only skips matugen and refills the last rendered niri colours with new
# layout values — what the Settings sliders use.
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
tpl="$here/matugen/templates"
state="$HOME/.local/state/aqua"
mkdir -p "$state"

src="" ; val="" ; mode="dark" ; type="scheme-tonal-spot"
kitty=0 ; gtk=0 ; qt=0 ; niri=0
border=1 ; gaps=6 ; edge=6 ; layout_only=0
cursor="" ; csize=24
while [ $# -gt 0 ]; do
    case "$1" in
        --image) src=image; val="$2"; shift ;;
        --color) src=color; val="$2"; shift ;;
        --mode)  mode="$2"; shift ;;
        --type)  type="$2"; shift ;;
        --kitty) kitty="$2"; shift ;;
        --gtk)   gtk="$2"; shift ;;
        --qt)    qt="$2"; shift ;;
        --niri)  niri="$2"; shift ;;
        --border) border="$2"; shift ;;
        --gaps)  gaps="$2"; shift ;;
        --edge)  edge="$2"; shift ;;
        --cursor) cursor="$2"; shift ;;
        --cursor-size) csize="$2"; shift ;;
        --layout-only) layout_only=1 ;;
        *) echo "apply-theme: unknown argument $1" >&2; exit 2 ;;
    esac
    shift
done
case "$cursor" in *[!A-Za-z0-9._+-]*) echo "apply-theme: bad cursor theme name" >&2; exit 2 ;; esac
for n in "$border" "$gaps" "$edge" "$csize"; do
    case "$n" in ''|*[!0-9]*) echo "apply-theme: layout values must be whole pixels" >&2; exit 2 ;; esac
done

# niri reloads its config (includes too) as soon as the file changes, so a bad
# file must never land in place: fill in the layout, validate, then move.
write_niri() {
    target="$HOME/.config/niri/aqua-colors.kdl"
    rendered="$state/niri-colors.in.kdl"
    cand="$state/niri-colors.kdl"
    [ -f "$rendered" ] || { echo "apply-theme: no rendered niri colours yet, run a full theme first" >&2; return 1; }
    if [ "$border" -gt 0 ]; then bstate=on; bwidth=$border; else bstate=off; bwidth=1; fi
    sed -e "s/__AQUA_CURSOR_SIZE__/$csize/" -e "s/__AQUA_CURSOR__/${cursor:-default}/" \
        -e "s/__AQUA_GAPS__/$gaps/" -e "s/__AQUA_STRUT__/$((edge - gaps))/" \
        -e "s/__AQUA_BORDER_STATE__/$bstate/" -e "s/__AQUA_BORDER__/$bwidth/" \
        "$rendered" > "$cand"
    tmpcfg="${XDG_RUNTIME_DIR:-/tmp}/aqua-niri-validate.kdl"
    printf 'include "%s"\n' "$cand" > "$tmpcfg"
    if niri validate -c "$tmpcfg" >/dev/null 2>&1; then
        cp "$cand" "$target.tmp" && mv "$target.tmp" "$target"
    else
        echo "apply-theme: generated niri file failed validation, kept the old file" >&2
    fi
    rm -f "$tmpcfg"
}

# Cursor for the apps that draw their own (most use niri's cursor-shape
# protocol and follow niri live). Only writes what actually changed.
write_cursor() {
    [ -n "$cursor" ] || return 0
    if command -v gsettings >/dev/null; then
        [ "$(gsettings get org.gnome.desktop.interface cursor-theme)" = "'$cursor'" ] ||
            gsettings set org.gnome.desktop.interface cursor-theme "$cursor" || true
        [ "$(gsettings get org.gnome.desktop.interface cursor-size)" = "$csize" ] ||
            gsettings set org.gnome.desktop.interface cursor-size "$csize" || true
    fi
    for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
        [ -f "$f" ] || continue
        grep -qx "gtk-cursor-theme-name=$cursor" "$f" && grep -qx "gtk-cursor-theme-size=$csize" "$f" && continue
        sed -i -e "s/^gtk-cursor-theme-name=.*/gtk-cursor-theme-name=$cursor/" \
               -e "s/^gtk-cursor-theme-size=.*/gtk-cursor-theme-size=$csize/" "$f" || true
    done
    # "default" means: whatever the default theme inherits, so leave it alone.
    if [ "$cursor" != default ]; then
        for d in "$HOME/.local/share/icons/default" "$HOME/.icons/default"; do
            [ -d "$d" ] || [ "$d" = "$HOME/.local/share/icons/default" ] || continue
            grep -qx "Inherits=$cursor" "$d/index.theme" 2>/dev/null && continue
            mkdir -p "$d"
            printf '[Icon Theme]\nName=Default\nComment=Default Cursor Theme (set by aqua)\nInherits=%s\n' "$cursor" > "$d/index.theme"
        done
    fi
}

if [ "$layout_only" = 1 ]; then
    write_niri
    write_cursor
    exit
fi
[ -n "$src" ] || { echo "apply-theme: need --image or --color" >&2; exit 2; }

cfg="${XDG_RUNTIME_DIR:-/tmp}/aqua-matugen.toml"
{
    # Terminal ANSI colours, harmonised towards the seed so they sit in the scheme.
    printf '[config.custom_colors]\n'
    printf 'red = "#ff453a"\ngreen = "#30d158"\nyellow = "#ffd60a"\nblue = "#0a84ff"\nmagenta = "#bf5af2"\ncyan = "#64d2ff"\n\n'
    printf '[templates.aqua]\ninput_path = "%s/colors.json"\noutput_path = "%s/colors.json"\n\n' "$tpl" "$state"
    if [ "$kitty" = 1 ]; then
        printf '[templates.kitty]\ninput_path = "%s/kitty.conf"\noutput_path = "%s/.config/kitty/aqua-colors.conf"\n\n' "$tpl" "$HOME"
    fi
    if [ "$gtk" = 1 ]; then
        for v in 3 4; do
            printf '[templates.gtk%s]\ninput_path = "%s/gtk.css"\noutput_path = "%s/.config/gtk-%s.0/gtk.css"\n\n' "$v" "$tpl" "$HOME" "$v"
        done
    fi
    if [ "$qt" = 1 ]; then
        printf '[templates.kvconfig]\ninput_path = "%s/kvantum.kvconfig"\noutput_path = "%s/.config/Kvantum/aqua/aqua.kvconfig"\n\n' "$tpl" "$HOME"
        printf '[templates.kvsvg]\ninput_path = "%s/kvantum.svg"\noutput_path = "%s/.config/Kvantum/aqua/aqua.svg"\n\n' "$tpl" "$HOME"
        printf '[templates.qt6ct]\ninput_path = "%s/qt6ct-colors.conf"\noutput_path = "%s/.config/qt6ct/colors/aqua.conf"\n\n' "$tpl" "$HOME"
    fi
    if [ "$niri" = 1 ]; then
        printf '[templates.niri]\ninput_path = "%s/niri.kdl"\noutput_path = "%s/niri-colors.in.kdl"\n\n' "$tpl" "$state"
    fi
} > "$cfg"

# Keep the user's own GTK css once, before the first overwrite.
if [ "$gtk" = 1 ]; then
    for v in 3 4; do
        f="$HOME/.config/gtk-$v.0/gtk.css"
        mkdir -p "$(dirname "$f")"
        if [ -f "$f" ] && [ ! -f "$f.pre-aqua" ] && ! grep -q 'Generated by aqua' "$f"; then
            cp "$f" "$f.pre-aqua"
        fi
    done
fi

if [ "$src" = image ]; then
    matugen image "$val" -c "$cfg" -m "$mode" -t "$type" --source-color-index 0 -q
else
    matugen color hex "$val" -c "$cfg" -m "$mode" -t "$type" -q
fi

# The SDDM login screen (greeter/sddm) runs as the sddm user and can't read
# $HOME; it reads the scheme from the same shared folder as the wallpaper.
if [ -d /var/lib/sddm-wallpaper ] && [ -w /var/lib/sddm-wallpaper ]; then
    cp "$state/colors.json" /var/lib/sddm-wallpaper/aqua-colors.json && chmod 644 /var/lib/sddm-wallpaper/aqua-colors.json || true
fi

# Select the generated Qt theme (once; later runs find it already selected).
if [ "$qt" = 1 ]; then
    kv="$HOME/.config/Kvantum/kvantum.kvconfig"
    if ! grep -qx 'theme=aqua' "$kv" 2>/dev/null; then
        [ -f "$kv" ] && [ ! -f "$kv.pre-aqua" ] && cp "$kv" "$kv.pre-aqua"
        printf '[General]\ntheme=aqua\n' > "$kv"
    fi
    q="$HOME/.config/qt6ct/qt6ct.conf"
    if [ -f "$q" ] && ! grep -q '^color_scheme_path=.*/aqua.conf$' "$q"; then
        [ ! -f "$q.pre-aqua" ] && cp "$q" "$q.pre-aqua"
        sed -i 's|^color_scheme_path=.*|color_scheme_path=$XDG_CONFIG_HOME/qt6ct/colors/aqua.conf|' "$q"
    fi
fi

if [ "$kitty" = 1 ]; then
    pkill -USR1 -x kitty 2>/dev/null || true
fi

if [ "$gtk" = 1 ] && command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme "prefer-$mode" || true
fi

# WhiteSur icons come in a dark and a light set: follow the mode, but only while
# WhiteSur is the chosen theme (GTK, qt5ct/qt6ct, KDE apps such as Dolphin).
if [ "$gtk" = 1 ] && [ -d "/usr/share/icons/WhiteSur-$mode" ]; then
    icons="WhiteSur-$mode"
    if command -v gsettings >/dev/null; then
        case "$(gsettings get org.gnome.desktop.interface icon-theme)" in
            "'WhiteSur"*) gsettings set org.gnome.desktop.interface icon-theme "$icons" || true ;;
        esac
    fi
    for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/qt6ct/qt6ct.conf" \
             "$HOME/.config/qt5ct/qt5ct.conf" "$HOME/.config/kdeglobals"; do
        [ -f "$f" ] && sed -i -E "s/^(gtk-icon-theme-name|icon_theme|Theme)=WhiteSur(-dark|-light)?\$/\\1=$icons/" "$f" || true
    done
fi

if [ "$niri" = 1 ]; then
    write_niri
    write_cursor
fi
