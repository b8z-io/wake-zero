#!/bin/sh
# Builds the CardputerZero AppStore package, wake-zero_<version>_arm64.deb, from an arm64 build of wake.
#   package/build-deb.sh [WAKE_BINARY] [OUT_DIR]       (defaults: ./wake and ./dist)
# It installs the same files as package/install.sh, so it cleanly replaces a copy installed that way.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BIN=${1:-$ROOT/wake}
OUT=${2:-$ROOT/dist}
PKG=wake-zero
VER=$(sed -n 's/^#define VERSION "\(.*\)"/\1/p' "$ROOT/src/main.c")
[ -n "$VER" ] || { echo "no VERSION in src/main.c"; exit 1; }
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
chmod 755 "$D"
A=$D/usr/share/APPLaunch
install -D -m 755 "$BIN" "$A/bin/wake"
install -D -m 644 "$ROOT/package/wake.desktop" "$A/applications/wake.desktop"
install -D -m 644 "$ROOT/package/wake_100.png" "$A/share/images/wake_100.png"
install -D -m 644 "$ROOT/package/wake_80.png" "$A/share/images/wake_80.png"
install -D -m 755 "$ROOT/package/install-ndi.sh" "$A/lib/wake-zero/install-ndi.sh"
install -D -m 644 "$ROOT/LICENSE" "$D/usr/share/doc/$PKG/copyright"
mkdir -p "$D/DEBIAN"
SIZE=$(du -sk "$D/usr" | cut -f1)
cat > "$D/DEBIAN/control" <<CONTROL
Package: $PKG
Version: $VER
Architecture: arm64
Maintainer: Andy Bates <35863400+b8z-io@users.noreply.github.com>
Installed-Size: $SIZE
Depends: libc6, libegl1, libgles2, libgbm1, libegl-mesa0, libgomp1, rpicam-apps-lite | rpicam-apps-core | rpicam-apps
Recommends: ffmpeg
Section: graphics
Priority: optional
Homepage: https://github.com/b8z-io/wake-zero
Description: Camera-reactive generative art for the M5Stack CardputerZero
 Point the camera at movement and six shader scenes paint with it: Ink, Strata,
 Lattice, Ripple, Echo and Thermal. The camera picture itself is never shown,
 saved or sent; only the art is. S saves a PNG, V records an MP4, and L sends
 the picture out as an NDI source after a one-off, optional NDI install:
 sudo /usr/share/APPLaunch/lib/wake-zero/install-ndi.sh
CONTROL
mkdir -p "$OUT"
dpkg-deb --root-owner-group --build "$D" "$OUT/${PKG}_${VER}_arm64.deb" >/dev/null
echo "$OUT/${PKG}_${VER}_arm64.deb"
