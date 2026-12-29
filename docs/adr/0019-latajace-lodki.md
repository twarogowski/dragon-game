# ADR-0019: Latająca łódka jako odmiana zwykłej łódki

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Przy powietrznym mieście mają cumować małe łódki pod balonem, z działkiem. Miasto cały czas płynie, a wsiadanie, miejsca, kamera, zapis i trafienia kulą działają już dla zwykłych łódek.

## Decyzja
- `SkyBoat` dziedziczy po `Boat` i zmienia tylko ruch, cumowanie, wygląd i głos. Reszta gry widzi ją jak każdą łódkę.
- Miejsce przy pirsie liczymy względem miasta. Łódka na cumie jest do niego przypięta, a lecąca blisko miasta przesuwa się razem z nim, więc lądowanie wygląda tak jak nad ziemią.
- Łódki stoją przy boku pirsów od strony miasta. Środek i nadlot od zewnątrz zostają dla smoków.
- Działko mierzy przed dziób, ale pirata albo drugiego gracza blisko tej linii namierza samo. Łódka nie ma osobnych klawiszy do celowania.
- Kula leci krok po kroku i sprawdza przeszkody promieniem. Tak samo liczymy celownik, więc pokazuje prawdziwe miejsce upadku.

## Odrzucone opcje
- Osobna klasa pojazdu: trzeba by powtórzyć wsiadanie, zapis, kamerę i podpowiedzi.
- Łódki jako części miasta: nie mogłyby od niego odlecieć.
- Kula z celem ustalonym przed strzałem, jak u piratów (ADR-0018): tam cel ma ostrzegać, a tu gracz sam celuje i przeszkody muszą się liczyć.

## Konsekwencje
- Kod, który pyta tylko o `sailor.boat`, działa też w powietrzu. Rzeczy wyłącznie morskie sprawdzają `is_airborne()` albo `is_flying()`.
- Łódką nie przeleci się przez portal i nie łowi się z niej ryb.
- Pilnuje tego `tests/test_sky_boats.gd`.
