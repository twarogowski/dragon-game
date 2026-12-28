# ADR-0006: Dźwięki z gotowych nagrań na licencji CC0

- Status: Przyjęta
- Data: 2026-12-28

## Kontekst
Gra nie miała żadnych dźwięków. Dotąd wszystkie zasoby powstawały z naszych skryptów, a prawdziwych odgłosów zwierząt, morza czy ognia nie da się tak łatwo wytworzyć. Repozytorium jest publiczne, więc każdy plik musi mieć jasną licencję.

## Decyzja
- Używamy gotowych nagrań, wyłącznie na licencji CC0. Inna licencja wymaga osobnej zgody.
- Nagrania bierzemy ze zbioru FSD50K, który zespół Freesound udostępnia do pobrania na Zenodo, razem z licencją każdego pliku.
- Przygotowuje je skrypt `tools/sounds/prepare_sounds.py`. Sprawdza licencję i zapisuje autorów w `assets/sounds/README.md`.
- Obaj gracze słyszą te same głośniki, więc każdy dźwięk jest tak głośny, jak słyszy go gracz, który ma do niego bliżej.

## Odrzucone opcje
- Dźwięki tworzone skryptem: bez licencji, ale brzmią sztucznie.
- Nagrania CC BY: większy wybór, ale trzeba podpisywać autorów w grze.
- Automatyczne pobieranie wprost z Freesound: `robots.txt` tego serwisu na to nie pozwala.

## Konsekwencje
- CC0 nie wymaga podpisu, ale i tak zapisujemy autorów, żeby dało się sprawdzić źródło.
- Zbiór kończy się na nagraniach sprzed 2020 roku i nie ma w nim wszystkiego. Braki można uzupełnić własnymi nagraniami.
