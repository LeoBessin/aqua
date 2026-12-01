#!/bin/sh
# Open Portainer and focus the browser window showing it.
#
# `xdg-open` alone hands the URL to the already-running browser, which then
# asks to be raised — but a process spawned from the bar carries no
# XDG_ACTIVATION_TOKEN, so niri correctly refuses the focus-steal and the tab
# opens behind whatever you were doing. Focus it explicitly instead.
set -e

URL="${1:-http://localhost:9001}"

# Fall back to "some browser window" only after this many polls, so the title
# match gets the first ~1s to itself. Without the delay the fallback wins on
# poll 0 — before the browser has even been handed the URL.
GRACE_POLLS=6

xdg-open "$URL" >/dev/null 2>&1 &

i=0
while [ "$i" -lt 20 ]; do
    id=$(niri msg -j windows 2>/dev/null | python3 -c '
import json, sys

try:
    ws = json.load(sys.stdin)
except Exception:
    sys.exit(0)

def pick(pred):
    m = [w["id"] for w in ws if pred(w)]
    return m[0] if m else None

# The window actually showing Portainer is the only unambiguous answer.
hit = pick(lambda w: "portainer" in (w.get("title") or "").lower())

# Past the grace period, settle for a plain browser window (exact app_id, so
# PWA/app-mode windows stay out) — iterating the *preference* list outermost.
# `app_id in (...)` would instead return whichever browser niri lists first,
# which is how this used to focus Chromium while Brave opened the tab.
if hit is None and int(sys.argv[1]) >= int(sys.argv[2]):
    for aid in ("brave-browser", "chromium", "firefox"):
        hit = pick(lambda w, a=aid: (w.get("app_id") or "") == a)
        if hit is not None:
            break

if hit is not None:
    print(hit)
' "$i" "$GRACE_POLLS")
    if [ -n "$id" ]; then
        niri msg action focus-window --id "$id" >/dev/null 2>&1 || true
        exit 0
    fi
    i=$((i + 1))
    sleep 0.15
done
