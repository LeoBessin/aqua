#!/bin/sh
# shelf-fetch.sh DIR URL NAME — download an image dropped from a browser.
#
# URL may be http(s) or a data: URL. The result must really be an image
# (checked with `file`, whatever the URL claims); its extension comes from the
# detected type. The name never overwrites an existing file. Prints the final
# path on success; exit 2 means "not an image".
set -u
d="$1"; u="$2"; n="${3:-image}"
mkdir -p "$d" || exit 1
tmp=$(mktemp -p "$d" .download.XXXXXX) || exit 1
trap 'rm -f "$tmp"' EXIT

case "$u" in
    data:*base64,*) printf '%s' "${u#*,}" | base64 -d > "$tmp" 2>/dev/null || exit 1 ;;
    data:*)         exit 2 ;;
    *)              curl -fsSL --max-time 90 --retry 1 \
                         -A 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130 Safari/537.36' \
                         -o "$tmp" "$u" || exit 1 ;;
esac

mime=$(file -b --mime-type "$tmp")
case "$mime" in image/*) ;; *) exit 2 ;; esac
ext=${mime#image/}
case "$ext" in jpeg) ext=jpg ;; svg+xml) ext=svg ;; x-icon|vnd.microsoft.icon) ext=ico ;; esac

base=${n%.*}
base=$(printf '%s' "$base" | tr -c 'A-Za-z0-9._ -' '_' | cut -c1-80)
[ -n "$base" ] || base=image
f="$d/$base.$ext"; i=1
while [ -e "$f" ]; do f="$d/$base-$i.$ext"; i=$((i + 1)); done
mv "$tmp" "$f" || exit 1
chmod 644 "$f"
trap - EXIT
printf '%s\n' "$f"
