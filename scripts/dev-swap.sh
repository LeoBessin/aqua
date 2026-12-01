#!/bin/sh
# dev-swap.sh aqua|bar — switch the running shell (development helper).
# Only one shell can own the notification daemon name, so the other is stopped.
case "$1" in
    aqua) qs kill -p "$HOME/.config/quickshell/bar" >/dev/null 2>&1
          qs kill -c aqua >/dev/null 2>&1; sleep 0.4
          qs -c aqua -d ;;
    bar)  qs kill -c aqua >/dev/null 2>&1; sleep 0.4
          qs -p "$HOME/.config/quickshell/bar" -d ;;
    *) echo "usage: dev-swap.sh aqua|bar" >&2; exit 2 ;;
esac
