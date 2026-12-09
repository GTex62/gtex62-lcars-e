#!/usr/bin/env bash
# scripts/bootstrap-runtime.sh
# Create any missing runtime config through core.
# The binding file comes from core's examples/runtime/suites/lcars-e.toml.example.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUITE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CACHE_ROOT="${GTEX62_CACHE_DIR:-${GTEX62_CONKY_CACHE_DIR:-$HOME/.cache/gtex62-core}}"
CORE_REPO="${GTEX62_CORE_DIR:-${GTEX62_CONKY_ENGINE_DIR:-$HOME/.config/conky/gtex62-core}}"
CORE_BOOTSTRAP="${GTEX62_CORE_BOOTSTRAP:-$CORE_REPO/bin/gtex62-core-bootstrap-runtime}"

if [[ ! -x "$CORE_BOOTSTRAP" ]]; then
  echo "Core bootstrap not found at: $CORE_BOOTSTRAP" >&2
  echo "Clone gtex62-core beside this suite, then run this again." >&2
  exit 1
fi

export CONKY_SUITE_DIR="$SUITE_DIR"
"$CORE_BOOTSTRAP" --suite-dir "$SUITE_DIR" "$@"

mkdir -p "$CACHE_ROOT/runtime/pids"
