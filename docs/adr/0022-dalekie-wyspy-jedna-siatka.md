# ADR-0022: Daleka wyspa to jedna siatka lądu i jedna morza

- Status: Przyjęta
- Data: 2026-12-30

## Kontekst
Z podniebnych wysp widać kilka zwykłych wysp naraz. Każda, nawet kilometr dalej, rysowała ląd i morze z ponad stu osobnych kawałków w pełnej dokładności. Obciążało to głównie procesor, który zleca rysowanie.

## Decyzja
- Gdy środek wyspy jest dalej niż 650 m (`Island.FAR`), rysuje się jedna siatka lądu o czterokrotnie rzadszych oczkach i jedna siatka morza.
- Przełącza je silnik: kawałki wskazują daleką siatkę w `visibility_parent`, więc każdy widok na podzielonym ekranie wybiera wersję sam.
- Podniebne wyspy stawiamy z dala od zwykłych, bo domy i rośliny są widoczne do około 400 m.

## Odrzucone opcje
- Rzadsza siatka dla każdego kawałka osobno: trójkątów było o 40% mniej, ale FPS się nie zmienił, bo zleceń rysowania zostało tyle samo.
- Mniej roślin na podniebnej wyspie: to nie one były problemem.

## Konsekwencje
- W teście z dwoma widokami w tym samym miejscu FPS wzrósł z około 33 do 45. Pomiar na jednym komputerze, mocno nagrzanym.
- Szczyty gór z daleka są trochę gładsze.
- Pilnuje tego `tests/test_far_islands.gd`.
