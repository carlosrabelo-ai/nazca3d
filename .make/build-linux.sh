#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOT_DIR="$REPO_ROOT/nazca3d"
TARGET_DIR="${TARGET_DIR:-$REPO_ROOT/target}"
BINARY_NAME="${BINARY_NAME:-nazca3d}"
FPC="${FPC:-fpc}"
UNITS="$TARGET_DIR/units/release"

mkdir -p "$TARGET_DIR/release" "$UNITS"
echo "Building $BINARY_NAME (release)..."
"$FPC" -Mobjfpc -Sc -O2 -Xs -FU"$UNITS" -Fu"$ROOT_DIR/src" -o"$TARGET_DIR/release/$BINARY_NAME" "$ROOT_DIR/src/main.pas"
echo "Done: $TARGET_DIR/release/$BINARY_NAME"
