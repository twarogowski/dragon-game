# ADR-0005: Rozwój postaci opisany danymi, wspólny dla jeźdźca i smoka

- Status: Proponowana
- Data: 2026-12-27

## Kontekst
Jeździec i smok mają cechy, doświadczenie i poziomy. Później dojdą rasy i typy smoków, więc nowa postać nie powinna wymagać nowego kodu.

## Decyzja
- Cechy opisuje plik `CharacterSheet` (`.tres`), a stan gracza przechowuje klasa `Growth`, ta sama dla jeźdźca i smoka.
- Każda cecha zaczyna od 3 i rośnie do 10. Poziom daje 2 punkty, które gracz rozdaje sam. Maksymalny poziom to 10.
- Punkt cechy daje procentową premię liczoną zawsze od wartości bazowych, więc premie się nie nakładają.
- Jeździec i smok rozwijają się osobno, ale doświadczenie dostają razem.

## Odrzucone opcje
- Cechy rosnące same z poziomem: prostsze, ale gracz niczego nie wybiera.
- Osobne systemy dla jeźdźca i smoka: podwójny kod i testy.

## Konsekwencje
- Nowa rasa lub typ smoka to nowy plik z cechami, ale nowy rodzaj cechy wymaga dopisania w kodzie, co ona robi.
- Plan etapu 1 zakładał trzy poziomy. Ta decyzja zmienia limit na dziesięć.
- Do czasu zapisu gry (etap 2) postęp znika po jej zamknięciu.
