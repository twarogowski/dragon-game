# ADR-0013: Jeden zestaw komnat w wielu lochach

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Lochów jest sześć. Każdy potrzebuje kilkunastu komnat: zwykłych, z zagadką, dla dwóch, ukrytej i strażnika ([ADR-0011](0011-lochy-z-gotowych-komnat.md), [ADR-0012](0012-zamki-w-lochu-na-drzewie-komnat.md)). Osobny komplet dla każdego lochu to około 80 scen, które trzeba by osobno sprawdzać i poprawiać.

## Decyzja
- Komnaty krypty są wspólnym zestawem. `DungeonKind` ma słowniki `props` i `monsters`, które mówią, na co zamienić każdy przedmiot i każdego potwora. `DungeonRoom.dress()` robi to przed dodaniem komnaty do świata.
- Zamiennik mieści się w pudełku kolizji oryginału, dlatego przejścia i miejsca na skarby zostają wolne.
- Loch ustala też tekstury, kolory, światło, dno dołów oraz to, czy z płyt wysuwają się kolce, czy bucha ogień albo gaz.
- Każdy nowy loch ma jedną własną komnatę (`own_room`), która trafia się przy każdym wejściu dokładnie raz.
- Sztuczki potworów (strzał, mróz, ogień, rozpad, kopanie) to pola `MonsterKind`, a nie osobne klasy.

## Odrzucone opcje
- Osobny komplet komnat dla każdego lochu: najwięcej różnorodności, ale kilka razy więcej pracy i sprawdzania.
- Te same komnaty tylko z innym kolorem: lochy różniłyby się za mało.

## Konsekwencje
- Nowy loch to plik w `resources/dungeons/`, sześć modeli wystroju, brama, potwory i jedna komnata.
- Poprawka wspólnej komnaty działa od razu we wszystkich lochach.
- Układ ścian i przedmiotów w komnatach wspólnych jest wszędzie taki sam. Gdy zacznie się nudzić, trzeba dodać własne komnaty.
- `tests/test_dungeon_kinds.gd` sprawdza, że żaden loch nie pokazuje rzeczy ani potworów z krypty.
