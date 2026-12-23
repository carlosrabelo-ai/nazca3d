#!/usr/bin/env bash
set -euo pipefail

FPC="${FPC:-fpc}"
PTOP="${PTOP:-ptop}"

command -v "$FPC" >/dev/null 2>&1 || { echo "fpc not found on PATH" >&2; exit 1; }
echo "fpc $($FPC -iV)"

if command -v "$PTOP" >/dev/null 2>&1; then
  echo "ptop found: $(command -v "$PTOP")"
else
  echo "note: ptop not found on PATH (needed for 'make fmt' and 'make quality')"
fi
