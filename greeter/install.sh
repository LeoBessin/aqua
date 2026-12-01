#!/bin/sh
# install.sh — install (or update) the aqua SDDM login theme and select it.
#
#   sudo ~/.config/quickshell/aqua/greeter/install.sh
#
# Copies greeter/sddm to /usr/share/sddm/themes/aqua (the sddm user can't read
# $HOME, so a symlink won't do) and selects it with /etc/sddm.conf.d/zzz-aqua.conf,
# which sorts after zz-glasslock.conf and so wins. The previous theme is left
# installed: delete zzz-aqua.conf to go back to it.
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
src=$(cd "$(dirname "$0")/sddm" && pwd)
dest=/usr/share/sddm/themes/aqua

rm -rf "$dest"
cp -r "$src" "$dest"
chown -R root:root "$dest"
chmod -R u=rwX,go=rX "$dest"

cat > /etc/sddm.conf.d/zzz-aqua.conf <<'CONF'
# aqua login theme (installed by ~/.config/quickshell/aqua/greeter/install.sh).
# Delete this file to return to the previous theme.
[Theme]
Current=aqua

[General]
# The battery card reads sysfs with XMLHttpRequest.
GreeterEnvironment=QML_XHR_ALLOW_FILE_READ=1
CONF

echo "aqua login theme installed at $dest and selected."
echo "Preview: sddm-greeter-qt6 --test-mode --theme $dest"
echo "Revert:  sudo rm /etc/sddm.conf.d/zzz-aqua.conf"
