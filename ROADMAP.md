# Roadmapa

Filary gry: otwarty świat, sandbox, przygody, questy, latanie na smokach, rozwój postaci i smoka.

## Świat gry
Założenia przyjęte 2026-12-27:

- **Strefy klimatyczne:** różne krainy, każda z własnym wyglądem i pogodą.
- **Latające wyspy:** siedliska dzikich smoków, z ruinami obcej cywilizacji: Wyspa Kwitnących Wiśni i Wyspa Świecących Grzybów. [Plan](docs/plans/2026-12-29-podniebne-wyspy.review.md), gotowe.
- **Więcej wysp:** jest ich sześć: startowa, wulkaniczna, lodowa, jesienna, dżungla i bagienna. Kolejne mogą leżeć dalej. Kształt każdej można wylosować z seeda.
- **Rasy:** ludzie, elfy i krasnoludy. Różnią się wyglądem i małą premią, a żadna nie jest wyraźnie lepsza. Elfy mieszkają w dżungli, krasnoludy na Jesiennej Wyspie.
- **Magia:** czarodzieje i czary. Czarować może każdy jeździec, który nauczy się tego od czarodzieja.
- **Lochy:** po jednym na każdej z sześciu wysp, zwiedzane pieszo: walka, zagadki, pułapki, skarby i strażnik. Komnaty projektujemy ręcznie, a gra układa je za każdym razem inaczej. Zadania dla dwóch pojawiają się tylko, gdy gra dwóch graczy. [Plan](docs/plans/2026-12-28-lochy.review.md).
- **Powietrzne miasto:** Podniebna Przystań pod balonami krąży między wyspami. Mieszkają w niej podniebni żeglarze. Wożą po nim kosze i zjazdy na linach, a burmistrz ma własny quest. [Plan](docs/plans/2026-12-28-powietrzne-miasto.review.md), gotowe.
- **Portale:** kręgi z runami na każdej wyspie i w mieście, także dla lecących smoków. [Plan](docs/plans/2026-12-29-portale.review.md), gotowe.
- **Łódki:** wiosłówki i żaglówki przy pomostach, wiatr, fale i głęboka woda. [Plan](docs/plans/2026-12-29-lodki.review.md), gotowe razem z przygodami: łowieniem, skrzyniami, butelkami z mapą i skarbami.
- **Duże statki i piraci:** pięć statków z załogami krąży między wyspami, a piracki goni graczy i strzela. [Plan](docs/plans/2026-12-29-statki.review.md), gotowe.
- **Latające łódki:** cztery łódki pod balonem cumują przy powietrznym mieście i latają po całym świecie, a na dziobie mają działko. [Plan](docs/plans/2026-12-29-latajace-lodki.review.md), gotowe.
- **Dzikie zwierzęta.** Na razie nie da się ich oswajać, oswajamy tylko smoki.
- **Waluta:** na razie jedna, złote monety, ważna na wszystkich wyspach. Inne waluty mogą dojść później.

### Smoki
Smoki są różnych typów. Typ wyznacza główną moc:

| Moc | Działanie |
|---|---|
| Ogień | zieje płomieniem |
| Elektryczność | strzela z paszczy iskrami |
| Trujący gaz | wydmuchuje chmurę trucizny |
| Hipnoza | hipnotyzuje ofiary |
| Przywoływanie żywiołów | wzywa burzę, falę, trzęsienie ziemi, tornado lub pożar |

Każdego smoka można dostosować:

- **Budowa ciała** oraz rogi, grzbiet, ogon i wzór na skórze.
- **Skóra:** łuski, pióra albo gładkie ciało.
- **Kolory.**
- **Moce:** każdy smok ma dwie, a gracz przełącza je w locie. Do wyboru są cztery pierwsze, przywoływanie żywiołów dojdzie później.

Pierwszy wybór jest za darmo, a kolejne zmiany kosztują monety u sprzedawcy. Budowa ciała trochę wpływa na lot: duży smok jest silniejszy, ale wolniejszy, a mały szybki i zwinny.

Mocy można używać także na drugim graczu.

## Etapy

Etapy nie mają dat. Kolejność etapów 2–5 potwierdzamy po zagraniu w poprzedni. Statusy prac są w [rejestrze zadań](docs/tasks/README.md).

| Etap | Co dochodzi | Gotowe, gdy |
|---|---|---|
| 0. Fundamenty | zasady, decyzje techniczne, szkielet projektu | pusta scena uruchamia się na Linuksie i Windowsie |
| 1. Pierwszy lot (`0.1.0`) | wyspa, oswajanie, latanie, pierwszy quest, cechy i poziomy jeźdźca oraz smoka | dwie osoby kończą quest na podzielonym ekranie |
| 2. Przygoda | postacie z questami, wybór rasy, kreator smoka (budowa, skóra, kolory), moce: elektryczność i trujący gaz, pierwsza waluta, zapis gry, drzewko umiejętności | do ustalenia |
| 3. Sandbox | surowce, wytwarzanie, budowanie, dzikie zwierzęta, handel i kolejne waluty | do ustalenia |
| 4. Wielki świat | strefy klimatyczne, latające wyspy z dzikimi smokami, sekrety, przeciwnicy, moc hipnozy | do ustalenia |
| 5. Magia | czarodzieje, czary, magiczne questy, przywoływanie żywiołów przez smoki | do ustalenia |

**Teraz: etap 0.** Szczegóły etapu 1: [plan](docs/plans/2026-12-26-smocza-wyspa.review.md).

Część założeń z etapów 3 i 4 powstała wcześniej, już w etapie 1: dwie strefy klimatyczne (tropiki i lód), ich mieszkańcy oraz dzikie zwierzęta. To samo dotyczy wyboru rasy, kreatora smoka, trującego gazu, pierwszej waluty i zapisu gry (etap 2), handlu (etap 3), hipnozy i lochów z przeciwnikami (etap 4) oraz pierwszych czarów (etap 5).

## Co uwzględniamy już teraz
Żeby późniejsze etapy nie wymagały przebudowy:

- **Jeździec (T-007):** wygląd, wzrost i cechy w osobnym pliku ustawień, tak jak skórki smoków. Nowa rasa to nowy plik.
- **Wyspa (T-006):** kolory, roślinność, niebo i światło w ustawieniach strefy, a nie na stałe w scenie.
- **Smok (T-008):** osobno lot i osobno sterowanie gracza, zanim pojawią się dzikie smoki, którymi kieruje komputer.
- **Moce smoków (T-008, T-010):** ogień jest jedną z wymiennych mocy, a nie częścią smoka na stałe. Cel sam decyduje, jak reaguje na daną moc, na przykład pochodnia tylko na ogień.
- **Wygląd smoka:** typ, moc, skóra i budowa ciała są od siebie niezależne, żeby dało się je dowolnie łączyć.

## Do ustalenia
- Czy oprócz złotych monet potrzebne są inne waluty?
- Czy dodać do menu wyłącznik mocy działających na drugiego gracza? Dziś jest tylko w ustawieniach sceny głównej (`powers_hit_players`).

## Pomysły
Pomysły na później zbiera [rejestr pomysłów](docs/ideas/README.md). Do gry dokładamy po jednym.
