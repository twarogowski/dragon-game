# ADR-0011: Lochy układane losowo z gotowych komnat

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Do gry dochodzą lochy, które jeźdźcy zwiedzają pieszo. Mają zaskakiwać za każdym razem, a zarazem dawać się projektować ręcznie. Cały świat jest jedną sceną wspólną dla dwóch widoków, a komputer testowy ma słabą kartę graficzną.

## Decyzja
- Komnata to scena w `scenes/rooms/` z wielkością, przedmiotami i potworami. Mury, przejścia, korytarze i pochodnie dobudowuje kod (`DungeonShell`, `DungeonRoom`).
- `DungeonPlan` układa komnaty na kratce: droga od wejścia do strażnika i boczne odnogi. To samo ziarno daje ten sam układ, a do strażnika prowadzi zawsze jedna droga.
- Loch opisuje plik `DungeonKind`, a potwora `MonsterKind`. Potwory mają kości jeźdźców, więc rusza nimi `RiderModel`.
- Do lochu wchodzą razem wszyscy, którzy grają. Dzięki temu na czas zwiedzania można zgasić wspólne słońce.
- Loch powstaje wysoko nad wyspami, poza zasięgiem smoków, i znika po wyjściu. Pod wyspami nie może leżeć, bo dno morza wypycha stamtąd wszystko w górę.
- Serca, miecz i pochodnia (`Fighter`) działają tylko w lochu. Zapis zrobiony w środku ustawia graczy przed bramą.

## Odrzucone opcje
- Lochy ułożone w całości ręcznie: po pierwszym przejściu niczym nie zaskakują.
- Komnaty wymyślane w całości przez program: więcej układów, ale mniej ciekawych miejsc.
- Osobna scena z ekranem ładowania: trzeba by przenosić graczy, ekrany i zapis między scenami.
- Wchodzenie osobno: jeden gracz widziałby słońce, a drugi mrok w tym samym świecie.

## Konsekwencje
- Nowa komnata to nowa scena dopisana do pliku lochu. `tests/test_dungeon.gd` sprawdza, czy nie zasłania przejść.
- Mury nie mają mapy normalnych: razem ze światłami pochodni zostawiała czarne dziury na Intel UHD 630.
- Nowe tekstury trzeba importować z mipmapami, inaczej migoczą w ruchu.
