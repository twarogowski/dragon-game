# ADR-0001: Praca przez PR-y, rejestry w repozytorium

- Status: Przyjęta
- Data: 2026-12-26

## Kontekst
Potrzebujemy historii zmian, decyzji i zadań, która nie rozjedzie się z kodem.

## Decyzja
Pracujemy na branchach i PR-ach do `main`. Changelog, ADR-y, zadania i roadmapę trzymamy jako Markdown w repozytorium i aktualizujemy w tym samym PR co zmianę.

## Odrzucone opcje
- GitHub Issues i Projects: wygodniejsza tablica, ale drugi system bez wspólnej historii z kodem.

## Konsekwencje
- PR pokazuje komplet: zmianę, jej powód i status zadania.
- Równoległe PR-y mogą powodować konflikty w plikach rejestrów.
