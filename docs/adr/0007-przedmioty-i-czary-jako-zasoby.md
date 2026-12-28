# ADR-0007: Przedmioty i czary jako zasoby, jedna waluta

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Do gry dochodzą magia, przedmioty, pieniądze i handel. Przedmiotów i czarów będzie przybywać, więc dodanie kolejnego nie powinno wymagać zmian w wielu miejscach.

## Decyzja
- Każdy przedmiot to plik `resources/items/*.tres`, a każdy czar to plik `resources/spells/*.tres`. Cena, opis, model i premie są danymi.
- Każdy gracz ma jeden plecak (`Backpack`): monety, rzeczy, założony ubiór i znane czary. Ryby też są przedmiotem w plecaku.
- Jest jedna waluta: złote monety. Sprzedawca odkupuje rzeczy za połowę ceny.
- Założone rzeczy dodają punkty do cech z ADR-0005, więc działają przez te same zasady co rozwój postaci.
- Czarów uczy czarodziej. Pierwszy jest darmowy, kolejne kupuje się jako zwoje.

## Odrzucone opcje
- Osobna waluta na każdej wyspie: ciekawsza, ale trudniejsza dla młodszych graczy i wymaga wymiany pieniędzy.
- Przedmioty zapisane w kodzie: mniej plików, ale każda nowa rzecz to zmiana w skryptach.

## Konsekwencje
- Nowy przedmiot o znanym działaniu to nowy plik i wpis u sprzedawcy. Nowy rodzaj działania lub czaru nadal wymaga kodu.
- Pole `id` przedmiotu i czaru musi być takie jak nazwa pliku i nie może się zmieniać, bo trafia do zapisu gry (ADR-0008).
