#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p source/.build
export TMPDIR="$PWD/source/.build"
swiftc -O -module-cache-path "$TMPDIR/modules" source/main.swift -o "$TMPDIR/draw"
"$TMPDIR/draw" "$@"
