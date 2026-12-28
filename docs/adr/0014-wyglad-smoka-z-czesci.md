# ADR-0014: Wygląd smoka z wymiennych części i dwie moce z czterech

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Gracz ma wybrać smokowi budowę, skórę, kolory, wzór, rogi, grzbiet, ogon i moce. Możliwych połączeń jest zbyt wiele, żeby robić osobne modele i tekstury, a liczba trójkątów nie może wzrosnąć.

## Decyzja
- `DragonLook` to zasób z dziesięcioma wyborami. Każdy jest identyfikatorem ze słownika, więc zapis gry przechowuje same napisy, a nieznane pomija.
- `dragon.glb` ma jedną ciągłą skórę i osobne siatki rogów, grzbietów i ogonów na tym samym szkielecie ([ADR-0009](0009-ciagla-skora-na-szkielecie.md)). Gra pokazuje po jednej z każdego rodzaju. Najcięższy zestaw mieści się w dawnym limicie trójkątów.
- Kolory, wzory i rodzaj skóry liczy `dragon_skin.gdshader` z jednej szarej tekstury łusek. Drugi zestaw UV mówi, gdzie na ciele leży punkt.
- Budowa zmienia rozmiar, kształt kolizji i trochę lot: duży smok jest silniejszy i wolniejszy, a mały szybki i zwinny.
- Każdy smok ma dwie różne moce z czterech: ogień, iskry, trujący gaz i hipnozę.
- Trafiony gracz sam przechodzi skutek mocy: gaz spowalnia i na chwilę blokuje zianie, a hipnoza na 3,5 s zamienia lewo z prawem i potem przez 4 s nie działa ponownie.
- Pierwszy wybór jest za darmo. Kolejne zmiany to usługa u sprzedawcy, a smok musi stać blisko.
- Znicz zapala ogień smoka. Jeździec, którego smok nie zieje ogniem, zapala go ręcznie po wylądowaniu, żeby każdy mógł skończyć quest.

## Odrzucone opcje
- Osobny model albo tekstura dla każdego wyglądu: za dużo plików i pracy.
- Wszystkie cztery moce naraz: wybór przestałby mieć znaczenie.
- Hipnoza, która odbiera sterowanie: gracz przez chwilę tylko by patrzył.

## Konsekwencje
- Nowy kolor to jeden wpis w `DragonLook`. Nowe rogi, grzbiet lub ogon to siatka w `generate_dragon.py` i jeden wpis.
- Nowa moc to scena z klasą dziedziczącą po `DragonPower` oraz reakcje celów.
- Zapis sprzed kreatora nie zna wyglądu, więc gra raz pyta o niego za darmo.
- `tests/test_dragon_look.gd` pilnuje limitu trójkątów, widocznych części, zapisu i działania mocy.
