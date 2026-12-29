# ADR-0016: Portale ze zdjęciem celu i miejscem wyliczanym ze świata

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Sześć wysp i powietrzne miasto dzielą setki metrów. Gracze mają przenosić się między nimi pieszo i w locie, także w wylosowanych światach i w już zapisanych grach.

## Decyzja
- `PortalSites` szuka miejsca po ułożeniu całego świata i niczego nie losuje: sprawdza punkty od równiny wyspy na zewnątrz. Miejsce musi być równe, suche, z dala od budowli i z wolnym dolotem z obu stron. Gdy takiego nie ma, warunki łagodnieją. Dzięki temu portale nie przesuwają niczego w istniejących światach, a zapis nie musi pamiętać ich położenia.
- Na dolocie nie rosną drzewa.
- Portal miasta jest jego dzieckiem i płynie razem z nim. Jego przeszkody należą do bryły miasta.
- `Portal` odpowiada za wygląd i stany (śpi, budzi się, działa), a `PortalNetwork` za cele, przechodzenie i zapis.
- Przejście wykrywamy w układzie odniesienia kręgu: droga gracza z jednego kroku musi przeciąć otwór. Wychodzi się zawsze przodem, z tą samą prędkością.
- W kręgu widać zdjęcie celu, zrobione raz: przy budzeniu albo po wczytaniu gry.

## Odrzucone opcje
- Obraz na żywo: wymaga rysowania świata dodatkowy raz w każdej klatce.
- Ręcznie ustawione miejsca: nie pasowałyby do wylosowanych światów.
- `Area3D` w otworze: szybki smok mógłby ją przeskoczyć, a sam dotyk brzegu już by przenosił.

## Konsekwencje
- Pora dnia i pogoda na zdjęciu są takie jak w chwili jego zrobienia.
- Nowa wyspa potrzebuje modelu, pliku w `resources/portals/` i wpisu w `PortalSites.STYLES`.
- Kto przenosi gracza inną drogą, nie uruchomi portalu, bo zbyt długi skok w jednym kroku się nie liczy.
- Pilnują tego `tests/test_portals.gd` i `tests/test_portal_flights.gd`.
