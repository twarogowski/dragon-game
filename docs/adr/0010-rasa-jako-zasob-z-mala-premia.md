# ADR-0010: Rasa jako zasób: wygląd i mała premia

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Do ludzi dochodzą elfy i krasnoludy. Roadmapa pytała, czy rasy różnią się tylko wyglądem, czy też umiejętnościami. ADR-0005 zakładał, że nowa rasa to nowy plik z cechami.

## Decyzja
- Rasy różnią się wyglądem i małą premią, a żadna nie jest wyraźnie lepsza. Człowiek zdobywa więcej doświadczenia, elf wyżej skacze i ma więcej many, a krasnolud dłużej biega i mocniej stoi na nogach po ciosie.
- Rasę opisuje plik `Race` w `resources/races/`: model, stroje obu graczy, premie i dopasowanie czapek. Wszystkie rasy mają te same cztery cechy, a premia rasy mnoży wynik końcowy.
- Rasę wybiera każdy gracz osobno na początku nowej gry. Później zmienia ją w menu pod Esc i niczego przy tym nie traci. Zapis pamięta rasę, a stary zapis bez niej oznacza człowieka.
- Modele powstają w tym samym generatorze co ludzie. Krasnolud to inne proporcje tej samej budowy (`dwarf_warp`), więc wszystkie rasy mają wspólne kości, ruchy i rzeczy do noszenia.

## Odrzucone opcje
- Tylko wygląd: wybór niczego by nie zmieniał w grze.
- Osobne umiejętności każdej rasy: ciekawsze, ale trudniej je wyważyć, a dwóch graczy szybko uznałoby jedną rasę za lepszą.
- Osobny zestaw cech dla każdej rasy, jak zakładał ADR-0005: zmiana rasy w trakcie gry zepsułaby rozdane punkty.

## Konsekwencje
- Nowa rasa to plik `Race`, dwa stroje, model i wpis na liście w `RacePanel`.
- Nowy rodzaj premii wymaga pola w `Race` i miejsca w kodzie, które go użyje.
- `tests/test_races.gd` pilnuje, żeby żadna premia nie przekroczyła 1,5.
