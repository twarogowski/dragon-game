# Podniebne wyspy: plan zatwierdzony 2026-12-29

## Podsumowanie
Wysoko nad morzem wiszą dwie skalne wyspy, na których żyją dzikie smoki i stoją ruiny obcej cywilizacji. Najpierw powstaje i zostaje dopracowana pierwsza, z kwitnącymi wiśniami. Druga, ze świecącymi grzybami i kryształami, korzysta z tych samych części.

**Ustalone:** dzikiego smoka można oswoić i zamienić na swojego. W ruinach są zagadka z nagrodą, tajemnicze napisy i kamienni strażnicy. Wyspy wiszą w miejscu. Dolatuje się smokiem albo latającą łódką.
**Moje założenia:** część „Decyzje, które możesz zmienić”.

## Jak wygląda pierwsza wyspa
- Płaska z wierzchu bryła skał o średnicy około 130 metrów, od spodu zwężona w poszarpany stożek ze zwisającymi korzeniami. Obok wisi kilka małych skał.
- Różowe wiśnie, miękka trawa, opadające płatki, staw i wodospad, który spada z krawędzi i rozwiewa się w chmurę.
- Trzy części: łąka do lądowania, gniazda smoków na skałach i ruiny na wzniesieniu.

## Dzikie smoki
1. Na wyspie żyją cztery smoki o różnych kolorach, budowie i mocach. Latają w kółko, śpią, piją ze stawu i siadają na skałach.
2. Oswaja się je tak jak pierwszego smoka: trzema rybami i bez biegania w pobliżu. Spłoszony odlatuje i po chwili wraca.
3. Na oswojonego można wsiąść. Wtedy staje się smokiem gracza i słucha gwizdania, a poprzedni zostaje na wyspie.
4. Do poprzedniego smoka można wrócić bez karmienia. Żaden nie znika, a zapis gry pamięta, który jest czyj.
5. Poziom i cechy smoka należą do gracza, więc po zamianie nic nie przepada.

## Ruiny obcej cywilizacji
- **Wygląd:** wysokie łuki, kręgi i iglice z gładkiego, ciemnego kamienia, z liniami, które świecą. Nie przypominają budowli żadnego ludu w grze.
- **Zagadka:** cztery kryształy trzeba zapalić w kolejności, którą podpowiadają rysunki na kamieniach. Otwiera się wtedy skarbiec z monetami i rzeczą, której nie ma w sklepach.
- **Napisy:** sześć tablic z obcym pismem i obrazkami na każdej wyspie. Każda odsłania kawałek opowieści, a komplet daje doświadczenie.
- **Kamienni strażnicy:** dwa posągi budzą się, gdy ktoś zapali pierwszy kryształ. Walczy się pieszo, tak jak w lochach. Przegrany gracz budzi się na łące i nic nie traci.

## Druga wyspa
Wielkie świecące grzyby, kryształy i fioletowa trawa, najładniejsze nocą. Ma cztery inne smoki, inną zagadkę i dalszy ciąg opowieści z tablic.

## Co zbudujemy
| Część | Co robi | Rozmiar |
|---|---|---|
| Wyspa | Skała, trawa, wiśnie, wodospad, kolizje, lżejsza wersja z daleka | L |
| Dzikie smoki | Zachowanie, oswajanie, zamiana, zapis | L |
| Ruiny | Modele, zagadka, tablice, skarbiec | L |
| Strażnicy | Walka na otwartym świecie, a nie tylko w lochu | M |
| Reszta gry | Mapka, podpowiedzi, dźwięki CC0, testy, FPS | M |
| Druga wyspa | Nowe rośliny, smoki, zagadka i opowieść | M |

## Jak będzie powstawać
```mermaid
flowchart LR
  A["Wyspa i rośliny"] --> B["Pokaz w grze"]
  B --> C["Dzikie smoki"]
  C --> D["Ruiny i strażnicy"]
  D --> E["Testy i PR"]
  E --> F["Druga wyspa, osobny PR"]
```

## Decyzje, które możesz zmienić
- **Zadania dla dwóch:** zagadka działa tak samo dla jednego i dwóch graczy (domyślnie) | przy dwóch graczach dochodzi część, w której trzeba współpracować.
- **Portal na wyspie:** nie ma, trzeba dolecieć (domyślnie) | budzi się po pierwszej wizycie.
- **Spadnięcie z wyspy:** łapie smok, a bez smoka wiatr odnosi na łąkę, jak w powietrznym mieście (domyślnie) | gracz spada do morza.
- **Smoki dwóch graczy:** każdy oswaja własnego, a smoka zajętego przez drugiego gracza nie można zabrać (domyślnie) | smoki są wspólne.

## Ryzyka
- **Szybkość gry:** każdy smok to ruchoma postać, więc cztery naraz mogą spowolnić dwa widoki. Dalekie będą uproszczone, a FPS zmierzę po pierwszym etapie.
- **Zamiana smoka** dotyka zapisu, mapki, gwizdania i ratowania. Dzisiejsza gra zakłada, że każdy gracz ma jednego smoka na stałe.
- **Kamera i cienie pod wyspą:** nad morzem powstanie duży cień. Sprawdzę, czy nie psuje widoku.
