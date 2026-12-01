#!/bin/sh
# apply-wallpaper.sh — set the wallpaper and persist it.
#
#   apply-wallpaper.sh PATH [TRANSITION] [DURATION] [POS]
#
# Same contract as ~/.local/bin/set-wallpaper (the `.current` marker that
# restore-wallpaper reads at login, the SDDM copy), minus the rofi/hyprlock sed
# patches: rofi is gone, and the lock screen reads `.current` itself.
set -eu

p="$1"
trans="${2:-grow}"
dur="${3:-1.2}"
pos="${4:-center}"
[ -f "$p" ] || { echo "apply-wallpaper: no such file $p" >&2; exit 1; }

awww img --transition-type "$trans" --transition-duration "$dur" \
         --transition-pos "$pos" --transition-fps 120 "$p"

dir="$HOME/.local/share/wallpapers"
mkdir -p "$dir"
printf '%s' "$p" > "$dir/.current"

# A <you>:sddm 750 directory: the sddm group can read it, no sudo needed.
# Create it once with: sudo install -d -o "$USER" -g sddm -m 750 /var/lib/sddm-wallpaper
if [ -d /var/lib/sddm-wallpaper ] && [ -w /var/lib/sddm-wallpaper ]; then
    cp "$p" /var/lib/sddm-wallpaper/current.jpg || true
fi
