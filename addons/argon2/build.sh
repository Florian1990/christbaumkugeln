#!/bin/bash
# Builds the libraries in bin/: build.sh [linux|windows], default: both.
# Downloads the Argon2 reference implementation once and checks it. Needs godot 4.7.2,
# curl, gcc and, for Windows:
#   Ubuntu: apt-get install gcc-mingw-w64-x86-64
#   Fedora: dnf install mingw64-gcc mingw64-winpthreads-static
set -euo pipefail
cd "$(dirname "$0")"
version=20190702
checksum=daf972a89577f8772602bf2eb38b6a3dd3d922bf5724d45e7f9589b5e830442c

mkdir -p bin build
touch build/.gdignore
archive=build/argon2-$version.tar.gz
if ! echo "$checksum  $archive" | sha256sum --check --status 2>/dev/null; then
  curl -fsSL --retry 3 -o "$archive" "https://github.com/P-H-C/phc-winner-argon2/archive/refs/tags/$version.tar.gz"
  echo "$checksum  $archive" | sha256sum --check --quiet
fi
argon2=build/phc-winner-argon2-$version
rm -rf "$argon2"
tar -xzf "$archive" -C build
cp "$argon2/LICENSE" bin/LICENSE-argon2.txt
(cd build && godot --headless --dump-gdextension-interface >/dev/null)

sources="src/extension.c"
for name in argon2 core encoding ref thread blake2/blake2b; do
  sources+=" $argon2/src/$name.c"
done
flags="-std=c11 -O2 -Wall -Wextra -Wno-cast-function-type -Wno-type-limits -DARGON2_NO_THREADS -I$argon2/include -I$argon2/src -Ibuild -shared -s"
if [ "${1:-linux}" = linux ]; then
  gcc $flags -fPIC -fvisibility=hidden -static-libgcc $sources -o bin/libargon2_godot.linux.x86_64.so
fi
if [ "${1:-windows}" = windows ]; then
  x86_64-w64-mingw32-gcc $flags -static $sources -o bin/argon2_godot.windows.x86_64.dll
fi
