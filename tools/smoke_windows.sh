#!/bin/bash
# Starts the Windows build under Wine on a virtual screen: does it draw, does it take
# over an older save? Writes dist/smoke_windows.png. Run after tools/build.sh.
# Needs:
#   Ubuntu: apt-get install wine xvfb xauth imagemagick curl
#   Fedora: dnf install wine-core wine-common xorg-x11-server-Xvfb ImageMagick
#
# Godot 4.7 crashes in the Wine 9.0 of Ubuntu 24.04. If the installed Wine is older than 10,
# Wine 10 is unpacked to dist/wine10 and shown to this test only (the installed Wine provides
# the libraries it depends on). This works on Ubuntu only and needs root.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
installed=$(wine --version)  # like "wine-9.0 (Ubuntu 9.0~repack-4build3)"
installed=${installed#wine-}
if [ "${installed%%.*}" -ge 10 ]; then
  wine=wine
  run=(bash)
else
  [ "$(id -u)" = 0 ] || { echo "Wine $installed is too old; run as root to use Wine 10." >&2; exit 1; }
  wine=/usr/lib/wine/wine64
  run=(unshare -m bash)
  wine10=$root/dist/wine10
  if [ ! -d "$wine10/usr" ]; then
    mkdir -p "$wine10"
    for package in libwine wine64 wine64-preloader; do
      curl -fsSL --retry 3 -o "$wine10/$package.deb" \
        "https://archive.ubuntu.com/ubuntu/pool/universe/w/wine/${package}_10.0~repack-6ubuntu1_amd64.deb"
      dpkg -x "$wine10/$package.deb" "$wine10"
    done
    rm "$wine10"/*.deb
    dlls=usr/lib/x86_64-linux-gnu/wine/x86_64-windows
    cp "/$dlls/zlib1.dll" "$wine10/$dlls/"
  fi
fi
rm -f dist/smoke_windows.png
cat > dist/smoke_inner.sh <<'I'
if [ "$WINE" != wine ]; then
  for part in usr/lib/wine usr/lib/x86_64-linux-gnu/wine usr/share/wine; do
    mount --bind "$1/dist/wine10/$part" "/$part"
  done
fi
data="$WINEPREFIX/drive_c/users/$(id -un)/AppData/Roaming/Christbaumkugeln"
timeout 40 "$WINE" wineboot -i 2>/dev/null
mkdir -p "$data"
rm -f "$data"/*.json
sed 's/"version": "[^"]*"/"version": "1.0.0-beta.1"/' "$1/tests/fixtures/1.0.0/save.json" > "$data/christbaum.json"
timeout 40 "$WINE" "$1/dist/windows/Christbaumkugeln.exe" --audio-driver Dummy &
for _ in $(seq 25); do
  sleep 1
  [ -f "$data/christbaum.v1.0.0-beta.1.json" ] && break
done
sleep 5
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$1/project.godot")
import -window root "$1/dist/smoke_windows.png"
[ -f "$data/christbaum.v1.0.0-beta.1.json" ] && kill -0 $! \
  && grep -q "\"version\": \"$version\"" "$data/christbaum.json" && grep -q signature "$data/christbaum.json" \
  && echo "OK: running, older save archived, converted and signed"
result=$?
kill $! 2>/dev/null
exit $result
I
# A clean environment: Wine 9 and 10 crash on some of the variables of cloud sessions.
# Without mscoree and mshtml, Wine does not stop to ask whether to install Mono and Gecko.
env -i HOME="$HOME" PATH=/usr/bin:/bin WINE="$wine" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" \
  WINEPREFIX="$root/dist/wineprefix" \
  xvfb-run -a -s "-screen 0 1000x1100x24" "${run[@]}" dist/smoke_inner.sh "$root"
