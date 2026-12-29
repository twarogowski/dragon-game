#!/usr/bin/env bash
# Buduje grę do build/: plik .exe na Windows i program na Linuksa.
# Użycie: tools/build/build.sh [windows|linux|wszystko]   (inny Godot: GODOT=/ścieżka/godot ...)
# Potrzebne są szablony eksportu tej samej wersji Godota, zobacz CONTRIBUTING.md.
set -euo pipefail
cd "$(dirname "$0")/../.."
godot="${GODOT:-godot}"
case "${1:-wszystko}" in
windows) presets=(Windows) ;;
linux) presets=(Linux) ;;
wszystko) presets=(Windows Linux) ;;
*) echo "Nie znam „$1”. Wybierz: windows, linux albo wszystko." >&2 && exit 2 ;;
esac

version="$("$godot" --version | cut -d. -f1-3)" # np. 4.8.stable
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version"
if [ ! -d "$templates" ]; then
	echo "Brakuje szablonów eksportu $version w $templates." >&2
	echo "Edytor Godota: Edytor > Zarządzaj szablonami eksportu > Pobierz i zainstaluj." >&2
	exit 1
fi

"$godot" --headless --path . --import >/dev/null 2>&1 || true # kończy się błędem tylko przy pierwszym imporcie
for preset in "${presets[@]}"; do
	folder="build/${preset,,}"
	mkdir -p "$folder"
	log="$(mktemp)"
	"$godot" --headless --path . --export-release "$preset" >"$log" 2>&1 || { cat "$log" >&2 && exit 1; }
	if grep -qE '^(SCRIPT )?ERROR' "$log"; then cat "$log" >&2 && exit 1; fi
	rm "$log"
	ls -lh "$folder"
done
