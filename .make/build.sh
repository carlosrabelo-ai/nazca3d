#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOT_DIR="$REPO_ROOT/nazca3d"
TARGET_DIR="${TARGET_DIR:-$REPO_ROOT/target}"
BINARY_NAME="${BINARY_NAME:-nazca3d}"
FPC="${FPC:-fpc}"

mkdir -p "$TARGET_DIR/debug" "$TARGET_DIR/units"
echo "Building $BINARY_NAME (debug)..."
"$FPC" -Mobjfpc -Sc -g -gl -O- -FU"$TARGET_DIR/units" -Fu"$ROOT_DIR/src" -o"$TARGET_DIR/debug/$BINARY_NAME" "$ROOT_DIR/src/main.pas"
echo "Done: $TARGET_DIR/debug/$BINARY_NAME"
