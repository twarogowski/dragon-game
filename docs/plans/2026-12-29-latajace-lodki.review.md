# Latające łódki: plan zatwierdzony 2026-12-29

## Podsumowanie
Przy pirsach powietrznego miasta cumują cztery małe łódki wiszące pod podłużnym balonem. Są za darmo. Leci się nimi samemu albo we dwóch po całym świecie, a na dziobie jest działko.

**Ustalone:** lot po całym świecie, jedna lub dwie osoby, prawdziwe działko, łódki stoją na przystani za darmo.
**Moje założenia:** część „Decyzje, które możesz zmienić”.

## Jak wygląda
- Drewniany kadłub długości około 5 m, a nad nim balon długości około 8 m, zszyty z kolorowych pasów.
- Kadłub wisi na linach. Z tyłu ma śmigło i ster, a pod balonem mały palnik.
- Każda łódka ma inny kolor balonu. Budżet to najwyżej 2500 trójkątów na łódkę.

## Latanie
1. Wsiada się klawiszem akcji, tak jak do zwykłej łódki. Pierwszy steruje, drugi jest pasażerem.
2. Ruch to przód, tył i skręty. Klawisze wznoszenia i opadania działają jak na smoku. Bez klawiszy łódka wisi w miejscu.
3. Leci do 14 m/s: szybciej niż wiosłówka, ale wolniej niż smok. Wiatr trochę pomaga albo przeszkadza.
4. Ląduje na płaskiej ziemi, na plaży i na wodzie. Wysiąść można tylko tam, gdzie da się stanąć.
5. O skały i drzewa się odbija. Nie rozbija się i nie spada.
6. Pusta łódka po trzech minutach wraca na przystań, jeśli nikogo nie ma w pobliżu.

## Działko
- Strzela pasażer, a gdy leci jedna osoba, sternik. Jeden strzał co 2 sekundy, bez kupowania kul.
- Kula leci tam, gdzie patrzy dziób, i opada łukiem. Celownik pokazuje, gdzie spadnie.
- Piraci: trafienie liczy się jak moc smoka, więc po trzech uciekają i wyrzucają skrzynię.
- Drugi gracz: jego łódka albo smok na chwilę zwalnia i się kołysze. Nikt nie traci monet ani zdrowia.
- Mieszkańcy, przyjazne statki i zwierzęta: kula nic im nie robi.
- Piraci strzelają też do latającej łódki, gdy leci niżej niż 26 m, tak samo jak do smoka.

## Co zbudujemy
| Część | Co robi | Rozmiar |
|---|---|---|
| Model | Łódka z balonem z kodu, w czterech kolorach | M |
| Lot | Sterowanie, wiatr, zderzenia, lądowanie | L |
| Cumowanie | Miejsca przy płynącym mieście, powrót pustej łódki | M |
| Działko | Celownik, kula, trafienia | M |
| Reszta gry | Kamera, mapka, podpowiedzi, zapis, dźwięki CC0, testy, FPS | M |

## Jak będzie powstawać
```mermaid
flowchart LR
  A["Model i cumowanie"] --> B["Lot i lądowanie"]
  B --> C["Pokaz w grze"]
  C --> D["Działko"]
  D --> E["Zapis, dźwięki, testy, PR"]
```

## Decyzje, które możesz zmienić
- **Jak dostać się do miasta bez smoka:** portalem, jeśli jest już obudzony (domyślnie) | jedna łódka stoi też na Smoczej Wyspie.
- **Mały balon z T-044:** latające łódki go zastępują (domyślnie) | robimy też balon.
- **Wypadnięcie w powietrzu:** z lecącej łódki nie da się wysiąść (domyślnie) | można wyskoczyć, a smok łapie.
- **Trafienie drugiego gracza:** tylko spowalnia (domyślnie) | działko nie działa na graczy.

## Ryzyka
- **Miasto płynie**, więc zacumowana łódka musi płynąć razem z nim. Lądowiska smoków na pirsach muszą zostać wolne.
- **Balon może zasłaniać widok** z kamery za łódką. Sprawdzę to na pokazie, w obu widokach.
- **Szybkość gry:** FPS zmierzę przed PR, przy dwóch widokach.
