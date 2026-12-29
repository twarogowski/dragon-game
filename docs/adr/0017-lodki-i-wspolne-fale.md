# ADR-0017: Łódki na wspólnych falach i głęboka woda

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Gracze mają pływać między wyspami. Fale liczyła dotąd tylko karta graficzna, otwarte morze było płaskie, a jeździec mógł przejść je pieszo po niewidzialnym dnie.

## Decyzja
- Wzór fal jest zapisany dwa razy: w `shaders/waves.gdshaderinc` dla obrazu i w `scripts/sea/sea.gd` dla gry. Oba czytają jeden zegar, globalny parametr shadera `sea_time`.
- Łódka to `CharacterBody3D`. Wysokość i przechył bierze wprost z fal, a szybkość ze steru, wioseł i wiatru. Nigdy się nie wywraca.
- `DockSites` szuka miejsc na pomosty po ułożeniu świata i niczego nie losuje, więc istniejące światy i zapisy się nie zmieniają.
- Dno morza zatrzymuje tylko smoki (osobna warstwa zderzeń). Jeździec pływa, a prąd odnosi go do brzegu. Pilnuje tego węzeł `Sailor`.
- Jeźdźca nie łapie już dno morza, więc `Sailor` przenosi na powierzchnię każdego, kto znalazł się pod terenem.
- Wodę we wnętrzu kadłuba zasłania niewidzialna pokrywa, która zapisuje samą głębię.
- Pusta łódka, od której wszyscy gracze są dalej niż 260 metrów, przestaje się kołysać. Porzucona wraca na pomost po trzech minutach.
- Zapis pamięta łódkę, w której siedzi gracz, i jej miejsce, więc rejs trwa dalej. Gdyby tej łódki już nie było, gracz wraca na pomost. Puste łódki po wczytaniu stoją przy pomostach.

## Odrzucone opcje
- `RigidBody3D` z wyporem: trudniejszy do opanowania dla dzieci i mógłby się wywrócić.
- Odczyt wysokości fal z karty graficznej: spowalnia każdą klatkę.
- Płaskie morze: łódka wyglądałaby jak na szynach.

## Konsekwencje
- Zmiana fal wymaga poprawki w obu plikach.
- Nowa wyspa dostaje pomost sama, jeśli ma łagodny brzeg i głęboką wodę obok.
- Pilnuje tego `tests/test_boats.gd`.
