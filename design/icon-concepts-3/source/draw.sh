#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p source/build
export TMPDIR="$PWD/source/build"
swiftc -module-cache-path "$TMPDIR/modules" source/*.swift -o "$TMPDIR/draw"
"$TMPDIR/draw" "$@"
