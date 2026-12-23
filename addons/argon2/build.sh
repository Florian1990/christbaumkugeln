#!/bin/bash
# Rebuilds the libraries in bin/. Only needed after changes in src/.
# Needs gcc and, for Windows: apt-get install gcc-mingw-w64-x86-64
set -euo pipefail
cd "$(dirname "$0")"
sources="src/extension.c src/argon2/argon2.c src/argon2/core.c src/argon2/encoding.c src/argon2/ref.c src/argon2/thread.c src/argon2/blake2/blake2b.c"
flags="-std=c11 -O2 -Wall -Wextra -DARGON2_NO_THREADS -Isrc/argon2 -shared -s"
gcc $flags -fPIC -fvisibility=hidden -static-libgcc $sources -o bin/libargon2_godot.linux.x86_64.so &
x86_64-w64-mingw32-gcc $flags -static $sources -o bin/argon2_godot.windows.x86_64.dll -lcrypt32 &
wait -n; wait -n
ls -l bin
