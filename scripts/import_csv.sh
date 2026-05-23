#!/usr/bin/env bash
# Convert a 3-column CSV into the wordlist.json the .saver bundle expects.
#
# Usage: scripts/import_csv.sh <input.csv> [output.json]
#
# Output defaults to build/wordlist.json so the next `scripts/build_saver.sh`
# run picks it up automatically.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ $# -lt 1 ]; then
  echo "usage: $0 <input.csv> [output.json]" >&2
  exit 2
fi

INPUT="$1"
OUTPUT="${2:-$ROOT/build/wordlist.json}"
mkdir -p "$(dirname "$OUTPUT")"

swift build --product wotd-build >/dev/null
swift run --quiet wotd-build "$INPUT" "$OUTPUT"
