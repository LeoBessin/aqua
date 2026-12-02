#!/bin/sh
# build-shaders.sh — compile shaders/*.frag to the .qsb files QML loads.
# The .qsb files are committed, so this is only needed after editing a shader.
set -eu
cd "$(dirname "$0")/../shaders"

qsb=""
for q in qsb qsb6 qsb-qt6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb; do
    if command -v "$q" >/dev/null 2>&1; then qsb="$q"; break; fi
done
[ -n "$qsb" ] || { echo "build-shaders: qsb not found (install qt6-shadertools)" >&2; exit 1; }

for f in *.frag; do
    "$qsb" --qt6 -o "$f.qsb" "$f"
    echo "built $f.qsb"
done

# Qt caches shaders by url for the life of the process, so a rebuilt .qsb is
# ignored by `shell reload`. QML loads it as "<name>.qsb?rev=<hash>"; bump the hash.
rev=$(cat *.qsb | md5sum | cut -c1-8)
sed -i "s|\.frag\.qsb\") + \"?rev=[^\"]*\"|.frag.qsb\") + \"?rev=$rev\"|" ../components/LiquidGlass.qml
echo "shader rev $rev"
