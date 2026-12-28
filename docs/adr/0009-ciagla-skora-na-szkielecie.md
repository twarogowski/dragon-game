# ADR-0009: Postacie, smoki i zwierzęta jako ciągła skóra na szkielecie

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Postacie i smoki składały się z osobnych, sztywnych brył obracanych w stawach. Między bryłami było widać szwy, więc wyglądały jak zabawki z klocków. Liczba trójkątów nie może wzrosnąć.

## Decyzja
- Model to jedna siatka przypięta do szkieletu (`Skeleton3D`). Przy stawie wierzchołek należy do dwóch kości naraz, więc skóra się zgina, a nie rozsuwa.
- Kształt nadal powstaje z kodu, bez zewnętrznych modeli. `tools/models/skin.py` łączy miękko bryły opisane polem odległości, robi z nich siatkę i upraszcza ją do podanej liczby trójkątów.
- Normalne liczymy z dokładnego kształtu, a nie z uproszczonej siatki, więc model wygląda gładko mimo małej liczby trójkątów.
- Ubrania są osobnymi warstwami tej samej siatki. Rzeczy do noszenia gra przyczepia do kości.
- Kości mają osie modelu. Ruch nadal liczy kod (`RiderModel`, `DragonModel`) przez klasę `ModelRig`.

## Odrzucone opcje
- Lepsze kształty osobnych brył: szwy w stawach by zostały.
- Gotowe modele z internetu: licencje i niespójny styl, a zmiana wyglądu wymagałaby ręcznej pracy.
- Animacje nagrane w Blenderze: ruch zależy od prędkości, skrętu i gestów, więc prościej liczyć go w grze.

## Konsekwencje
- Nowa postać lub nowe zwierzę to nowy opis kształtu w `generate_rider.py` albo `generate_animals.py`, nie ręczne modelowanie.
- `tests/test_models.gd` pilnuje, żeby liczba trójkątów nie przekroczyła dawnej.
- Zwierzęta mają wspólne nazwy kości (`Head`, `Limb1`–`Limb4`, `Tip1`–`Tip4`, `Tail`), więc jeden kod porusza wszystkimi gatunkami.
- Ryba do zbierania to jedna siatka bez kości, bo gra porusza nią tylko w całości.
