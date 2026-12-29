# Jak pracujemy

## Zasady
1. **Szczerość.** Jeśli czegoś nie wiemy, mówimy to wprost i nie zmyślamy.
2. **Fakty.** Sprawdzamy je w źródłach i oddzielamy od opinii i przypuszczeń.
3. **Ważne decyzje zatwierdza człowiek**, chyba że sam zdecyduje inaczej.
4. **Małe kroki.** Po każdym etapie w grę da się zagrać.

## Środowisko
- [Godot 4.8](https://github.com/godotengine/godot/releases/tag/4.8-stable), wersja standardowa, bez .NET.
- `gdlint` i `gdformat`: `uv tool install gdtoolkit==4.8.0`.
- Opcjonalnie VS Code z rozszerzeniem `geequlim.godot-tools`.

Do samej gry i jej budowania wystarczy Godot z szablonami eksportu. Reszta jest potrzebna tylko do robienia nowych zasobów:

| Narzędzie | Do czego | Używana wersja |
|---|---|---|
| [Blender](https://www.blender.org/download/) | modele, `tools/models/` | 5.3.1 |
| [uv](https://docs.astral.sh/uv/) | skrypty Pythona do tekstur i dźwięków oraz `gdtoolkit` | dowolna aktualna |
| ffmpeg, curl | dźwięki, `tools/sounds/` | dowolna aktualna |

### Polecenia
Uruchamiaj je w głównym folderze repozytorium.

```bash
godot --headless --path . --import                   # raz po pobraniu i po dodaniu plików
godot --path .                                       # gra
godot --path . -- --seed=smok                        # świat wylosowany ze słowa, liczby lub „losowy”
godot --path . -- --pogoda=burza                    # stała pogoda: słońce, chmury, mgła, deszcz, burza
godot --path . --editor                              # edytor
tests/run_all.sh                                     # wszystkie testy, równolegle (na Windowsie w Git Bash)
godot --headless --fixed-fps 60 --path . -s tests/run_tests.gd -- test_rider.gd  # jeden plik
gdformat scripts tests && gdlint scripts tests       # formatowanie i kontrola kodu
tools/build/build.sh                                 # gra na Windows i Linuksa w build/ (Linux)
```

Budowanie na Windowsie opisuje [README.md](README.md). Ustawienia są w `export_presets.cfg`. Haseł ani certyfikatów tam nie wpisujemy.

**Zbudowana gra to nie to samo co gra z edytora.** Po większej zmianie zbuduj ją i uruchom. Jeśli scena zmienia coś w środku wczytanego modelu, musi mieć znacznik `[editable path="..."]` (w edytorze: „Edytowalne dzieci”), bo inaczej eksport tę zmianę wyrzuci. Pilnuje tego `test_export.gd`.

### Układ projektu
| Folder | Zawartość |
|---|---|
| `scenes/` | sceny; gra startuje od `main.tscn` |
| `scripts/` | kod gry |
| `resources/` | ustawienia i wygląd do zmiany w edytorze, np. `dragon_flight.tres`, `rider_movement.tres`, `riders/`, `skin_*.tres` i `rpg/` (cechy, tempo rozwoju), `world/` (kształt wyspy, strefa klimatyczna, morze), `quests/` i `people/` (ludy, stroje, budynki wiosek) |
| `tests/` | testy: plik `test_*.gd`, który rozszerza `TestCase`, z metodami `test_*` |
| `assets/` | tekstury i modele |
| `tools/` | generatory modeli, tekstur, dźwięków i ikony oraz skrypt budowania; poza grą |

Modele powstają ze skryptów w `tools/models/`, np. `blender --background --factory-startup --python tools/models/generate_dragon.py`. Ludzi, elfy i krasnoludy tworzy `generate_rider.py`, domy elfów i krasnoludów `generate_folk_village.py`, a zwierzęta `generate_animals.py`, wędkę i butelkę `generate_sea_finds.py`; po `--` można podać, które modele zbudować, np. `-- viking wizard`. Ciągłą skórę ze szkieletem robi `skin.py`.

Dźwięki to nagrania na licencji CC0. Nowe znajdziesz i pobierzesz skryptem `tools/sounds/find_sounds.py`, potem dopisz je w `prepare_sounds.py` i przetwórz. Ich źródła są w [assets/sounds/README.md](assets/sounds/README.md). Kod odtwarza je po nazwie pliku: `Sounds.play_on(self, &"roar")`.

Klawisze zmieniamy w edytorze: Projekt > Ustawienia projektu > Mapa wejść. Kod gry pyta o czynności przez `PlayerInput`, a nie o konkretne klawisze.

## Branche i PR-y
1. Weź zadanie z [rejestru](docs/tasks/README.md) albo dopisz nowe.
2. Utwórz branch od aktualnego `main`, np. `feat/t-006-wyspa`, `fix/...`, `docs/...`.
3. Zrób jedną spójną zmianę i zaktualizuj rejestry.
4. Otwórz PR do `main`. Podaj ID zadania, co się zmienia, jak to sprawdzono i czego nie sprawdzono.
5. PR scala człowiek. Do `main` nie commitujemy bezpośrednio.

Commity zaczynamy od typu: `feat:`, `fix:`, `docs:`, `test:`, `refactor:` lub `chore:`.

## Rejestry
Aktualizujemy je w tym samym PR co zmianę.

| Rejestr | Kiedy |
|---|---|
| [CHANGELOG.md](CHANGELOG.md) | zmiana widoczna dla gracza lub twórcy, sekcja „Niewydane” |
| [docs/adr/](docs/adr/README.md) | decyzja trudna do odwrócenia; przyjętego ADR nie przepisujemy, tylko zastępujemy nowym |
| [docs/tasks/](docs/tasks/README.md) | nowe zadanie lub zmiana statusu |
| [docs/ideas/](docs/ideas/README.md) | nowy pomysł na później albo decyzja o nim |
| [ROADMAP.md](ROADMAP.md) | zmiana celów, zakresu lub kolejności etapów |

## Styl
- Dokumentacja po polsku, nazwy w kodzie po angielsku.
- GDScript z typami zmiennych, parametrów i wartości zwracanych.
- Repozytorium jest publiczne: żadnych danych osobowych ani sekretów.
