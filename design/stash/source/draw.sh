#!/bin/sh
# Run on macOS with the Xcode command line tools.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build process
export TMPDIR="$PWD/.build"
export CLANG_MODULE_CACHE_PATH="$TMPDIR/modules"
swiftc -module-cache-path "$TMPDIR/modules" source/*.swift -o "$TMPDIR/draw"
"$TMPDIR/draw" "$@"
