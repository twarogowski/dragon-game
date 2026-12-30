# Rejestr zadań

Statusy: Do zrobienia, W toku, W review, Zrobione, Porzucone. Numerów nie używamy ponownie.
Status „Zrobione” ustawiamy w PR, który kończy zadanie. Obowiązuje po scaleniu.

| ID | Zadanie | Etap | Zależy od | Status |
|---|---|---|---|---|
| T-001 | Zasady pracy, rejestry i roadmapa | 0 | – | Zrobione |
| T-002 | Wybór silnika, języka i rodzaju sandboxa (ADR-0002–0004) | 0 | – | Zrobione |
| T-003 | Zatwierdzony plan etapu 1 | 0 | T-002 | Zrobione |
| T-004 | Szkielet projektu Godota, sterowanie, testy bez okna | 0 | T-001, T-003 | Zrobione |
| T-005 | Eksport i sprawdzenie na Linuksie i Windowsie | 0 | T-004 | Zrobione |
| T-006 | Wyspa: teren, woda, drzewa, niebo | 1 | T-004 | Zrobione |
| T-007 | Jeździec: ruch, podnoszenie ryb i działanie jego cech | 1 | T-004 | Zrobione |
| T-008 | Smok: latanie, lądowanie, ogień | 1 | T-004 | Zrobione |
| T-009 | Oswajanie rybami (proste wsiadanie i zsiadanie gotowe w T-007) | 1 | T-007, T-008 | Zrobione |
| T-010 | System questów i quest „pięć pochodni”, z nagrodą w doświadczeniu | 1 | T-008 | Zrobione |
| T-011 | Rozwój: cechy, doświadczenie i poziomy jeźdźca oraz smoka | 1 | T-008 | Zrobione |
| T-012 | Podzielony ekran (podstawa gotowa w T-008) i złożenie całości | 1 | T-006, T-009, T-010, T-011 | Do zrobienia |
| T-013 | Tekstury świata i smoków oraz ich generator | 1 | – | Zrobione |
| T-014 | Wymienne moce smoków: ogień i iskry elektryczne | 1 | T-008 | Zrobione |
| T-015 | Niebo i pory dnia: gwiazdy, księżyc, meteory | 1 | T-006 | Zrobione |
| T-016 | Realistyczne morze: fale, przybój, piana i odbicie nieba | 1 | T-006, T-015 | Zrobione |
| T-017 | Wyspa wulkanu i lodowa wyspa, ocean między nimi, quest odkrywców | 1 | T-006, T-010 | Zrobione |
| T-018 | Mieszkańcy wysp: wyspiarze, wikingowie i ich wioski | 1 | T-017 | Zrobione |
| T-019 | Bogatsze wioski, zwierzęta, gejzery i nowe tekstury | 1 | T-018 | Zrobione |
| T-020 | Wojownicy wyspiarzy, rozmowy i dymki na ekranie | 1 | T-019 | Zrobione |
| T-021 | Rzeki, lawa, czarna plaża, rafa, jaskinia lodowa, wieloryby i różne domy | 1 | T-019 | Zrobione |
| T-022 | Przywoływanie smoka gwizdnięciem | 1 | T-009 | Zrobione |
| T-023 | Wilki, lisy, niedźwiedzie brunatne oraz orły, gęsi i małe ptaki | 1 | T-019 | Zrobione |
| T-024 | Różne gatunki drzew, krzaków i kwiatów w każdej strefie | 1 | T-006, T-017 | Zrobione |
| T-025 | Bardziej naturalne modele roślin, skał, zwierząt i domów w tym samym budżecie trójkątów | 1 | T-023, T-024 | Zrobione |
| T-026 | Seed świata: losowany teren wszystkich wysp z jednej liczby | 1 | T-017, T-024 | Zrobione |
| T-027 | Naturalniejsze tekstury terenu, roślin, zwierząt i ubrań | 1 | T-025, T-026 | Zrobione |
| T-028 | Jesienna wyspa, dżungla i bagna oraz strzałka do nieodkrytych wysp | 1 | T-026, T-027 | Zrobione |
| T-029 | Zmienna pogoda: chmury, deszcz, śnieg, mgła, burza i tęcza | 1 | T-015, T-028 | Zrobione |
| T-030 | Dźwięki: smoki, walka, zwierzęta, mieszkańcy i tło każdej wyspy | 1 | T-028, T-029 | Zrobione |
| T-031 | Magia, przedmioty, złote monety i handel | 1 | T-011, T-018, T-030 | Zrobione |
| T-032 | Zapis gry i menu pod klawiszem Esc | 1 | T-010, T-011, T-031 | Zrobione |
| T-033 | Minimapa, którą każdy gracz może schować | 1 | T-028, T-032 | Zrobione |
| T-034 | Smoki i postacie z jednej ciągłej skóry zamiast segmentów | 1 | T-008, T-031 | Zrobione |
| T-035 | Zwierzęta z jednej ciągłej skóry, zginane łapy, skrzydła i ogony | 1 | T-034 | Zrobione |
| T-036 | Elfy i krasnoludy: wioski, sklepy i wybór rasy dla każdego gracza | 1 | T-017, T-031, T-034 | Zrobione |
| T-037 | Obręcze ze światła: przezroczyste, z poświatą i bez cienia | 1 | T-010 | Zrobione |
| T-038 | Lochy, część 1: Zapomniana krypta, walka mieczem, szkielety i Kościany Król, gra dla jednego lub dwóch | 4 | T-031, T-036 | Zrobione |
| T-039 | Lochy, część 2: zagadki, pułapki, zadania dla dwóch, skrzynie i lepsza broń | 4 | T-038 | Zrobione |
| T-040 | Lochy, część 3: pięć kolejnych lochów, po jednym na wyspę | 4 | T-039 | Zrobione |
| T-041 | Dźwięki lochów: głosy potworów, kroki, mechanizmy i tło | 4 | T-030, T-040 | Zrobione |
| T-042 | Kreator smoka oraz moce: trujący gaz i hipnoza | 2 | T-031, T-034 | Zrobione |
| T-043 | Powietrzne miasto, część 1: platformy, mieszkańcy, sklep, lądowanie i smok ratownik | 4 | T-031, T-036 | Zrobione |
| T-044 | Powietrzne miasto, część 2: windy, zjazdy na linach i quest burmistrza | 4 | T-043 | Zrobione |
| T-045 | Portale między wyspami i miastem ([plan](../plans/2026-12-29-portale.review.md)) | 4 | T-043 | Zrobione |
| T-046 | Łódki wiosłowe i żaglowe, pomosty, wiatr i głęboka woda ([plan](../plans/2026-12-29-lodki.review.md)) | 4 | T-016, T-045 | Zrobione |
| T-047 | Przygody na morzu: łowienie, skrzynie, butelki i skarby | 4 | T-046 | Zrobione |
| T-048 | Duże statki i piraci: rejsy, pokład, załogi i armaty ([plan](../plans/2026-12-29-statki.review.md)) | 4 | T-046 | Zrobione |
| T-049 | Latające łódki z balonem i działkiem ([plan](../plans/2026-12-29-latajace-lodki.review.md)) | 4 | T-043, T-046 | Zrobione |
| T-050 | Podniebne wyspy z dzikimi smokami i ruinami obcej cywilizacji: najpierw pierwsza, potem druga ([plan](../plans/2026-12-29-podniebne-wyspy.review.md)) | 4 | T-008, T-049 | Zrobione |
| T-051 | Płynność w powietrznym mieście: co najmniej 50 FPS na dwóch widokach | 4 | T-044 | Zrobione |
