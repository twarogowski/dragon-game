# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/pl/1.1.0/). Wersje: [SemVer](https://semver.org/lang/pl/).

## [Niewydane]

### Dodane
- Zasady pracy dla ludzi (`CONTRIBUTING.md`) i agentów AI (`AGENTS.md`).
- Roadmapa, rejestr zadań i rejestr decyzji architektonicznych.
- Zatwierdzony plan etapu 1.
- Osiem bezszwowych tekstur (trawa, skała, piasek, woda, kora, liście, czerwone i niebieskie łuski) oraz ich generator.
- Projekt Godota ze sterowaniem dla dwóch graczy na jednej klawiaturze.
- Czerwony i niebieski smok: chodzenie, start, lot, nurkowanie, lądowanie i zianie ogniem.
- Podstawowy podzielony ekran z kamerą lecącą za smokiem i tor ze skalnych słupów.
- Testy uruchamiane bez okna.
- Rozwój: jeździec i smok mają po cztery cechy, zdobywają doświadczenie i poziomy (do 10), a punkty rozdaje się na karcie postaci.
- Świecące obręcze, które dają doświadczenie.
- Jeździec: człowiek, który chodzi, biega, skacze, zbiera ryby oraz wsiada na smoka i z niego zsiada.
- Siła, zręczność i wytrzymałość jeźdźca zmieniają skok, tempo i długość biegu.
- Oswajanie: nieufny smok pozwala wsiąść dopiero po trzech rybach, a bieg w pobliżu go płoszy.
- Prawdziwa wyspa: góry ze śniegiem, lasy, plaże i morze z pianą zamiast płaskiej łąki.
- Moce smoków: ogień i iskry elektryczne, zmieniane klawiszem R lub I. Trafiony gracz jest na chwilę osmalony albo porażony.
- Pory dnia: słońce i chmury, zachód i wschód, a w nocy księżyc, gwiazdy, Droga Mleczna, zorza i meteory. Doba trwa 12 minut.
- Realistyczne morze: falująca powierzchnia, przybój z pianą, przejrzysta płycizna oraz odbicie nieba i słońca.
- Questy: oswojenie smoków i pięć zniczy na szczytach, wspólne dla obu graczy, z finałem i fajerwerkami.
- Szybsze rysowanie cieni i łuski smoków bez ciemnych plam.
- Dwie nowe wyspy: tropikalna z czynnym wulkanem oraz lodowa z górami, śniegiem i krami, a do nich quest odkrywców.
- Mieszkańcy: przyjaźni wyspiarze, którzy tańczą i dają ryby, oraz wikingowie, którzy atakują, kradną ryby, boją się smoków i biją się między sobą.
- Rozbudowane wioski: świątynia heiau, szopa na czółna, bębny i pochodnie; kuźnia, palisada z wieżami, kamienie runiczne i stoły biesiadne.
- Zwierzęta: żółwie, papugi, foki, niedźwiedzie polarne i mewy. Na lodowej wyspie są też gejzery i kryształy lodu.
- Wojownicy wyspiarzy bronią wioski przed wikingami i oddają graczowi, który ją zaatakuje.
- Dymki na ekranie: mieszkańcy rozmawiają ze sobą, a wyspiarza można zagadnąć klawiszem akcji.
- Więcej przyrody: rzeki z wodospadami, lawa płynąca do morza, czarna plaża, rafa koralowa, kwitnące drzewa, paprocie, trawa 3D, bazaltowe kolumny, jaskinia lodowa, maskonury i wieloryby.
- Wioski mają różne domy: dom wodza, okrągłe chatki i domy z darni.
- Przywoływanie smoka: gwizdnięcie klawiszem R lub I sprawia, że oswojony smok przylatuje i ląduje obok jeźdźca.
- Dzikie zwierzęta: wilki polujące stadem i wyjące nocą, niedźwiedzie brunatne, lisy rude i polarne. Drapieżniki najpierw ostrzegają, a wszystkie nowe zwierzęta lądowe boją się smoków.
- Ptaki na niebie: szybujące orły, klucze gęsi i małe kolorowe ptaki. Żaden nie przelatuje już przez góry.
- Różnorodna roślinność: brzozy, dęby, wierzby, jabłonie, topole i jesienne drzewa, bananowce, figowce i bambusy oraz ośnieżone świerki. Do tego krzewy z jagodami, jałowce, lawenda, muchomory, trzciny, agawy i polne kwiaty.
- Bardziej naturalne modele bez zwiększania liczby trójkątów: nieregularne korony z gałązkami na wietrze, krzywe pnie, do trzech wariantów jednego gatunku, inny odcień i kształt każdej rośliny i każdego zwierzęcia, krzywe ściany domów.
- Drugi wojownik wyspiarzy nie uderza już gracza, któremu wioska wybaczyła.
- Seed świata: `--seed=...` albo pole `World Seed` w scenie głównej losuje góry, brzegi, rzeki, lawę i lasy. Ta sama liczba lub słowo zawsze daje ten sam świat, a bez seeda świat jest taki jak dotąd.
- 16 nowych tekstur: sierść, pióra, skorupa i skóra zwierząt, tkaniny, kora brzozy, palmy i świerku, igły, długie liście, sucha łąka, ściółka, śnieg, warstwowe urwiska i lawa. Trawa i liście są drobniejsze, a gałązki mają cztery kształty liści.
- Trzy nowe wyspy około kilometra od startu: jesienna (kolorowe lasy, dynie, jelenie i spadające liście), dżungla (olbrzymie drzewa z lianami, pantery i papugi) oraz bagienna (bajora z nenufarami, mangrowce, krokodyle, żaby i błędne ogniki).
- Strzałka w locie prowadzi do najbliższej nieodkrytej wyspy. Quest odkrywców obejmuje teraz pięć wysp, a świat jest większy.
- Zmienna pogoda: słońce, chmury, mgła, opady i burza z błyskawicami. Najpierw zbierają się chmury, a dopiero z nich pada: śnieg na lodowej wyspie, a gdzie indziej deszcz. Ziemia robi się mokra, morze w burzy ma wyższe fale, a po deszczu pojawia się tęcza. Opcja `--pogoda=burza` włącza wybraną pogodę na stałe.
- Dźwięki: ryk, skrzydła, pęd powietrza i ogień smoka, kroki i bójki, głosy zwierząt, okrzyki wikingów i wyspiarzy, muzyka przy ogniskach oraz tło każdej wyspy (ptaki, dżungla, bagna, mróz, morze, rzeka, lawa, deszcz i grzmoty). Nagrania mają licencję CC0. Klawisz M wycisza grę.
- Magia: czarodziej przy wieży na wyspie startowej uczy pierwszego czaru za darmo, a zwoje z kolejnymi sprzedaje. Są trzy czary: Podmuch, Tarcza i Zamrożenie. Zużywają manę, która sama się odnawia, a szybciej u mądrego jeźdźca.
- Złote monety: za obręcze i questy.
- Handel: czarodziej, Kupcowa Leilani i Kowal Olaf kupują i sprzedają. Przy ich straganach nikt nie atakuje gracza.
- Przedmioty: eliksiry szybkości, skoku i many, czapki, peleryny i amulety dla jeźdźca oraz siodła i zbroja dla smoka. Założone rzeczy widać i dodają punkty cech. Plecak otwiera się z karty postaci.
- Zapis gry: postępy zapisują się same co pół minuty, po ważnych wydarzeniach i przy wyjściu. Gra pamięta poziomy, plecak, monety, czary, oswojone smoki, questy, znicze, odkryte wyspy, porę dnia i miejsce obu graczy. Każdy świat z seeda ma własny zapis.
- Menu pod klawiszem Esc: zatrzymuje grę i pozwala grać dalej, zapisać i wyjść albo zacząć od nowa. Wcześniej Esc od razu zamykał grę.
- Minimapa: okrągła mapka w rogu ekranu każdego gracza pokazuje teren, smoka, drugiego gracza, sklepy, zgaszone znicze i nieodkryte wyspy. W locie obejmuje większy obszar. Gracz 1 chowa ją klawiszem T, a gracz 2 klawiszem Y; gra to zapamiętuje.
- Smoki i postacie z jednej ciągłej skóry zamiast segmentów: gładkie stawy, łokcie, twarze z powiekami, dłonie z palcami, mięśnie i pazury smoków. Trójkątów jest mniej niż przedtem.
- Wszystkie zwierzęta też z jednej ciągłej skóry: łapy zginają się w stawach, ogony się kołyszą, ptaki łamią skrzydła w locie, a każdy gatunek ma własne umaszczenie.
- Elfy i krasnoludy: każdy gracz wybiera na początku, czy jest człowiekiem, elfem czy krasnoludem, i może to później zmienić w menu Esc. Człowiek szybciej zdobywa doświadczenie, elf wyżej skacze i ma więcej many, a krasnolud dłużej biega i trudniej go przewrócić.
- Wioska elfów w dżungli: domy na wielkich drzewach, księżycowe źródło, lampiony i świecące grzyby. Wioska krasnoludów na Jesiennej Wyspie: brama pod górę, kamienne domy, kuźnie i wózki ze złotem.
- Dwa nowe sklepy: Elfka Liriel i Kowal Borin, a w nich diadem elfów, płaszcz z liści, hełm krasnoluda i amulet kowadła.
- Obręcze w powietrzu są teraz ze światła: lekko przezroczyste, z miękkimi brzegami i poświatą, bez cienia. Przelatuje się przez nie tak samo jak dotąd.
- Zagadki w krypcie: płyty ze znakami, misy z ogniem, dźwignie, kraty i wrota strażnika na klucz. Gdy gra dwóch graczy, dochodzą zadania, które da się wykonać tylko razem.
- Pułapki: kolce, które wysuwają się z podłogi, i popękane płyty nad dołami. Potwory też mogą w nie wpaść.
- Skrzynie z monetami, eliksirami i leczeniem oraz ukryta komnata za popękaną ścianą, a w niej Miecz rycerza i Runiczny miecz. Skarb zawsze dostaje każdy gracz.
- Zapomniana krypta na Smoczej Wyspie: pierwszy loch, do którego schodzi się pieszo. Komnaty za każdym razem układają się inaczej, a na końcu czeka Kościany Król.
- W lochu jeździec ma miecz, pochodnię i pięć serc. Leżącego kolegę można podnieść, a gdy padną obaj, wracają przed bramę ze skarbami.
- Gra dla jednego gracza na całym ekranie: wybór w menu Esc.
- Poprawka: beczki, bębny, słupy i tafle wody w wioskach miały niewidoczne końce.
