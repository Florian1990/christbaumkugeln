#!/bin/bash
# Tests the game and builds dist/christbaumkugeln-<version>-{linux,windows}.zip.
# Works on Linux; needs godot 4.7.2 in the PATH and its export templates.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist && touch dist/.gdignore  # keeps Godot from importing build results
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
# Godot 4.7.2 was once seen to abort on exit after a complete first import; then try again.
godot --headless --path . --import || godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
rm -rf dist/linux dist/windows
mkdir -p dist/linux dist/windows
godot --headless --path . --export-release Linux dist/linux/christbaumkugeln.x86_64
godot --headless --path . --export-release Windows dist/windows/Christbaumkugeln.exe
test -s dist/linux/christbaumkugeln.x86_64 && test -s dist/windows/Christbaumkugeln.exe
for platform in linux windows; do
  test -s "$(ls dist/$platform/*argon2*)"
  cp addons/argon2/LICENSE-argon2.txt assets/fonts/LICENSE-*.txt "dist/$platform/"
  zip="$PWD/dist/christbaumkugeln-$version-$platform.zip"
  rm -f "$zip"
  (cd "dist/$platform" && zip -q9r "$zip" .)
done
ls -lh dist/*.zip
