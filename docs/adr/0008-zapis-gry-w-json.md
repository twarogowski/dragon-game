# ADR-0008: Zapis gry w pliku JSON, osobny dla każdego świata

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Postępy znikały po zamknięciu gry. Grają dzieci, więc zapis nie może zależeć od tego, czy ktoś o nim pamięta, a uszkodzony plik nie może skasować wszystkiego.

## Decyzja
- Gra zapisuje się sama: co 30 sekund, po ważnych wydarzeniach i przy wyjściu.
- Zapis to JSON w katalogu danych gracza (`user://`), po jednym pliku na świat: `zapis-<seed>.json`. Układ ręczny ma numer 0.
- Plik ma numer wersji. Zapisu z nowszej wersji gra nie wczytuje ani nie nadpisuje.
- Nowy plik najpierw powstaje obok, a dopiero potem zastępuje stary. Poprzedni zostaje jako kopia i wczytuje się, gdy główny jest uszkodzony.
- „Nowa gra” odkłada ostatni zapis na bok z końcówką `.stary`.
- Testy i skrypty uruchamiane przez `-s` nie ruszają zapisu gracza.

## Odrzucone opcje
- Zasób Godota (`.tres`): wygodniejszy, ale wczytany z obcego pliku może uruchomić kod.
- Kilka miejsc na zapis i ręczne zapisywanie: więcej menu, a na razie gra ta sama dwójka.

## Konsekwencje
- Nowa rzecz, która ma przetrwać zamknięcie gry, musi trafić do `SaveGame`.
- Nie zapisujemy tego, co trwa chwilę: many, działających eliksirów, pogody, zebranych ryb na ziemi ani nastroju mieszkańców.
- W miejscu „.stary” mieści się tylko jeden odłożony zapis.
