# ADR-0018: Duże statki jako ruchome ciała i kapitan piratów osobno

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Między wyspami mają pływać duże statki z załogą. Gracz chodzi po pokładzie, a piraci gonią i strzelają. Wyspy leżą w każdym świecie inaczej, a gra ma działać płynnie w dwóch widokach.

## Decyzja
- Statek to `AnimatableBody3D`, jak powietrzne miasto. Kołysze się w całości, razem z pokładem. Zderzenia bierze z osobnej, niewidocznej siatki w pliku modelu.
- Trasy wyznacza A* na siatce pól po 20 metrów (`SeaChart`), policzonej z głębokości morza. Omijają wyspy, pomosty i kry w każdym świecie.
- Rodzaj statku to zasób `ShipKind`: model, trasa, załoga i ich słowa. Nowy statek to nowy plik i wpis w `Fleet.KINDS`. Kolejności tej listy nie zmieniamy, bo korzysta z niej zapis gry.
- Walką kieruje osobny węzeł `Raid`. Zwykły statek go nie ma i o piratach nic nie wie.
- Kula ma cel ustalony przed strzałem, a miejsce uderzenia widać na wodzie przez 2,6 sekundy. Trafienie liczymy z odległości, bez fizyki pocisku.
- Dalej niż 320 metrów od graczy statek tylko płynie: bez fal, załogi i dźwięków. Załoga ma w cieniu proste bryły, a od 6 metrów uproszczoną siatkę.
- Zapis pamięta miejsce statków i gracza na pokładzie. Pogoni nie zapisujemy.

## Odrzucone opcje
- Trasy ułożone ręcznie: nie działałyby w wylosowanych światach.
- Kula jako ciało fizyczne: trudniej przewidzieć, gdzie spadnie, więc ostrzeżenie mogłoby kłamać.
- Zatapianie łódek: gracz zostawałby sam na środku morza.

## Konsekwencje
- Statek zajmuje do 6100 trójkątów, pilnuje tego test.
- Zasady pogoni są stałymi na początku `scripts/sea/raid.gd`.
- Pilnują tego `tests/test_ships.gd` i `tests/test_pirates.gd`.
