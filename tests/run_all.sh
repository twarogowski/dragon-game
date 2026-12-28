#!/usr/bin/env bash
# Uruchamia każdy plik testów w osobnym procesie, po kilka naraz.
# Użycie: tests/run_all.sh [polecenie godota]
cd "$(dirname "$0")/.." || exit 1
godot="${1:-godot}"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT
ls tests/test_*.gd | xargs -n1 basename | grep -v '^test_case.gd$' |
	xargs -P 6 -I{} sh -c "\"$godot\" --headless --fixed-fps 60 --path . -s tests/run_tests.gd -- {} >\"$logs/{}.log\" 2>&1 || touch \"$logs/failed\""
grep -hvE '^(OK|Godot Engine|$)' "$logs"/*.log | grep -v '^Przeszło'
awk -F'[:,]' '/^Przeszło/ {ok += $2; bad += $4} END {printf "Razem przeszło: %d, nie przeszło: %d\n", ok, bad}' "$logs"/*.log
for log in "$logs"/*.log; do # plik, który zamknął grę przed końcem, też nie przeszedł
	grep -q '^Przeszło' "$log" || { echo "BŁĄD  $(basename "$log" .log): testy urwały się przed końcem" && touch "$logs/failed"; }
done
[ ! -e "$logs/failed" ]
