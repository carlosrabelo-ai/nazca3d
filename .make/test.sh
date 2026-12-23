#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOT_DIR="$REPO_ROOT/nazca3d"
TARGET_DIR="${TARGET_DIR:-$REPO_ROOT/target}"
BINARY_NAME="${BINARY_NAME:-nazca3d}"
FPC="${FPC:-fpc}"
TEST_BIN="$TARGET_DIR/test/${BINARY_NAME}-tests"

mkdir -p "$TARGET_DIR/test" "$TARGET_DIR/units"
"$FPC" -Mobjfpc -Sc -FU"$TARGET_DIR/units" -Fu"$ROOT_DIR/src" -Fu"$ROOT_DIR/tests" -o"$TEST_BIN" "$ROOT_DIR/tests/test_main.pas"
echo "Running tests..."
exec "$TEST_BIN" "$@"
