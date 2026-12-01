#!/usr/bin/env bash
# demo-capture.sh: screenshots and the demo video for the README, in demo mode.
#
#   scripts/demo-capture.sh shots     # assets/demo/*.png (full output, one per surface)
#   scripts/demo-capture.sh video     # assets/demo/aqua-demo.mp4 + video-poster.png
#   scripts/demo-capture.sh all       # both
#
# Options (before the command):
#   --select    pick each screenshot's region with slurp instead of the whole output
#   --manual    video: record until Ctrl+C instead of running the scripted tour
#
# It stops the running shell, starts `AQUA_DEMO=1 qs -c aqua` (invented
# notifications, media, Wi-Fi, devices, user name...), captures the focused
# output, and restarts the normal shell on exit, even after Ctrl+C.
#
# Demo mode covers what the shell draws. It cannot cover the apps on screen:
# close windows that show real names or content, or use a clean workspace.
# The wallpaper is captured as it is.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
out="$here/assets/demo"
select=0
manual=0
while [ $# -gt 0 ]; do
    case "$1" in
        --select) select=1; shift ;;
        --manual) manual=1; shift ;;
        -*) echo "unknown option: $1" >&2; exit 2 ;;
        *) break ;;
    esac
done
what="${1:-}"
case "$what" in shots|video|all) ;; *) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing: $1${2:+ ($2)}" >&2; exit 1; }; }
need qs; need niri; need jq; need grim
[ "$select" = 1 ] && need slurp
recorder=""
if [ "$what" != shots ]; then
    for r in wf-recorder wl-screenrec gpu-screen-recorder; do
        if command -v "$r" >/dev/null 2>&1; then recorder=$r; break; fi
    done
    [ -n "$recorder" ] || { echo "no screen recorder found: install wf-recorder (pacman -S wf-recorder)" >&2; exit 1; }
    need ffmpeg
    need magick "imagemagick, for the poster"
fi

output=$(niri msg -j focused-output | jq -r .name)
mkdir -p "$out"

# Capture on an empty workspace, never on the one this script was started from:
# that one holds the terminal running it. niri keeps an empty workspace at the
# end of every output, so take the last one and come back on exit.
origin=$(niri msg -j workspaces | jq -r --arg o "$output" \
    '.[] | select(.output == $o and .is_active) | .idx')
blank=$(niri msg -j workspaces | jq -r --arg o "$output" \
    '[.[] | select(.output == $o and .active_window_id == null)] | max_by(.idx) | .idx // empty')
[ -n "$blank" ] || { echo "no empty workspace on $output" >&2; exit 1; }

ipc() { qs -c aqua ipc call "$@" >/dev/null 2>&1 || true; }
closeall() { ipc shell closeAll; ipc island collapse; sleep 0.6; }

restore() {
    echo "restoring the normal shell"
    qs kill -p "$here/lock-preview.qml" >/dev/null 2>&1 || true
    qs kill -c aqua >/dev/null 2>&1 || true
    qs -c aqua -d >/dev/null 2>&1 || true
    niri msg action focus-workspace "$origin" >/dev/null 2>&1 || true
}
trap restore EXIT

echo "switching $output to empty workspace $blank"
niri msg action focus-workspace "$blank"
sleep 0.5
# A window can be spawned onto it in the meantime; refuse rather than record it.
if [ "$(niri msg -j focused-window)" != "null" ]; then
    echo "workspace $blank is not empty, aborting" >&2; exit 1
fi

echo "starting aqua in demo mode on $output"
qs kill -c aqua >/dev/null 2>&1 || true
AQUA_DEMO=1 qs -c aqua -d >/dev/null 2>&1
sleep 3

shot() {   # name
    local f="$out/$1.png"
    if [ "$select" = 1 ]; then grim -g "$(slurp)" "$f"
    else grim -o "$output" "$f"; fi
    echo "  $f"
}

shots() {
    echo "screenshots -> $out"
    closeall
    ipc island collapse
    shot hero

    ipc control toggle "$output"; sleep 1.2
    shot control-center; closeall

    ipc demo notify; sleep 0.4
    ipc island expand media; sleep 1.2
    shot dynamic-island; closeall

    ipc launcher open app; sleep 1.2
    shot spotlight; closeall

    ipc notifications toggle "$output"; sleep 1.2
    shot notification-center; closeall

    ipc settings open appearance; sleep 1.5
    shot settings
    ipc settings close; sleep 0.6

    # The lock screen's preview window, never a real lock. Stage 0 is the
    # clock page with its widgets.
    AQUA_DEMO=1 QS_PREVIEW_OUTPUT="$output" QS_PREVIEW_STAGE=0 qs -p "$here/lock-preview.qml" -d >/dev/null 2>&1
    sleep 3
    shot lock-screen
    qs kill -p "$here/lock-preview.qml" >/dev/null 2>&1 || true
}

# A fixed walk through the shell, so every take is the same.
tour() {
    closeall; sleep 1.5
    ipc demo notify; sleep 3
    ipc island expand media; sleep 3
    ipc demo next; sleep 2.5
    closeall
    ipc control toggle "$output"; sleep 3.5
    closeall
    ipc launcher open app; sleep 3
    closeall
    ipc notifications toggle "$output"; sleep 3.5
    closeall
    ipc totp toggle "$output"; sleep 3
    closeall
    ipc ai open chat; sleep 3.5
    ipc ai toggle ""; sleep 0.8
    ipc wallpaper picker; sleep 3
    closeall
    ipc settings open appearance; sleep 3.5
    ipc settings close; sleep 1.5
}

video() {
    local raw="$out/aqua-demo.raw.mp4" final="$out/aqua-demo.mp4"
    rm -f "$raw"
    echo "recording $output with $recorder"
    case "$recorder" in
        wf-recorder)         wf-recorder -y -o "$output" -f "$raw" >/dev/null 2>&1 & ;;
        wl-screenrec)        wl-screenrec -o "$output" -f "$raw" >/dev/null 2>&1 & ;;
        gpu-screen-recorder) gpu-screen-recorder -w "$output" -f 60 -o "$raw" >/dev/null 2>&1 & ;;
    esac
    local pid=$!
    sleep 1
    if [ "$manual" = 1 ]; then
        echo "recording: press Ctrl+C to stop"
        trap 'kill -INT $pid 2>/dev/null || true' INT
        wait "$pid" || true
        trap - INT
    else
        tour
        kill -INT "$pid" 2>/dev/null || true
        wait "$pid" || true
    fi

    # GitHub takes attachments up to 10 MB: 1280 px wide, H.264, no audio.
    ffmpeg -y -loglevel error -i "$raw" -vf "scale=1280:-2:flags=lanczos,fps=30" \
        -c:v libx264 -preset slow -crf 28 -pix_fmt yuv420p -an -movflags +faststart "$final"
    rm -f "$raw"
    echo "  $final ($(du -h "$final" | cut -f1))"

    # Poster: a frame from the island part of the tour, with a play button.
    local frame="$out/.poster-frame.png"
    ffmpeg -y -loglevel error -ss 6 -i "$final" -frames:v 1 "$frame"
    magick "$frame" -resize 1920x \
        \( -size 180x180 xc:none -fill '#000000a0' -draw 'circle 90,90 90,0' \
           -fill '#ffffff' -draw 'polygon 65,50 65,130 135,90' \) \
        -gravity center -composite -strip "$out/video-poster.png"
    rm -f "$frame"
    echo "  $out/video-poster.png"
}

case "$what" in
    shots) shots ;;
    video) video ;;
    all)   shots; video ;;
esac

cat <<EOF

Done. Next:
  1. Look at every file in $out before committing: anything real on screen
     (an app window, a file name) is in the picture too.
  2. Drag aqua-demo.mp4 into a GitHub comment or issue box to upload it, copy the
     https://github.com/user-attachments/assets/... link it gives you, and paste it
     where README.md says TODO(video).
  3. aqua-demo.mp4 itself is gitignored: GitHub does not play videos from the repo.
EOF
