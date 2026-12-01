#!/bin/sh
# setup-nautilus.sh — Finder-like defaults for Nautilus, the aqua file explorer.
# Safe to re-run. Colours, blur and the translucent sidebar come from the theme
# (matugen/templates/gtk.css + contrib/niri/aqua.kdl), not from here.
#
#   Sidebar  ~/.config/gtk-3.0/bookmarks (shared by Nautilus and every GTK file
#            dialog). An existing file is kept as bookmarks.pre-aqua once.
#   Settings gsettings: Nautilus itself + the GTK 4 file chooser.
set -eu

# ── Sidebar favourites ────────────────────────────────────────────────────
# Finder's Favourites order: user folders first, then work folders. Missing
# folders are skipped so the list never shows a broken entry.
bm="$HOME/.config/gtk-3.0/bookmarks"
mkdir -p "$(dirname "$bm")"
if [ -f "$bm" ] && [ ! -f "$bm.pre-aqua" ]; then cp "$bm" "$bm.pre-aqua"; fi
: > "$bm.tmp"
add() {  # add PATH [LABEL]
    [ -d "$1" ] || return 0
    uri="file://$(printf '%s' "$1" | sed 's/ /%20/g')"
    if [ $# -gt 1 ]; then printf '%s %s\n' "$uri" "$2"; else printf '%s\n' "$uri"; fi >> "$bm.tmp"
}
add "$HOME/Desktop"
add "$HOME/Documents"
add "$HOME/Downloads"
add "$HOME/Pictures"
add "$HOME/Music"
add "$HOME/Videos"
add "$HOME/Code"
add "$HOME/Projects"
add "$HOME/Obsidian" "Obsidian"
add "$HOME/Downloads/Shelf" "Shelf"                    # Dynamic Island shelf downloads
add "$HOME/.local/share/wallpapers" "Wallpapers"
mv "$bm.tmp" "$bm"

# ── Nautilus ──────────────────────────────────────────────────────────────
n=org.gnome.nautilus.preferences
gsettings set $n default-folder-viewer 'icon-view'
gsettings set $n default-sort-order 'name'
gsettings set $n click-policy 'double'
gsettings set $n show-hidden-files false              # Ctrl+H toggles
gsettings set $n show-delete-permanently true         # Shift+Delete in the menu too
gsettings set $n show-create-link true
gsettings set $n date-time-format 'detailed'
gsettings set $n show-directory-item-counts 'local-only'
gsettings set $n show-image-thumbnails 'local-only'
gsettings set $n thumbnail-limit 'uint64 100'          # MB
gsettings set $n recursive-search 'local-only'
gsettings set $n open-folder-on-dnd-hover true
gsettings set org.gnome.nautilus.icon-view default-zoom-level 'medium'
gsettings set org.gnome.nautilus.list-view default-zoom-level 'small'
gsettings set org.gnome.nautilus.list-view default-visible-columns "['name', 'size', 'type', 'date_modified']"
gsettings set org.gnome.nautilus.list-view use-tree-view true    # expand folders in list view, like Finder
gsettings set org.gnome.nautilus.window-state initial-size '(1150, 860)'
gsettings set org.gnome.nautilus.window-state initial-size-file-chooser '(1150, 860)'

# ── GTK 4 file chooser (also read by Nautilus: folders first) ─────────────
f=org.gtk.gtk4.Settings.FileChooser
gsettings set $f sort-directories-first true
gsettings set $f startup-mode 'cwd'
gsettings set $f sidebar-width 180
gsettings set $f show-size-column true
gsettings set $f show-type-column true
gsettings set $f date-format 'regular'
gsettings set $f clock-format '24h'

echo "Nautilus configured. Restart it to pick everything up: nautilus -q"
