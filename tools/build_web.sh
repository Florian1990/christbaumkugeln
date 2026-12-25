#!/bin/bash
# Builds the version for browsers and phones in dist/web: build_web.sh [tests]
#   tests: a build that runs tests/run_tests.gd in the browser instead, in dist/web-tests.
# Run after "godot --import". Needs godot 4.7.2 and its export templates (web_nothreads_*),
# curl and python3. Argon2 (noble-hashes) and an emoji font are downloaded once and checked.
set -euo pipefail
cd "$(dirname "$0")/.."
noble=2.5.1
noble_checksum=18479df876992847d34781934b9a516afe86288718e34b7b320fbb02a01254ce
twemoji=15.0.3
twemoji_checksum=10cb935907d7dc3d46e254d6ff54b3e042652eb08f6973c81cd2c4225e6ebac5

mkdir -p dist && touch dist/.gdignore
load() {  # name in the npm registry, file there, checksum
  local archive=dist/$2
  echo "$3  $archive" | sha256sum --check --status 2>/dev/null && return
  curl -fsSL --retry 3 -o "$archive.part" "https://registry.npmjs.org/$1/-/$2"
  echo "$3  $archive.part" | sha256sum --check --quiet
  mv "$archive.part" "$archive"
}
load @noble/hashes "hashes-$noble.tgz" "$noble_checksum"
load twemoji-colr-font "twemoji-colr-font-$twemoji.tgz" "$twemoji_checksum"

preset=Web out=dist/web mode=release
[ "${1:-}" != tests ] || preset="Web tests" out=dist/web-tests mode=debug
rm -rf "$out"
mkdir -p "$out/noble"
godot --headless --path . "--export-$mode" "$preset" "$out/index.html"
test -s "$out/index.wasm" && test -s "$out/index.pck"
rm -f "$out/index.png"  # Godot's own picture for the start, not used by web/shell.html
cp web/{start,bridge,audio,keyboard,argon2,sw}.js web/manifest.webmanifest web/icon-*.png "$out/"
# argon2.js and what it imports
tar -xzf "dist/hashes-$noble.tgz" -C "$out/noble" --strip-components=1 \
  package/{argon2,blake2,_blake,_md,_u64,utils}.js package/LICENSE
mv "$out/noble/LICENSE" "$out/LICENSE-noble-hashes.txt"
# Emojis: the browser does not lend its fonts to the game.
tar -xzf "dist/twemoji-colr-font-$twemoji.tgz" -C "$out" --strip-components=1 package/twemoji.woff2 package/LICENSE
mv "$out/LICENSE" "$out/LICENSE-twemoji.txt"
cat >> "$out/LICENSE-twemoji.txt" <<'L'

The pictures are Twemoji, Copyright Twitter, Inc and other contributors, licensed under CC-BY 4.0:
https://creativecommons.org/licenses/by/4.0/
L
cp LICENSE "$out/LICENSE.txt"
cp assets/fonts/LICENSE-*.txt "$out/"
godot --headless --path . -s res://tools/godot_license.gd -- "$PWD/$out/LICENSE-godot.txt" >/dev/null

python3 - "$out" <<'P'
import base64, hashlib, json, pathlib, re, sys
out = pathlib.Path(sys.argv[1])
version = re.search(r'^config/version="(.*)"$', pathlib.Path("project.godot").read_text(), re.M)[1]
files = {}
for path in sorted(out.rglob("*")):
    if path.is_file() and path.name != "sw.js" and not path.name.startswith("LICENSE"):
        files[path.relative_to(out).as_posix()] = base64.b64encode(hashlib.sha256(path.read_bytes()).digest()).decode()
listing = json.dumps(files, indent=2)
version += "-" + hashlib.sha256(listing.encode()).hexdigest()[:8]
worker = (out / "sw.js").read_text()
for mark, value in (("@VERSION@", version), ("{/*@FILES@*/}", listing)):
    assert mark in worker, mark
    worker = worker.replace(mark, value)
(out / "sw.js").write_text(worker)
P
du -sh "$out"
