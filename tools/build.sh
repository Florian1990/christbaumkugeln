#!/bin/bash
# Tests the game and builds in dist: christbaumkugeln-<version>-{linux,windows}.zip and
# the Windows installer christbaumkugeln-<version>.msi (for one user, not signed), and the version
# for browsers in dist/web.
# Works on Linux; needs godot 4.7.2 in the PATH and its export templates, python3 and:
#   Ubuntu: apt-get install curl gcc gcc-mingw-w64-x86-64 wixl zip
#   Fedora: dnf install curl gcc mingw64-gcc mingw64-winpthreads-static msitools zip
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist && touch dist/.gdignore  # keeps Godot from importing build results
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
addons/argon2/build.sh
# Godot 4.7.2 was once seen to abort on exit after a complete first import; then try again.
godot --headless --path . --import || godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
tools/test_updater.sh
rm -rf dist/linux dist/windows
mkdir -p dist/linux dist/windows
godot --headless --path . --export-release Linux dist/linux/christbaumkugeln.x86_64
godot --headless --path . --export-release Windows dist/windows/Christbaumkugeln.exe
test -s dist/linux/christbaumkugeln.x86_64 && test -s dist/windows/Christbaumkugeln.exe
godot --headless --path . -s res://tools/godot_license.gd -- "$PWD/dist/LICENSE-godot.txt" >/dev/null
for platform in linux windows; do
  test -s "$(ls dist/$platform/*argon2*)"
  cp LICENSE "dist/$platform/LICENSE.txt"
  cp dist/LICENSE-godot.txt addons/argon2/bin/LICENSE-argon2.txt assets/fonts/LICENSE-*.txt "dist/$platform/"
  zip="$PWD/dist/christbaumkugeln-$version-$platform.zip"
  rm -f "$zip"
  (cd "dist/$platform" && zip -q9r "$zip" .)
done
rm -f "dist/christbaumkugeln-$version.msi"
wixl -a x64 -D "Version=$version" -D Source=dist/windows -o "dist/christbaumkugeln-$version.msi" installer/christbaumkugeln.wxs
tools/build_web.sh
ls -lh dist/*"$version"*
