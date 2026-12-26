# ADR-0003: Język GDScript z typowaniem statycznym

- Status: Przyjęta
- Data: 2026-12-26
- Zależy od: [ADR-0002](0002-silnik-godot.md)

## Kontekst
Kod mają czytać i zmieniać także osoby początkujące, a efekt zmiany ma być widoczny szybko.

## Decyzja
Piszemy w GDScript i typujemy zmienne, parametry oraz wartości zwracane. Zmierzone wąskie gardła możemy przenieść do C++ (GDExtension).

## Odrzucone opcje
- C#: mocniejsze typy i IDE, ale wymaga .NET SDK i kompilacji oraz ma wyższy próg wejścia.

## Konsekwencje
- Prosta składnia i krótka pętla zmian.
- Słabsze wsparcie refaktoringu, więc logikę gry pokrywamy testami uruchamianymi bez okna.
