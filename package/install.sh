#!/bin/sh
# Installs Wake on the CardputerZero so it appears in the launcher. Run on the device from the unpacked folder:
#   sudo ./install.sh
set -e
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run with sudo: sudo ./install.sh"; exit 1; }
APP=/usr/share/APPLaunch

# Libraries: OpenGL ES through Mesa (VideoCore IV), and rpicam-vid for the camera.
need=""
for p in libegl1 libgles2 libgbm1 libegl-mesa0 libgomp1; do
  dpkg -s "$p" >/dev/null 2>&1 || need="$need $p"
done
updated=""
if [ -n "$need" ]; then
  echo "installing:$need"
  apt-get update -q && updated=1 && apt-get install -y -q --no-install-recommends $need
fi
# rpicam-vid comes in different packages on different images (rpicam-apps-lite on the stock CardputerZero image,
# rpicam-apps-core on newer ones): use whichever this one has.
if ! command -v rpicam-vid >/dev/null 2>&1; then
  [ -n "$updated" ] || apt-get update -q
  for p in rpicam-apps-lite rpicam-apps-core rpicam-apps; do
    if [ -n "$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/ && $2 != "(none)"')" ]; then
      echo "installing: $p (for the camera)"
      apt-get install -y -q --no-install-recommends "$p" && break
    fi
  done
  command -v rpicam-vid >/dev/null 2>&1 || echo "warning: no rpicam-vid found, so Wake will run without the camera"
fi

install -D -m 755 wake "$APP/bin/wake"
install -D -m 644 wake_100.png "$APP/share/images/wake_100.png"
install -D -m 644 wake_80.png "$APP/share/images/wake_80.png"
install -D -m 644 wake.desktop "$APP/applications/wake.desktop"

# The launcher runs apps as its configured user (pi unless changed): it needs the GPU, screen, keyboard and camera.
user=${SUDO_USER:-pi}
for g in video render input; do
  getent group "$g" >/dev/null && ! id -nG "$user" | grep -qw "$g" && usermod -aG "$g" "$user" && echo "added $user to $g (takes effect at next login or reboot)" || true
done
# NDI output (L in Wake): the library comes from NDI under its own licence, so it's offered, not bundled.
if [ ! -f "$APP/lib/ndi/libndi.so.6" ] && [ -x ./install-ndi.sh ]; then
  if [ -t 0 ]; then
    echo; echo "Optional: NDI output, so pressing L in Wake makes it appear as \"Wake Zero\" in OBS / NDI Monitor."
    ./install-ndi.sh || echo "NDI wasn't installed (see above). Try again later with: sudo $(pwd)/install-ndi.sh"
  else
    echo "for NDI output later: sudo $(pwd)/install-ndi.sh"
  fi
fi
echo "installed: Wake is in the launcher. To try it from SSH instead: $APP/bin/wake (Q or Esc quits)"
