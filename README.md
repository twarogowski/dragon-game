# Smocza Wyspa

<img src="icon.png" width="96" alt="Czerwony smok">

Gra 3D o jeźdźcach i smokach dla jednej lub dwóch osób przy jednym komputerze. Oswajasz smoka, latasz między wyspami, zwiedzasz lochy, pływasz i latasz łódkami oraz poznajesz mieszkańców. Działa w [Godocie 4.8](https://godotengine.org), a cały kod jest w GDScripcie.

![Smoki nad wyspą](docs/images/smoki.webp)

## Uruchomienie
1. Zainstaluj [Godota 4.8](https://github.com/godotengine/godot/releases/tag/4.8-stable), wersję standardową, bez .NET.
2. Pobierz repozytorium i w jego folderze wpisz:

```bash
godot --headless --path . --import   # tylko za pierwszym razem
godot --path .
```

Możesz też otworzyć `project.godot` w edytorze Godota i nacisnąć F5.

## Budowanie gry na Windows i Linuksa
Potrzebne są szablony eksportu tej samej wersji: w edytorze Godota **Edytor > Zarządzaj szablonami eksportu > Pobierz i zainstaluj**.

Na Linuksie jedno polecenie robi obie wersje:

```bash
tools/build/build.sh                 # albo: build.sh windows, build.sh linux
```

Na Windowsie, w PowerShellu:

```powershell
mkdir build\windows
godot --headless --path . --import
godot --headless --path . --export-release Windows
```

Gra to jeden plik: `build/windows/SmoczaWyspa.exe` albo `build/linux/SmoczaWyspa.x86_64`. Można go skopiować na inny komputer, Godot nie jest tam potrzebny. Plik nie ma podpisu cyfrowego, więc Windows może ostrzec przy pierwszym uruchomieniu.

Zapis gry leży poza repozytorium: na Windowsie w `%APPDATA%\Godot\app_userdata\Smocza Wyspa`, na Linuksie w `~/.local/share/godot/app_userdata/Smocza Wyspa`.

## Klawisze

| Czynność | Gracz 1 | Gracz 2 |
|---|---|---|
| Ruch | W A S D | strzałki |
| Skok, lot w górę | Spacja | L |
| Lot w dół | C | K |
| Akcja: wsiadanie, rozmowa, zbieranie | E | O |
| Bieg, moc smoka, wędka w łódce | F | P |
| Czar | X | J |
| Gwizd na smoka, zmiana mocy | R | I |
| Karta postaci i plecak | Q | U |
| Mapka | T | Y |

Wspólne: M wycisza dźwięk, Esc otwiera menu (tam wybiera się też grę dla jednej osoby).

## Dalszy rozwój

| Szukasz | Zajrzyj do |
|---|---|
| zasad pracy, narzędzi i układu projektu | [CONTRIBUTING.md](CONTRIBUTING.md) |
| kierunku i etapów | [ROADMAP.md](ROADMAP.md) |
| pomysłów na później | [docs/ideas](docs/ideas/README.md) |
| zadań | [docs/tasks](docs/tasks/README.md) |
| historii zmian | [CHANGELOG.md](CHANGELOG.md) |
| decyzji technicznych | [docs/adr](docs/adr/README.md) |
| źródeł dźwięków (CC0) | [assets/sounds/README.md](assets/sounds/README.md) |
