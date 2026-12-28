#!/usr/bin/env bash
# All tests, split in parts that run side by side (each with its own settings folder, so they can't disturb each other).
# Usage: bash tests/run_parallel.sh [parts, default 6]
cd "$(dirname "$0")/.."
G="${GODOT:-C:/Users/giova/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe}"
N=${1:-6}
OUT=$(mktemp -d)
for i in $(seq "$N"); do
  mkdir -p "$OUT/user$i"
  APPDATA=$(cygpath -w "$OUT/user$i") "$G" --headless --path . --fixed-fps 60 -s res://tests/run_part.gd -- --part="$i/$N" > "$OUT/$i.log" 2>&1 &
done
wait
grep -h "^  FAIL\|SCRIPT ERROR\|Parse Error" "$OUT"/*.log | sort | uniq -c
grep -H "^RESULT" "$OUT"/*.log | sed 's/.*\///'
echo "checks ok: $(cat "$OUT"/*.log | grep -c '^  ok')   logs: $OUT"
[ "$(cat "$OUT"/*.log | grep -c '^RESULT: PASS')" = "$N" ]
