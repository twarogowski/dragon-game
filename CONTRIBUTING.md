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

Projektu Godota jeszcze nie ma. Polecenia uruchamiania i testów dodamy razem z nim (T-004).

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
| [ROADMAP.md](ROADMAP.md) | zmiana celów, zakresu lub kolejności etapów; nowe pomysły |

## Styl
- Dokumentacja po polsku, nazwy w kodzie po angielsku.
- GDScript z typami zmiennych, parametrów i wartości zwracanych.
- Repozytorium jest publiczne: żadnych danych osobowych ani sekretów.
