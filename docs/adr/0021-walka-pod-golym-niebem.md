# ADR-0021: Walka pod gołym niebem tymi samymi częściami co w lochu

- Status: Przyjęta
- Data: 2026-12-30

## Kontekst
W ruinach na podniebnej wyspie gracz walczy z kamiennymi strażnikami. Miecz, serca i potwory działały dotąd tylko w lochu, a pole `Fighter.active` znaczyło jednocześnie „walczy” i „jest pod ziemią”.

## Decyzja
- `Fighter.active` znaczy teraz tylko „walczy”. Pod ziemią jest ten, dla kogo `is_underground()` zwraca prawdę. Pyta o to wszystko, co dotyczy miejsca: kamera, pogoda, dźwięki, mapka, portale, ratowanie i zapis.
- Walka w ruinach zaczyna się, gdy ktoś zapali pierwszy dobry kryształ. Bierze w niej udział każdy, kto jest blisko i pieszo. Kto wsiądzie na smoka, odejdzie albo spadnie, ten ją kończy.
- Strażnicy to zwykłe potwory (`Monster`). Śpiąc, nie są w grupie „monster”, więc posągu nie da się zranić.
- Przegrany budzi się na łące, a strażnicy wracają na miejsca i zdrowieją. Przy dwóch graczach kolega ma 12 sekund, żeby pomóc wstać.
- Ruiny opisuje zasób `RuinsStyle` w pliku wyspy: opowieść, strażnik i skarb.

## Odrzucone opcje
- Walka włączona wszędzie: klawisz ciosu to ten sam klawisz co gwizdanie na smoka.
- Osobny system walki na powierzchni: dwa zestawy tych samych zasad.

## Konsekwencje
- Nowy kod, który pyta o loch, ma używać `is_underground()`, a nie `active`.
- Kolejność kryształów losuje się przy każdym uruchomieniu gry, dopóki zagadka nie jest rozwiązana.
- Pilnuje tego `tests/test_ruins.gd`.
