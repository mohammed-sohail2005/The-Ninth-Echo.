#!/usr/bin/env bash
# Runs every test scenario, three at a time. Usage: bash tests/run.sh [path to godot]
cd "$(dirname "$0")/.." || exit 1
GODOT="${1:-./tools/godot/Godot_v4.8-stable_win64_console.exe}"
LOGS="$(mktemp -d)"
run() {
	timeout 90 "$GODOT" --headless --path . --fixed-fps 60 res://tests/playthrough.tscn -- --test "$1" >"$LOGS/$1.log" 2>&1
	echo $? >"$LOGS/$1.code"
}
for group in "solve_1 solve_2 solve_3" "fragments rules no_skips" "no_high_bridge flow"; do
	for name in $group; do run "$name" & done
	wait
done
status=0
for name in solve_1 solve_2 solve_3 fragments rules no_skips no_high_bridge flow; do
	grep -E "^(PASS|FAIL|  FAIL|  furthest)|ERROR|WARNING" "$LOGS/$name.log" | head -12
	[ "$(cat "$LOGS/$name.code")" = 0 ] || { status=1; echo "  ($name exited with $(cat "$LOGS/$name.code"))"; }
done
rm -rf "$LOGS"
exit $status
