# Smocza Wyspa (nazwa robocza): plan pierwszej wersji

## Podsumowanie
Budujemy grę 3D na Linuksa i Windowsa dla dwóch graczy na jednym, podzielonym ekranie. Każdy gracz jest jeźdźcem: chodzi po wyspie, oswaja smoka, wsiada na niego, lata i zieje ogniem. Pierwsza wersja jest mała, ale da się w nią zagrać od początku do końca. Kolejne pomysły dokładamy pojedynczo.

## Założenia całej gry
Sześć filarów: otwarty świat, sandbox, przygody, questy, latanie na smokach oraz rozwój postaci i smoka. Dochodzimy do nich etapami, a po każdym da się zagrać:

| Etap | Co dochodzi |
|---|---|
| 1. Pierwszy lot (ten plan) | jedna wyspa do swobodnego zwiedzania, oswajanie, latanie, pierwszy quest, proste poziomy jeźdźca i smoka |
| 2. Przygoda | postacie zlecające questy, więcej questów, zapis gry, drzewko umiejętności |
| 3. Sandbox | zbieranie surowców, wytwarzanie i budowanie |
| 4. Wielki świat | kolejne wyspy bez ekranów ładowania, sekrety, przeciwnicy |

Kolejność etapów 2–4 ustalamy po zagraniu w poprzedni.

## Co dostaniecie w etapie 1
- Swobodę: wyspę zwiedzacie, jak chcecie, a quest można zrobić w dowolnym momencie.
- Rozwój: jeździec i smok zdobywają doświadczenie i mają po trzy poziomy; wyższy poziom daje na przykład szybszy lot i mocniejszy ogień.
- Jedną wyspę: góry, plaża, las i woda dookoła.
- Dwóch jeźdźców i dwa smoki w różnych kolorach.
- Oswajanie: znajdź rybę, zanieś ją smokowi, zdobądź jego zaufanie.
- Latanie: wznoszenie, nurkowanie, przyspieszanie, lądowanie.
- Zianie ogniem.
- Pierwszy wspólny quest: zapalcie razem pięć wielkich pochodni na szczytach wyspy.
- Listę pomysłów w roadmapie, do której dopisujemy, co ma być następne.

## Jak pracujemy
- **Szczerość:** jeśli czegoś nie wiemy, mówimy to wprost i nie zmyślamy.
- **Fakty:** sprawdzamy je w źródłach i oddzielamy od opinii i przypuszczeń.
- **Ważne decyzje** zatwierdza człowiek, chyba że sam zdecyduje inaczej.
- Każda zmiana ma osobny branch i PR do `main`. PR-y scala człowiek.
- Prowadzimy cztery rejestry w repozytorium: changelog, decyzje architektoniczne (ADR), zadania i roadmapę. Aktualizujemy je w tym samym PR co zmianę.
- `CONTRIBUTING.md` opisuje, jak pracujemy: uruchomienie projektu, branche, commity, PR-y i rejestry. To jedyne źródło tych zasad.
- `AGENTS.md` zawiera instrukcje dla agentów AI: opis projektu, polecenia, granice i odesłanie do `CONTRIBUTING.md`.
- `CLAUDE.md` tylko wczytuje `AGENTS.md`, żeby nie powielać treści.
- Repozytorium jest publiczne, więc nie trafiają do niego dane osobowe ani sekrety.
- **Pierwszy PR zawiera tylko zasady, rejestry i decyzje o silniku oraz języku.** Gra powstaje w następnych PR-ach.

## Na czym budujemy
Wybrane 2026-12-26: **Godot 4.8** z językiem GDScript.

| Opcja | Za | Przeciw | Ocena |
|---|---|---|---|
| Godot 4.8 | Darmowy, ma edytor świata, animacje, fizykę i obsługę padów; pliki scen to tekst, więc AI może je edytować | Trzeba go zainstalować | **Wybór domyślny** |
| Three.js | Działa w przeglądarce, natychmiastowy podgląd zmian | To biblioteka do rysowania, nie silnik: fizykę, animacje postaci i edytor składamy sami | Dobry plan B |
| Babylon.js | W przeglądarce, bliżej pełnego silnika | Brak edytora świata na poziomie Godota | Możliwy |
| Unity | Bardzo dużo gotowych materiałów | Zamknięta licencja, cięższy, trudniej pracować na samych plikach | Za ciężki |
| Unreal | Najładniejsza grafika | Najtrudniejszy do nauki, wymaga mocnego komputera | Odpada |

Decyduje edytor: każdy w zespole może sam przestawiać góry, drzewa i pochodnie. Obie wersje, na Linuksa i Windowsa, powstają z jednego projektu.

## Co zbudujemy
| Część | Co robi | Rozmiar | Kto buduje |
|---|---|---|---|
| Zasady i rejestry | Zakłada zasady dla ludzi i agentów, changelog, ADR-y, zadania i roadmapę (pierwszy PR) | S | szybki pomocnik |
| Start projektu | Przygotowuje Godota, sterowanie i automatyczne testy | S | szybki pomocnik |
| Wyspa | Tworzy teren, wodę, drzewa i niebo | M | szybki pomocnik |
| Jeździec | Chodzi, biega, skacze i podnosi ryby | M | staranny pomocnik |
| Smok | Lata, ląduje i zieje ogniem | L | staranny pomocnik |
| Oswajanie | Pilnuje zaufania smoka oraz wsiadania i zsiadania | M | staranny pomocnik |
| Podzielony ekran | Daje każdemu graczowi własną kamerę i sterowanie | M | staranny pomocnik |
| Questy | Prowadzi quest o pochodniach i pozwala łatwo dodawać następne | M | staranny pomocnik |
| Rozwój | Liczy doświadczenie i poziomy jeźdźca oraz smoka | S | szybki pomocnik |

## Jak to się łączy
```mermaid
flowchart LR
  P1["Gracz 1"] --> E["Podzielony ekran"]
  P2["Gracz 2"] --> E
  E --> J["Jeździec"]
  J --> O["Oswajanie"]
  O --> S["Smok"]
  S --> G["Ogień"]
  G --> M["Quest: pochodnie"]
  M --> X["Rozwój: poziomy"]
  X --> J
  X --> S
  W["Wyspa"] --> J
  W --> S
  W --> M
```

## Kolejność budowania
```mermaid
flowchart TB
  R["Zasady i rejestry"] --> A["Start projektu"]
  A --> B["Wyspa"]
  A --> C["Jeździec"]
  A --> D["Smok"]
  C --> E["Oswajanie"]
  D --> E
  D --> F["Questy i rozwój"]
  B --> G["Podzielony ekran i złożenie całości"]
  E --> G
  F --> G
  G --> H["Gracie i wymyślacie dalej"]
```

## Decyzje, które możecie zmienić
**O zabawie**
- Kolory smoków: czerwony i niebieski (domyślnie) | wybierzcie swoje
- Imiona smoków: Iskra i Sztorm (domyślnie) | wymyślcie swoje
- Czym oswajamy: rybą (domyślnie) | czymś innym
- Sandbox (etap 3): zbieranie i budowanie (domyślnie) | pełne kopanie i przebudowa terenu jak w Minecrafcie. **Druga opcja zmienia konstrukcję terenu, więc trzeba ją wybrać przed budową wyspy.**
- Gracze: współpracują (domyślnie) | ścigają się, kto zapali więcej pochodni

**Techniczne**
- Rejestr zadań: plik w repozytorium (domyślnie) | GitHub Issues
- Sterowanie: dwa pady albo wspólna klawiatura (domyślnie) | tylko klawiatura
- Styl: prosty, kanciasty, kolorowy (domyślnie) | bardziej realistyczny
- Smok: własny prosty model (domyślnie) | darmowy gotowy model

## Ryzyka
- **Latanie nie sprawia frajdy.** To najważniejsza część, więc prędkość, skręcanie i kamerę ustawiamy w jednym miejscu i stroimy je razem, grając.
- **Windows.** Wersję na Windowsa trzeba sprawdzić na prawdziwym Windowsie, bo samo jej zbudowanie nie wystarczy.
- **Słabsza karta graficzna.** Gra ma działać na zintegrowanych kartach, a podzielony ekran rysuje świat dwa razy. Dlatego prosty styl i pomiar płynności od pierwszej wersji.
- **Otwarty świat to duży zakres.** Zaczynamy od jednej wyspy, a świat powiększamy dopiero wtedy, gdy latanie i questy już cieszą.
- **Za dużo pomysłów naraz.** Każdy trafia na listę, a do gry dokładamy po jednym.

## Czego nie robimy w etapie 1
Zapis gry, budowanie, kolejne wyspy i walki są w dalszych etapach. Gra przez internet, hodowla z jaj i wersja na telefon mogą trafić na listę pomysłów.

## Skąd będziemy wiedzieć, że działa
- Dwóch graczy gra jednocześnie, każdy na swojej połowie ekranu.
- Każdy potrafi oswoić smoka, wsiąść, polecieć i wylądować.
- Zapalenie pięciu pochodni kończy quest i daje doświadczenie.
- Po awansie smoka widać różnicę, na przykład szybszy lot.
- Gra uruchamia się na Linuksie i Windowsie i działa płynnie (cel: 60 klatek na sekundę).
- Gracze chcą zagrać drugi raz.

## Czas
Około 30–60 minut pracy AI na etap 1. To zgrubny szacunek, bez Waszego grania, strojenia i scalania PR-ów. Etapów 2–4 nie szacuję, bo ich zakres nie jest ustalony. Kosztu na razie nie szacuję.
