#!/usr/bin/env bash
# Replace just the wordlist inside an already-installed .saver. No rebuild
# needed — the Mach-O binary reads wordlist.json from the bundle Resources
# at every activation, so dropping a new file in is enough.
#
# Usage: scripts/swap_wordlist.sh <input.csv>

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INPUT="${1:-}"
if [ -z "$INPUT" ]; then
  echo "usage: $0 <input.csv>" >&2
  exit 2
fi

DEST="$HOME/Library/Screen Savers/CustomWordOfTheDay.saver/Contents/Resources/wordlist.json"
if [ ! -f "$DEST" ]; then
  echo "No installed bundle at $DEST — run scripts/install.sh first" >&2
  exit 1
fi

swift build --product wotd-build >/dev/null
swift run --quiet wotd-build "$INPUT" "$DEST"

# Bust the wallpaper-settings thumbnail cache so the preview reflects the
# new content. The screensaver itself doesn't need this; it always re-reads
# wordlist.json at launch.
CACHE_DIR="$(getconf DARWIN_USER_CACHE_DIR)com.apple.wallpaper.extension.legacy/com.apple.wallpaper.legacy.thumbnails"
[ -d "$CACHE_DIR" ] && rm -rf "$CACHE_DIR"

# Touch the bundle so its mtime advances — some caches key off mtime.
touch "$HOME/Library/Screen Savers/CustomWordOfTheDay.saver"

echo "Swapped wordlist → $DEST"
echo "If System Settings has a stale preview, run: killall WallpaperAgent 'System Settings'"
