# ADR-0012: Zamki, klucze i zagadki na drzewie komnat

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Loch z [ADR-0011](0011-lochy-z-gotowych-komnat.md) układa się losowo. Dochodzą kraty, wrota na klucz, zagadki i ukryta komnata, a gracze nie mogą utknąć w żadnym układzie. Zadania dla dwóch wolno losować tylko wtedy, gdy gra dwóch graczy.

## Decyzja
- Komnaty tworzą drzewo. `DungeonPlan` zapisuje zamek na wejściu do komnaty, a to, co go otwiera, umieszcza zawsze poza zamkniętą gałęzią. Zagadka zamyka dalsze przejścia z własnej komnaty.
- Kolejność losowania: droga, odnogi, ukryta komnata, zagadki, klucz, dźwignia, skrzynie. Wrota strażnika zawsze są na klucz, a klucz leży w bocznej odnodze.
- Plan zna liczbę graczy. Komnaty dla dwóch mają osobną listę w `DungeonKind`, więc w pojedynkę nie ma skąd ich wylosować.
- `DungeonFitter` rozstawia kraty, dźwignię i skrzynie w miejscach `LootSpot`, które ustawia autor komnaty.
- Skarb ze skrzyni dostaje każdy gracz, a klucz jest wspólny.
- Miecz to zwykły przedmiot (`Item`) z miejscem `SWORD`, dlatego plecak i zapis gry obsługują go bez zmian.

## Odrzucone opcje
- Losowanie zamków bez reguł i odrzucanie układów, których nie da się przejść: trudniej pokazać, że reguła jest dobra, a błąd wychodzi dopiero w grze.
- Osobne skarby dla każdego gracza: kto pierwszy, ten lepszy, a to psuje wspólną zabawę.

## Konsekwencje
- `tests/test_dungeon.gd` przechodzi 600 układów tak jak gracze i sprawdza, że każdą komnatę da się odwiedzić.
- Zwykła komnata musi mieć dwa miejsca `LootSpot`, a ukryta jedno.
- Pętle w układzie wymagałyby nowej reguły dla zamków.
