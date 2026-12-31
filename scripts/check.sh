#!/bin/bash
# Runs the built app through every behaviour offline, in parts side by side, and saves pictures to build/demo.
# --movie also makes build/demo/meepso.gif for the README.
set -uo pipefail
cd "$(dirname "$0")/.."
app="build/Meepso Cursor.app/Contents/MacOS/MeepsoCursor"; logs=build/demo/logs; mkdir -p "$logs"; rm -f "$logs"/*
part() {
  local log="$logs/$1-${2%/*}.txt"
  "$app" --render-demo Resources build/demo --part "$1" --shard "$2" > "$log" 2>&1 || echo "$1 $2" >> "$logs/failed"
}
part skins 0/1   # by itself, so its GPU timing is true
pids=()
for n in 0 1 2 3; do part idles $n/4 & pids+=($!); part gear $n/4 & pids+=($!); done
part basics 0/1 & pids+=($!); part trails 0/1 & pids+=($!); part dots 0/1 & pids+=($!); part friends 0/1 & pids+=($!)
[ "${1:-}" = --movie ] && { part movie 0/1 & pids+=($!); }
wait "${pids[@]}"
grep -h "^note" "$logs"/*.txt; grep -H FAIL "$logs"/*.txt
echo "$(cat "$logs"/*.txt | grep -c '^ok') checks passed"
if [ -e "$logs/failed" ]; then echo "FAILED: $(tr '\n' ';' < "$logs/failed")"; exit 1; fi
echo "ALL PASSED"
