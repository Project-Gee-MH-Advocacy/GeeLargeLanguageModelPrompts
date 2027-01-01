#!/usr/bin/env bash
set -euo pipefail

if (( $# )); then
  printf '%s\n' 'Usage: bash scripts/test.sh' >&2
  exit 2
fi
command -v node >/dev/null || { printf '%s\n' 'Install Node.js 24 to run the tests.' >&2; exit 1; }
cd "$(dirname "$0")/.."
node --test test/routing.test.mjs
