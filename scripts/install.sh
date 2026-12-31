#!/bin/bash
# Builds on this Mac, installs to /Applications and opens it.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh
osascript -e 'tell application id "app.meepsocursor.MeepsoCursor" to quit' >/dev/null 2>&1 || true
sleep 1
rm -rf "/Applications/Meepso Cursor.app"
cp -R "build/Meepso Cursor.app" /Applications/
open "/Applications/Meepso Cursor.app"
echo "Installed. Look for the dog in the menu bar."
