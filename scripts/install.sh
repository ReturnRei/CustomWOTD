#!/usr/bin/env bash
# Install the built .saver into the user's screensaver directory and open
# the Wallpaper/Screen Saver pane so the user can pick it.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SAVER="$ROOT/build/CustomWordOfTheDay.saver"
DEST_DIR="$HOME/Library/Screen Savers"

if [ ! -d "$SAVER" ]; then
  echo "No built .saver at $SAVER — run scripts/build_saver.sh first" >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
rm -rf "$DEST_DIR/CustomWordOfTheDay.saver"
cp -R "$SAVER" "$DEST_DIR/"

echo "Installed → $DEST_DIR/CustomWordOfTheDay.saver"
echo ""
echo "Activate it in:"
echo "  System Settings → Wallpaper / Screen Saver → 'Custom Word of the Day'"
echo ""
echo "Opening the relevant pane now…"
open "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension" || true
