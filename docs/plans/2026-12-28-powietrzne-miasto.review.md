# Powietrzne miasto: plan do zatwierdzenia

## Podsumowanie
Między wyspami podróżuje drewniane miasto zawieszone pod gigantycznymi balonami. Ma kilka poziomów, domy, sklep i mieszkańców: podniebnych żeglarzy. Dolatuje się tam na smoku i ląduje na pomoście. Kto spadnie, tego smok łapie w locie.

**Ustalone:** nowy lud, miasto powoli krąży między wyspami, smok łapie spadającego, quest od burmistrza, windy i zjazdy na linach, loty małym balonem.
**Moje założenia:** wszystko w części „Decyzje, które możesz zmienić”.

**Sprawdzone przed planem:** w próbie jeździec i smok stali po 10 sekund na platformie płynącej z prędkością 1,5, 3 i 5 m/s. Ani razu nie stracili podłoża i przesunęli się o mniej niż 10 cm.

## Jak wygląda miasto
Pięć platform na trzech poziomach, w sumie około 90 metrów szerokości. Nazwa robocza: **Podniebna Przystań**.

| Poziom | Wysokość | Co tam jest |
|---|---|---|
| Dolny | 85 m | dwa pomosty dla smoków, przystań małych balonów, magazyny i żurawie |
| Środkowy | 95 m | rynek z fontanną na deszczówkę, sklep, domy, ogródki w skrzyniach; obok druga platforma z domami, za mostem linowym |
| Górny | 106 m | dom burmistrza, wielki palnik i punkt widokowy z lunetą; obok wieża wiatrowa, z której zjeżdża się na linie |

- **Balony:** pięć olbrzymich, około 26 metrów średnicy, z kolorowych pasów płótna, w sieci z lin. Pod każdym płonie palnik. Lekko się kołyszą, a w nocy świecą od środka.
- **Drewno:** krzywe deski, belki, zastrzały, liny, beczki, flagi i lampiony. Bez idealnej symetrii.
- **Domy:** trzy rodzaje: chatka z dachem z odwróconej łodzi, wąski piętrowy dom z balkonem i domek podwieszony pod platformą. Do środka się nie wchodzi, tak jak w innych wioskach.
- **Mieszkańcy:** około 12 osób w goglach, pilotkach, skórzanych kurtkach i szalikach. Są przyjaźni, rozmawiają i mają własne powiedzonka.

## Co można robić
- **Lądowanie:** na pomostach albo na każdej platformie, na której jest dość miejsca.
- **Quest „Zanim miasto opadnie”:** palniki gasną i miasto traci wysokość. Burmistrz prosi o rozpalenie pięciu palników. Smok z ogniem robi to w locie, a jeździec bez ognia ręcznie. Po wszystkim miasto się wznosi, są fajerwerki i nagroda. Miasto opada powoli i nigdy nie spada do morza, więc nie da się przegrać.
- **Windy:** kosze na linach wożą między poziomami. Są też schody, więc nikt nie utknie.
- **Zjazdy na linach:** trzy liny z górnych platform na niższe.
- **Mały balon:** gracz bez smoka lata nim powoli wokół miasta, w górę, w dół i na boki. Porzucony balon sam wraca do przystani.
- **Sklep:** gogle, pilotka i szalik oraz eliksiry. Wygląd smoka też można tu zmienić.

## Co zbudujemy
| Część | Co robi | Rozmiar | Kto buduje |
|---|---|---|---|
| Podróż miasta | Prowadzi miasto po trasie i zatrzymuje je przy wyspach, przenosi wszystko, co na nim stoi | M | ja |
| Miasto i modele | Platformy, balony, domy, schody, mosty i ozdoby | L | ja |
| Mieszkańcy | Uczy mieszkańców chodzić po platformach i schodach, a nie tylko po wyspie; nowy lud i sklep | M | ja |
| Smok ratownik | Łapie spadającego i ląduje na płynącym mieście, gdy się go zawoła | M | ja |
| Windy, liny i mały balon | Trzy sposoby poruszania się bez smoka | M | ja |
| Quest burmistrza | Palniki, opadanie i wznoszenie miasta, nagroda | S | ja |
| Reszta gry | Mapa, strzałka, zapis, dźwięki | S | ja |

## Jak to się łączy
```mermaid
flowchart LR
  T["Trasa między wyspami"] --> M["Miasto"]
  M --> P["Platformy i balony"]
  P --> L["Mieszkańcy i sklep"]
  P --> W["Windy, liny, mały balon"]
  P --> Q["Palniki i quest"]
  Q --> M
  P --> S["Smok: lądowanie i ratunek"]
  M --> Z["Mapa, strzałka, zapis"]
```

## Jak będzie powstawać
Dwie części, każda z własnym PR-em. Po każdej można zagrać.
```mermaid
flowchart TB
  subgraph A["Część 1: miasto, do którego się dolatuje"]
    A1["Modele i układ"] --> A3["Mieszkańcy i sklep"]
    A2["Podróż i lądowanie"] --> A3
    A2 --> A4["Smok ratownik"]
  end
  subgraph B["Część 2: atrakcje"]
    B1["Windy i zjazdy"]
    B2["Mały balon"]
    B3["Quest burmistrza"]
  end
  A3 --> B1
  A3 --> B2
  A4 --> B3
```

## Decyzje, które możesz zmienić
- **Trasa:** pętla nad morzem obok wszystkich sześciu wysp, z dala od gór, które mają do 124 m (domyślnie) | przelot nad lądem, ale wtedy miasto musi być dużo wyżej.
- **Tempo:** 4 m/s i dwie minuty postoju przy każdej wyspie, cała pętla trwa około 40 minut (domyślnie) | szybciej lub wolniej. Smok leci kilka razy szybciej, więc zawsze dogoni.
- **Początek:** w nowej grze miasto stoi przy Smoczej Wyspie, żeby od razu było je widać (domyślnie) | trzeba je odnaleźć.
- **Obrót:** miasto płynie, ale się nie obraca (domyślnie) | obraca się powoli, co utrudnia lądowanie i chodzenie.
- **Pułap smoka:** ze 140 na 175 m, żeby dało się latać nad balonami (domyślnie) | bez zmian.
- **Ratunek:** oswojony smok łapie gracza i lecicie dalej (domyślnie). Gdy smok jest nieoswojony albo zajęty, gracz wraca na najbliższą platformę.
- **Moce smoków:** balonów nie da się uszkodzić (domyślnie) | trafiony balon na chwilę przygasa.
- **Mapa:** miasto ma własny znaczek, a po pierwszej wizycie zawsze wiadomo, gdzie jest (domyślnie) | tylko z bliska.

## Ryzyka
- **Ruchome podłoże:** stanie jest sprawdzone, ale skoki, schody, windy i zsiadanie ze smoka w ruchu jeszcze nie. To robię najpierw. Jeśli coś zawiedzie, miasto przez większość czasu będzie stało przy wyspach, a popłynie, gdy nikogo na nim nie ma.
- **Płynność:** z daleka miasto rysuje się w uproszczeniu, a mieszkańcy i drobiazgi dopiero z bliska. Cel: nie mniej niż 50 FPS na testowym komputerze przy dwóch widokach.
- **Smok w ciasnocie:** duży smok może zahaczać skrzydłami o liny. Dlatego pomosty wystają na zewnątrz, a liny nie mają kolizji.
- **Dwóch graczy:** jeden może być w mieście, a drugi na wyspie. Miasto nie czeka na nikogo, ale smok zawsze doniesie.

## Czego nie będzie
- Wnętrz domów, walki na platformach, sterowania miastem przez gracza ani wyścigu smoków.
- Płatnych zasobów. Modele robimy sami, dźwięki wyłącznie na licencji CC0.

## Po czym poznamy, że działa
- Smok każdej budowy ląduje na mieście w ruchu i z niego startuje.
- Gracz przechodzi pieszo przez wszystkie poziomy, a w ruchu nie zsuwa się ani nie wpada w deski.
- Kto spadnie, w ciągu kilku sekund siedzi na smoku albo stoi na platformie. Nikt nie ląduje w morzu.
- Miasto przez całą pętlę nie dotyka żadnej góry, także w światach losowanych z seeda.
- Quest da się skończyć ze smokiem ognistym i bez ognia, w pojedynkę i we dwóch.
- Po wczytaniu gry miasto jest tam, gdzie było, a gracz na nim, a nie w powietrzu.
- Wszystkie testy przechodzą, a FPS nie spada poniżej celu.

## Orientacyjny czas
Około 1,5–3 godzin pracy agenta na obie części, bez czasu na Wasze granie. Podstawa: trzy części lochów zajęły po 35–80 minut każda. Ruchome miasto ma więcej niewiadomych, stąd zapas.
