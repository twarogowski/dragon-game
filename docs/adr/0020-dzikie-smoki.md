# ADR-0020: Zamiana smoków przez wymianę wyglądu, a nie węzła

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Na podniebnych wyspach żyją dzikie smoki, które gracz może oswoić i zamienić na swojego. Zapis, mapka, gwizdanie, ratowanie, ekwipunek i podpowiedzi zakładają, że każdy gracz ma na stałe jeden węzeł smoka.

## Decyzja
- Węzeł smoka gracza zostaje ten sam. Przy przesiadce smok gracza i dziki smok wymieniają się wyglądem, mocami, zaufaniem i miejscem.
- Dziki smok to ta sama scena co smok gracza. Różni się tylko autopilotem (`WildAutopilot`) i dodatkiem `WildDragon`, który obsługuje karmienie i przesiadkę tak jak inne rzeczy do użycia.
- Kto pierwszy nakarmi dzikiego smoka, z tym smok się zaprzyjaźnia. Drugi gracz nie może go już zabrać.
- Poziom i cechy należą do gracza, więc zamiana ich nie zmienia.
- Gdy żaden grający nie jest w pobliżu wyspy, jej smoki są ukryte i nie działają.

## Odrzucone opcje
- Podmiana węzła w `Rider.dragon`: każde miejsce podłączone do sygnałów smoka musiałoby przełączać się na nowego.
- Osobna, uproszczona klasa dzikiego smoka: po oswojeniu trzeba by ją zamieniać na prawdziwego smoka.

## Konsekwencje
- Zapis gracza się nie zmienił. Doszły tylko smoki wysp: wygląd, moc, zaufanie i czyj jest który. Ich miejsc nie zapisujemy.
- Przez kilka kroków po zamianie oba smoki się nie zderzają, bo silnik widzi je jeszcze na starych miejscach.
- Nowa wyspa dostaje smoki przez listę `dragons` w swoim pliku.
- Pilnuje tego `tests/test_wild_dragons.gd`.
