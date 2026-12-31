#!/bin/sh
# From the project root, use sh design/squirrel/source/draw.sh on macOS.
# Optionally pass process, boards or svg to redraw just that group.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .work process
export TMPDIR="$PWD/.work"
swiftc -module-cache-path "$TMPDIR/modules" source/*.swift -o "$TMPDIR/render"
"$TMPDIR/render" "$@"
