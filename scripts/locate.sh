#!/bin/sh
# Resolve this machine's location for WeatherService.
# Prints one JSON object: {"status":"success","lat":…,"lon":…,"city":"…","source":"…"}
# or {"status":"fail"}.
#
# Tried in order, most precise first:
#   1. Nearby Wi-Fi access points (read from iwd) → BeaconDB. ~100 m.
#   2. The last Wi-Fi fix taken while connected to the current access point.
#      BeaconDB's coverage is sparse — it answers only when it already knows two
#      of the visible APs, and around here it knows two at best, one of them a
#      robot vacuum's setup hotspot that comes and goes — so a good fix is
#      remembered per connected BSSID and reused when a later lookup misses.
#   3. ip-api.com, IP only. City level.
#
# GeoClue is deliberately not used: its Wi-Fi source only talks to
# wpa_supplicant, and NetworkManager runs on the iwd backend here, so it never
# sees an access point and degrades to an IP lookup (BeaconDB's GeoIP) that
# flips between towns ~45 km apart and takes 10 s doing it.

UA="quickshell-weather/1.0"
FIXES="$HOME/.local/share/quickshell/wifi_fixes.json"

# BeaconDB has no place names; Nominatim's reverse lookup fills the city in.
city_of() {   # lat lon
    curl -sfS -m 8 -A "$UA" \
        "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=10&accept-language=en&lat=$1&lon=$2" \
        | jq -r '.address | (.city // .town // .village // .municipality // "")' 2>/dev/null
}

emit() {   # lat lon city source
    jq -cn --argjson lat "$1" --argjson lon "$2" --arg city "$3" --arg src "$4" \
        '{status:"success", lat:$lat, lon:$lon, city:$city, source:$src}'
}

# The BSSID of the access point currently connected to, or nothing.
connected_bssid() {
    for st in $(busctl --system tree --list net.connman.iwd 2>/dev/null \
                | grep -E '^/net/connman/iwd/[0-9]+/[0-9]+$'); do
        busctl --system get-property net.connman.iwd "$st" \
            net.connman.iwd.Station ConnectedAccessPoint 2>/dev/null \
            | grep -oE '[0-9a-f]{12}"$' | tr -d '"' | sed 's/../&:/g; s/:$//'
    done | head -n1
}

# A locally administered BSSID (second bit of the first octet set) is almost
# always a randomised one — a phone hotspot or similar — which travels with
# its owner, so a fix taken next to it says nothing about where it is later.
is_fixed_ap() {
    case "$1" in ?[26aeAE]:*) return 1 ;; esac
    [ -n "$1" ]
}

# NetworkManager's iwd backend reports placeholder BSSIDs for every network but
# the connected one, so the real addresses come from iwd's BasicServiceSet
# objects, whose paths end in the BSSID. SSIDs ending in "_nomap" (hex
# 5f6e6f6d6170) have opted out of location databases and are skipped.
wifi() {
    macs=$(busctl --system tree --list net.connman.iwd 2>/dev/null \
        | grep -E '_(psk|open|8021x|wep)/[0-9a-f]{12}$' \
        | grep -v '5f6e6f6d6170_[a-z0-9]*/' \
        | grep -oE '[0-9a-f]{12}$' | sed 's/../&:/g; s/:$//' | sort -u)
    # The Ichnaea API needs at least two access points to answer.
    [ "$(printf '%s\n' "$macs" | grep -c .)" -ge 2 ] || return 1
    body=$(printf '%s\n' "$macs" | jq -Rnc \
        '{considerIp:false, wifiAccessPoints:[inputs | select(length>0) | {macAddress:.}]}')
    r=$(curl -sfS -m 8 -A "$UA" -H 'Content-Type: application/json' \
        -d "$body" https://api.beacondb.net/v1/geolocate 2>/dev/null) || return 1
    lat=$(printf '%s' "$r" | jq -e '.location.lat' 2>/dev/null) || return 1
    lon=$(printf '%s' "$r" | jq -e '.location.lng' 2>/dev/null) || return 1
    city=$(city_of "$lat" "$lon")

    if is_fixed_ap "$AP"; then
        mkdir -p "$(dirname "$FIXES")"
        { cat "$FIXES" 2>/dev/null || echo '{}'; } \
            | jq -c --arg ap "$AP" --argjson lat "$lat" --argjson lon "$lon" --arg city "$city" \
                '(if type == "object" then . else {} end)
                 | .[$ap] = {lat:$lat, lon:$lon, city:$city, at:now|floor}' \
            > "$FIXES.tmp" 2>/dev/null && mv "$FIXES.tmp" "$FIXES"
    fi
    emit "$lat" "$lon" "$city" beacondb-wifi
}

remembered() {
    is_fixed_ap "$AP" || return 1
    f=$(jq -ce --arg ap "$AP" '.[$ap] // empty' "$FIXES" 2>/dev/null) || return 1
    emit "$(printf '%s' "$f" | jq .lat)" "$(printf '%s' "$f" | jq .lon)" \
         "$(printf '%s' "$f" | jq -r '.city // ""')" wifi-remembered
}

AP=$(connected_bssid)

wifi       && exit 0
remembered && exit 0

# ip-api.com's free tier is HTTP-only.
curl -sfS -m 8 'http://ip-api.com/json/?fields=status,city,lat,lon' \
    | jq -c '. + {source:"ip-api"}' 2>/dev/null \
    || echo '{"status":"fail"}'
