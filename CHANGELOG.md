# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/pl/1.1.0/). Wersje: [SemVer](https://semver.org/lang/pl/).

## [Niewydane]

### Dodane

#### Smoki
- Czerwony i niebieski smok: chodzenie, start, lot, nurkowanie, lądowanie i zianie ogniem.
- Oswajanie: nieufny smok pozwala wsiąść dopiero po trzech rybach, a bieg w pobliżu go płoszy.
- Moce smoków: ogień i iskry elektryczne, zmieniane klawiszem R lub I. Trafiony gracz jest na chwilę osmalony albo porażony.
- Przywoływanie smoka: gwizdnięcie klawiszem R lub I sprawia, że oswojony smok przylatuje i ląduje obok jeźdźca.
- Kreator smoka: każdy gracz wybiera budowę, skórę, dwa kolory, wzór, rogi, grzbiet i ogon swojego smoka oraz dwie z czterech mocy. Pierwszy wybór jest za darmo, a kolejne zmiany kosztują 60 monet u sprzedawców.
- Budowa trochę zmienia lot: duży smok jest silniejszy i wolniejszy, a mały szybki i zwinny.
- Dwie nowe moce: trujący gaz spowalnia i wywołuje kaszel, a hipnoza każe mieszkańcom tańczyć i na chwilę zamienia drugiemu graczowi lewo z prawem.
- Cztery dzikie smoki na Wyspie Kwitnących Wiśni: latają, śpią, piją ze stawu i siadają na skałach. Trzy ryby wystarczą, żeby smok zaufał, a bieganie go płoszy. Na oswojonego można się przesiąść, a poprzedni smok zostaje na wyspie i czeka. Przy stawie są ryby.
- Smok ratownik: kto spadnie z miasta, tego oswojony smok łapie w locie. Bez oswojonego smoka wiatr odnosi gracza na platformę.
- Jeździec, którego smok nie zieje ogniem, zapala znicze ręcznie po wylądowaniu.

#### Jeździec i rozwój
- Rozwój: jeździec i smok mają po cztery cechy, zdobywają doświadczenie i poziomy (do 10), a punkty rozdaje się na karcie postaci.
- Świecące obręcze, które dają doświadczenie.
- Jeździec: człowiek, który chodzi, biega, skacze, zbiera ryby oraz wsiada na smoka i z niego zsiada.
- Siła, zręczność i wytrzymałość jeźdźca zmieniają skok, tempo i długość biegu.
- Elfy i krasnoludy: każdy gracz wybiera na początku, czy jest człowiekiem, elfem czy krasnoludem, i może to później zmienić w menu Esc. Człowiek szybciej zdobywa doświadczenie, elf wyżej skacze i ma więcej many, a krasnolud dłużej biega i trudniej go przewrócić.

#### Świat i pogoda
- Prawdziwa wyspa: góry ze śniegiem, lasy, plaże i morze z pianą zamiast płaskiej łąki.
- Pory dnia: słońce i chmury, zachód i wschód, a w nocy księżyc, gwiazdy, Droga Mleczna, zorza i meteory. Doba trwa 12 minut.
- Realistyczne morze: falująca powierzchnia, przybój z pianą, przejrzysta płycizna oraz odbicie nieba i słońca.
- Dwie nowe wyspy: tropikalna z czynnym wulkanem oraz lodowa z górami, śniegiem i krami, a do nich quest odkrywców.
- Więcej przyrody: rzeki z wodospadami, lawa płynąca do morza, czarna plaża, rafa koralowa, kwitnące drzewa, paprocie, trawa 3D, bazaltowe kolumny, jaskinia lodowa, maskonury i wieloryby.
- Różnorodna roślinność: brzozy, dęby, wierzby, jabłonie, topole i jesienne drzewa, bananowce, figowce i bambusy oraz ośnieżone świerki. Do tego krzewy z jagodami, jałowce, lawenda, muchomory, trzciny, agawy i polne kwiaty.
- Seed świata: `--seed=...` albo pole `World Seed` w scenie głównej losuje góry, brzegi, rzeki, lawę i lasy. Ta sama liczba lub słowo zawsze daje ten sam świat, a bez seeda świat jest taki jak dotąd.
- Trzy nowe wyspy około kilometra od startu: jesienna (kolorowe lasy, dynie, jelenie i spadające liście), dżungla (olbrzymie drzewa z lianami, pantery i papugi) oraz bagienna (bajora z nenufarami, mangrowce, krokodyle, żaby i błędne ogniki).
- Strzałka w locie prowadzi do najbliższej nieodkrytej wyspy. Quest odkrywców obejmuje teraz pięć wysp, a świat jest większy.
- Zmienna pogoda: słońce, chmury, mgła, opady i burza z błyskawicami. Najpierw zbierają się chmury, a dopiero z nich pada: śnieg na lodowej wyspie, a gdzie indziej deszcz. Ziemia robi się mokra, morze w burzy ma wyższe fale, a po deszczu pojawia się tęcza. Opcja `--pogoda=burza` włącza wybraną pogodę na stałe.
- Portale: siedem kręgów z runami, każdy w stylu swojego miejsca. Budzą się, gdy ktoś do nich dotrze, pokazują obraz celu i przenoszą pieszych oraz lecące smoki. Cel zmienia klawisz akcji.

#### Mieszkańcy i wioski
- Mieszkańcy: przyjaźni wyspiarze, którzy tańczą i dają ryby, oraz wikingowie, którzy atakują, kradną ryby, boją się smoków i biją się między sobą.
- Rozbudowane wioski: świątynia heiau, szopa na czółna, bębny i pochodnie; kuźnia, palisada z wieżami, kamienie runiczne i stoły biesiadne.
- Wojownicy wyspiarzy bronią wioski przed wikingami i oddają graczowi, który ją zaatakuje.
- Dymki na ekranie: mieszkańcy rozmawiają ze sobą, a wyspiarza można zagadnąć klawiszem akcji.
- Wioski mają różne domy: dom wodza, okrągłe chatki i domy z darni.
- Wioska elfów w dżungli: domy na wielkich drzewach, księżycowe źródło, lampiony i świecące grzyby. Wioska krasnoludów na Jesiennej Wyspie: brama pod górę, kamienne domy, kuźnie i wózki ze złotem.

#### Zwierzęta
- Zwierzęta: żółwie, papugi, foki, niedźwiedzie polarne i mewy. Na lodowej wyspie są też gejzery i kryształy lodu.
- Dzikie zwierzęta: wilki polujące stadem i wyjące nocą, niedźwiedzie brunatne, lisy rude i polarne. Drapieżniki najpierw ostrzegają, a wszystkie nowe zwierzęta lądowe boją się smoków.
- Ptaki na niebie: szybujące orły, klucze gęsi i małe kolorowe ptaki. Żaden nie przelatuje już przez góry.

#### Questy
- Questy: oswojenie smoków i pięć zniczy na szczytach, wspólne dla obu graczy, z finałem i fajerwerkami.
- Quest „Siedem kręgów”, portale na mapce i w zapisie gry oraz ich dźwięki.

#### Magia, monety i handel
- Magia: czarodziej przy wieży na wyspie startowej uczy pierwszego czaru za darmo, a zwoje z kolejnymi sprzedaje. Są trzy czary: Podmuch, Tarcza i Zamrożenie. Zużywają manę, która sama się odnawia, a szybciej u mądrego jeźdźca.
- Złote monety: za obręcze i questy.
- Handel: czarodziej, Kupcowa Leilani i Kowal Olaf kupują i sprzedają. Przy ich straganach nikt nie atakuje gracza.
- Przedmioty: eliksiry szybkości, skoku i many, czapki, peleryny i amulety dla jeźdźca oraz siodła i zbroja dla smoka. Założone rzeczy widać i dodają punkty cech. Plecak otwiera się z karty postaci.
- Dwa nowe sklepy: Elfka Liriel i Kowal Borin, a w nich diadem elfów, płaszcz z liści, hełm krasnoluda i amulet kowadła.

#### Lochy
- Zapomniana krypta na Smoczej Wyspie: pierwszy loch, do którego schodzi się pieszo. Komnaty za każdym razem układają się inaczej, a na końcu czeka Kościany Król.
- W lochu jeździec ma miecz, pochodnię i pięć serc. Leżącego kolegę można podnieść, a gdy padną obaj, wracają przed bramę ze skarbami.
- Zagadki w krypcie: płyty ze znakami, misy z ogniem, dźwignie, kraty i wrota strażnika na klucz. Gdy gra dwóch graczy, dochodzą zadania, które da się wykonać tylko razem.
- Pułapki: kolce, które wysuwają się z podłogi, i popękane płyty nad dołami. Potwory też mogą w nie wpaść.
- Skrzynie z monetami, eliksirami i leczeniem oraz ukryta komnata za popękaną ścianą, a w niej Miecz rycerza i Runiczny miecz. Skarb zawsze dostaje każdy gracz.
- Pięć nowych lochów, po jednym na każdej dalszej wyspie: Kuźnia ognia, Lodowy grobowiec, Stara kopalnia, Świątynia korzeni i Zatopione podziemia. Każdy ma własny wystrój, światło, bramę i komnatę, której nie ma nigdzie indziej.
- Nowe potwory: żywiołaki lawy strzelają ogniem, lodowe upiory zamrażają, szlamy dzielą się na dwa mniejsze, a do tego kamienne golemy i wielkie pająki.
- Pięciu nowych strażników: Magmowy Golem, Zamarznięty Jarl, Wielki Kret, który atakuje spod ziemi, Królowa Pająków i Bagienny Potwór.
- W ukrytych komnatach czeka pięć nowych broni: ognisty miecz, mroźny miecz, złoty kilof, pajęcza szabla i trójząb.
- Wejścia do lochów widać na minimapie, a przed bramami na dalszych wyspach nie rosną drzewa.

#### Powietrzne miasto
- Podniebna Przystań: drewniane miasto pod pięcioma balonami, które krąży między wyspami i zatrzymuje się przy każdej. Ma rynek, osiedle, taras burmistrza, wieżę i przystań z lądowiskami, a każda platforma ma własne deski.
- Kosze na linach wożą jedną albo dwie osoby z przystani na rynek i z rynku na wieżę wiatrową. Pusty kosz przyjeżdża na wezwanie.
- Trzy zjazdy na linach z górnych platform na niższe. Kto puści linę w powietrzu, tego łapie oswojony smok.
- Burmistrz i jego quest „Zanim miasto opadnie”: palniki gasną, a miasto powoli opada. Rozpala je ogień smoka albo miech pod balonem. Nagrodą są monety, fajerwerki i czapka kapitana, której nie ma w sklepach.
- Podniebni żeglarze: 13 mieszkańców w pilotkach i goglach, którzy chodzą po schodach i mostach, oraz sklep Kapitanki Zefiry z czapką pilota i peleryną wiatru.
- Przywołany do miasta smok ląduje na pomoście. Miasto ma znaczek na mapce, strzałkę w locie i zapisuje się razem z grą.

#### Łódki i morze
- Łódki: przy każdej wyspie stoi pomost z wiosłówką i żaglówką. Można nimi pływać między wyspami, także we dwóch, a dwóch wiosłujących płynie szybciej.
- Wiatr, który powoli zmienia kierunek i niesie żaglówkę, oraz fale na otwartym morzu. Łódki kołyszą się na tych samych falach, które widać.
- Głęboka woda: jeździec pływa, a prąd odnosi go do brzegu. Po morzu nie da się już chodzić.
- Pomosty na mapce, łódki w zapisie gry oraz dźwięki wioseł, kadłuba, żagla i wpadania do wody.
- Pięć dużych statków z załogami pływa między wyspami: piracki, kupiecki, kuter rybacki, drakkar i katamaran. Można wejść na pokład z łódki albo z wody i popłynąć jako gość.
- Na statku kupieckim handluje Kupiec Korneliusz.
- Piraci gonią łódki i nisko lecące smoki i strzelają z armat. Cel widać wcześniej na wodzie, więc można uciec. Trafienie zabiera do 10 monet, ale nie zatapia łódki.
- Trzy trafienia mocą smoka i piraci uciekają, a na wodzie zostaje skrzynia z monetami dla każdego gracza. Obcych na pokładzie wyrzucają za burtę.
- Statki na mapce i w zapisie gry, mewy nad kutrem oraz dźwięki armat i żagli.
- Cztery latające łódki pod kolorowymi balonami cumują przy pirsach powietrznego miasta. Są za darmo, mieszczą jedną albo dwie osoby, latają po całym świecie i lądują na ziemi, plaży i wodzie. Pusta łódka sama wraca na przystań.
- Działko na dziobie latającej łódki z celownikiem. Strzela pasażer, a gdy leci jedna osoba, sternik. Trzy trafienia przeganiają piratów, a drugiego gracza kula tylko spowalnia.
- Wyspa Kwitnących Wiśni: pierwsza podniebna wyspa, 118 metrów nad morzem, ze stawem, wodospadem i opadającymi płatkami. Ląduje na niej smok i latająca łódka, a kto spadnie, tego łapie smok albo odnosi wiatr.
- Ruiny Budowniczych na Wyspie Kwitnących Wiśni: cztery kryształy trzeba zapalić w kolejności, którą pokazują kropki na kamieniach. Pierwszy budzi dwóch kamiennych strażników, a ostatni otwiera skarbiec z monetami i Koroną Budowniczych, której nie ma w sklepach.
- Walka mieczem działa też pod gołym niebem, przy strażnikach z ruin. Przegrany budzi się na łące i nic nie traci.
- Sześć tablic z obcym pismem na podniebnej wyspie. Każda opowiada kawałek historii, a komplet daje doświadczenie.
- Wyspa Świecących Grzybów: druga podniebna wyspa, z fioletową trawą, grzybami wielkimi jak drzewa i kryształami, które świecą w nocy. Mieszkają na niej cztery inne dzikie smoki.
- Śpiewające Ruiny na drugiej wyspie: kryształy grają melodię świateł, a gracz ją powtarza. Każda runda jest dłuższa, a po pierwszej budzą się strażnicy. W skarbcu czeka świecące Siodło Budowniczych, a sześć nowych tablic kończy opowieść.
- Łowienie ryb ze stojącej łódki: klawisz biegu zarzuca wędkę, a gdy spławik zanurkuje, wyciąga rybę. Czasem trafia się olbrzym albo stary but.
- Na morzu pływają skrzynie z monetami i eliksirami. Zawartość dostaje każdy gracz.
- Butelki z mapą: po wyłowieniu na mapce pojawia się krzyżyk, a na plaży czeka skarb do wykopania z monetami i rzeczą do noszenia. Mapa zostaje w zapisie gry.

#### Dźwięki
- Dźwięki: ryk, skrzydła, pęd powietrza i ogień smoka, kroki i bójki, głosy zwierząt, okrzyki wikingów i wyspiarzy, muzyka przy ogniskach oraz tło każdej wyspy (ptaki, dżungla, bagna, mróz, morze, rzeka, lawa, deszcz i grzmoty). Nagrania mają licencję CC0. Klawisz M wycisza grę.
- Dźwięki lochów: każdy rodzaj potworów i każdy strażnik ma własny głos, a trafiony kościotrup, golem i szlam brzmią inaczej. Do tego kroki po kamieniu, wodzie i śniegu, odgłosy krat, dźwigni, skrzyń i gruzu oraz własne tło każdego lochu.
- Kroki po drewnie.

#### Ekran, menu i zapis
- Podstawowy podzielony ekran z kamerą lecącą za smokiem i tor ze skalnych słupów.
- Gra dla jednego gracza na całym ekranie: wybór w menu Esc.
- Minimapa: okrągła mapka w rogu ekranu każdego gracza pokazuje teren, smoka, drugiego gracza, sklepy, zgaszone znicze i nieodkryte wyspy. W locie obejmuje większy obszar. Gracz 1 chowa ją klawiszem T, a gracz 2 klawiszem Y; gra to zapamiętuje.
- Zapis gry: postępy zapisują się same co pół minuty, po ważnych wydarzeniach i przy wyjściu. Gra pamięta poziomy, plecak, monety, czary, oswojone smoki, questy, znicze, odkryte wyspy, porę dnia i miejsce obu graczy. Każdy świat z seeda ma własny zapis.
- Menu pod klawiszem Esc: zatrzymuje grę i pozwala grać dalej, zapisać i wyjść albo zacząć od nowa. Wcześniej Esc od razu zamykał grę.

#### Tekstury
- Osiem bezszwowych tekstur (trawa, skała, piasek, woda, kora, liście, czerwone i niebieskie łuski) oraz ich generator.
- 16 nowych tekstur: sierść, pióra, skorupa i skóra zwierząt, tkaniny, kora brzozy, palmy i świerku, igły, długie liście, sucha łąka, ściółka, śnieg, warstwowe urwiska i lawa. Trawa i liście są drobniejsze, a gałązki mają cztery kształty liści.

#### Praca nad grą
- Zasady pracy dla ludzi (`CONTRIBUTING.md`) i agentów AI (`AGENTS.md`).
- Roadmapa, rejestr zadań i rejestr decyzji architektonicznych.
- Zatwierdzony plan etapu 1.
- Projekt Godota ze sterowaniem dla dwóch graczy na jednej klawiaturze.
- Testy uruchamiane bez okna.
- Budowanie gry na Windows i Linuksa jednym poleceniem (`tools/build/build.sh`), ikona gry i `README.md` z instrukcją.
- Rejestr pomysłów na później (`docs/ideas/`).
- Wyszukiwanie i pobieranie nagrań CC0 (`tools/sounds/find_sounds.py`). Dźwięki można teraz przetwarzać pojedynczo.

### Zmienione
- Płynniejsza gra, najbardziej w powietrznym mieście: dalekie postacie ruszają się rzadziej, niewidoczne wcale, a smok czekający na ziemi nie liczy zderzeń.
- Dalekie wyspy rysują się jako jedna uproszczona siatka, więc gra działa płynniej, gdy widać kilka wysp naraz.
- Bardziej naturalne modele bez zwiększania liczby trójkątów: nieregularne korony z gałązkami na wietrze, krzywe pnie, do trzech wariantów jednego gatunku, inny odcień i kształt każdej rośliny i każdego zwierzęcia, krzywe ściany domów.
- Smoki i postacie z jednej ciągłej skóry zamiast segmentów: gładkie stawy, łokcie, twarze z powiekami, dłonie z palcami, mięśnie i pazury smoków. Trójkątów jest mniej niż przedtem.
- Wszystkie zwierzęta też z jednej ciągłej skóry: łapy zginają się w stawach, ogony się kołyszą, ptaki łamią skrzydła w locie, a każdy gatunek ma własne umaszczenie.
- Obręcze w powietrzu są teraz ze światła: lekko przezroczyste, z miękkimi brzegami i poświatą, bez cienia. Przelatuje się przez nie tak samo jak dotąd.
- Szybsze rysowanie cieni i łuski smoków bez ciemnych plam.
- Płynniejsze wioski: dalekie postacie rysują się jednym materiałem zamiast jedenastu, a wyglądają tak samo.

### Poprawione
- Drugi wojownik wyspiarzy nie uderza już gracza, któremu wioska wybaczyła.
- Beczki, bębny, słupy i tafle wody w wioskach miały niewidoczne końce.
- Jeździec, który w powietrzu otarł się o lecącego smoka, nie odlatuje już razem z nim, a kto trafi pod ziemię, wraca na jej powierzchnię.
- Zbudowana gra ma już całe smoki, ryby i pochodnie. Wcześniej eksport gubił ich części i gra się wysypywała, choć w edytorze działała. Pilnuje tego nowy test.
