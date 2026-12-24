#!/bin/bash
# Plays through the game on a virtual screen and stores screenshots.
# Needs:
#   Ubuntu: apt-get install xvfb xauth
#   Fedora: dnf install xorg-x11-server-Xvfb
set -euo pipefail
cd "$(dirname "$0")/.."
export SHOTS="${1:-$PWD/dist/shots}" SAMPLE="$PWD/examples/christbaum-texte.json"
mkdir -p "$SHOTS" dist
touch dist/.gdignore
SHOTS="$(cd "$SHOTS" && pwd)"
# Both parts at once, each on a screen of its own.
play() {
  PART=$1 xvfb-run -a -s "-screen 0 1600x1300x24" \
    godot --path . --audio-driver Dummy --rendering-driver opengl3 res://tests/ui_tour.tscn
}
play leader & leader=$!
play friend & friend=$!
result=0
wait $leader || result=1
wait $friend || result=1
exit $result
