# ADR-0015: Powietrzne miasto jako jedno ruchome ciało

- Status: Przyjęta
- Data: 2026-12-29

## Kontekst
Między wyspami ma krążyć drewniane miasto z mieszkańcami, sklepem i miejscem dla smoków. Gracze chodzą po nim, skaczą i lądują, gdy ono płynie. Dotąd wysokość podłogi znała tylko wyspa.

## Decyzja
- `SkyCity` to jedno `AnimatableBody3D`. Wszystkie kolizje platform, schodów i domów są jego dziećmi, bo tylko wtedy silnik wiezie stojących. Miasto płynie z prędkością 4 m/s, nie obraca się i staje na dwie minuty przy każdej wyspie.
- `SkyLayout` opisuje platformy i przejścia liczbami. Z tego samego opisu powstają siatka, kolizje, drogi mieszkańców i wysokość podłogi. Platformy nie wiszą jedna nad drugą, więc każde miejsce na mapie ma jedną wysokość.
- Ruch podłogi po skoku dolicza jeździec, dzięki czemu miasto nie ucieka mu spod nóg.
- Smok przywołany do miasta ląduje tylko na pomostach, z dala od balonów i lin. Leci w układzie odniesienia miasta.
- `SkyRescue` pilnuje gości miasta. Spadającego łapie jego oswojony smok, a gdy to niemożliwe, wiatr odnosi go na ostatnie bezpieczne miejsce.
- Zapis przechowuje położenie miasta na trasie. Miejsce gracza i smoka na mieście liczy się od środka rynku.
- Kamera pieszego pyta o wysokość podłogi miasta albo wyspy i unosi się, gdy schody lub stok zasłaniają postać.
- Każda platforma ma własną teksturę desek. Znaki maluje `deck_mark.gdshader` w `fragment()`: druga warstwa UV w `StandardMaterial3D` powodowała znikanie desek na testowym komputerze.

## Odrzucone opcje
- Osobne ciało dla każdej platformy: trzeba by je synchronizować, a na łączeniach gracz mógłby spaść.
- Nieruchome miasto i ruszający się świat: nie działa przy dwóch graczach w różnych miejscach.
- Smok lądujący obok gracza na dowolnej platformie: zahaczał o balony i domy.

## Konsekwencje
- Nowa platforma to wpis w `SkyLayout`, a sprzęt to wpis w `SkyFurniture`.
- Kod, który pyta o ziemię pod graczem, musi pamiętać o mieście: `SkyCity.of()` i `carries()`.
- Miasto nie może mieć platform jedna nad drugą, dopóki wysokość podłogi zależy tylko od miejsca na mapie.
- Pilnują tego `tests/test_sky_city.gd`, `tests/test_sky_dragon.gd` i `tests/test_camera.gd`.
