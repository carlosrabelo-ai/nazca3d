#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOT_DIR="$REPO_ROOT/nazca3d"
PTOP="${PTOP:-ptop}"

command -v "$PTOP" >/dev/null 2>&1 || { echo "ptop not found on PATH" >&2; exit 1; }
find "$ROOT_DIR/src" "$ROOT_DIR/tests" -type f \
  \( -name '*.pas' -o -name '*.pp' -o -name '*.inc' -o -name '*.lpr' \) -print0 |
while IFS= read -r -d '' src; do
  tmp="$(mktemp)"
  "$PTOP" "$src" "$tmp"
  mv "$tmp" "$src"
done
