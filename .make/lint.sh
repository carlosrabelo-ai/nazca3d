#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOT_DIR="$REPO_ROOT/nazca3d"
TARGET_DIR="${TARGET_DIR:-$REPO_ROOT/target}"
BINARY_NAME="${BINARY_NAME:-nazca3d}"
FPC="${FPC:-fpc}"

mkdir -p "$TARGET_DIR/units"
"$FPC" -Mobjfpc -Sc -Sehw -FU"$TARGET_DIR/units" -Fu"$ROOT_DIR/src" -o"$TARGET_DIR/units/$BINARY_NAME" "$ROOT_DIR/src/main.pas"
