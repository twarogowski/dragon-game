# ADR-0002: Silnik Godot 4.8

- Status: Przyjęta
- Data: 2026-12-26

## Kontekst
Gra przygodowa 3D z lataniem i podzielonym ekranem ma działać na Linuksie i Windowsie, także na słabszych kartach graficznych. Zależy nam na wizualnym edytorze świata i plikach tekstowych wygodnych dla Gita i narzędzi AI.

## Decyzja
Używamy stabilnego Godota 4.8. Zaczynamy od renderera Compatibility, który według [dokumentacji](https://github.com/godotengine/godot-docs/blob/master/tutorials/rendering/renderers.rst) obsługuje najszerszy zakres sprzętu. Zmianę na Forward+ rozważymy po pomiarach.

## Odrzucone opcje
To ocena zespołu, a nie wynik testów porównawczych.
- Three.js: renderuje, ale fizykę i edytor trzeba dobierać osobno.
- Babylon.js: bliżej silnika, ale bez porównywalnego edytora świata.
- Unity: zamknięta licencja i cięższe narzędzia.
- Unreal: za duże wymagania i próg wejścia.
- Godot 4.9: w dniu decyzji tylko wersja testowa.

## Konsekwencje
- Obie wersje eksportujemy z jednego projektu, ale każdą sprawdzamy na jej systemie.
- Nową wersję silnika sprawdzamy na osobnym branchu.
