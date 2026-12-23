#!/bin/bash
# Tests the updater with a local stand-in for GitHub.
set -euo pipefail
cd "$(dirname "$0")/.."
folder=$(mktemp -d)
printf installer > "$folder/installer"
python3 tools/fake_github.py 18740 99.0.0 "$folder/installer" --log "$folder/log" &
trap 'kill %1; rm -rf "$folder"' EXIT
for _ in $(seq 50); do (exec 3<>/dev/tcp/127.0.0.1/18740) 2>/dev/null && break; sleep 0.1; done
FAKE_GITHUB=http://127.0.0.1:18740 godot --headless --path . res://tests/updater_test.tscn
grep -q '^18741 .* 200 token=False$' "$folder/log"
! grep '^18741 .*token=True' "$folder/log"
