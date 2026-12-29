# Tekstury

![Podgląd tekstur w Godocie](../../docs/images/tekstury.webp)

Każdy materiał ma plik `_albedo` (kolor) 1024×1024, który łączy się bez szwów. Światło i cienie wypukłości są już w kolorze. Część starszych materiałów ma też `_normal` (wypukłości, format OpenGL), ale gra używa dziś tylko `ocean_normal`.

| Materiał | Do czego | Sugerowana szorstkość (`roughness`) |
|---|---|---|
| `grass` | łąki | 0,9 |
| `rock` | góry i skały | 0,85 |
| `sand` | plaża | 0,95 |
| `water` | morze i jeziora | 0,12 |
| `ocean` | zmarszczki na morzu (tylko `_normal`) | – |
| `foam` | piana (tylko `_albedo`) | – |
| `meadow`, `litter` | łaty suchej trawy i ściółka na łąkach | 0,95 |
| `cliff`, `basalt` | urwiska: warstwowa skała i zastygła lawa | 0,9 |
| `snow` | śnieg na ziemi, drzewach i dachach | 0,6 |
| `bark`, `bark_birch`, `bark_palm`, `bark_pine` | pnie: zwykłe, brzoza, palmy, świerki | 0,95 |
| `leaves`, `needles`, `blade` | korony drzew, igły oraz długie liście palm i traw | 0,9 |
| `petals` | korony kwitnących wiśni; prawie białe, bo róż nadaje gra | 0,9 |
| `fur`, `feathers`, `hide`, `shell` | sierść, pióra, gładka skóra i skorupa; szare, bo kolor nadaje gra | 0,85 |
| `cloth`, `leather` | ubrania i skórzane rzeczy; szare, bo kolor nadaje gra | 0,75 |
| `sprigs` | gałązki wystające z koron, z przezroczystością: cztery gatunki liści w wierszach (512×1024) | 0,9 |
| `deck_market`, `deck_homes`, `deck_mayor`, `deck_tower`, `deck_harbour`, `deck_pier` | deski platform powietrznego miasta, każda platforma ma własne; siedem desek na teksturę | 0,9 |
| `timber`, `rope` | ciosane belki i skręcane liny miasta | 0,9 |
| `mark_compass`, `mark_landing` | znaki malowane na deskach rynku i pomostów, z przezroczystością; nakłada je `shaders/deck_mark.gdshader` | 0,9 |
| `dragon_scales` | łuski smoków; szare, bo kolory nadaje gra | 0,35 |

Tekstur nie edytujemy ręcznie. Tworzy je `tools/textures/generate_textures.py`, bez obcych materiałów:

```bash
uv run --with numpy --with pillow tools/textures/generate_textures.py             # wszystkie
uv run --with numpy --with pillow tools/textures/generate_textures.py dragon_scales  # jedna
```

Kolory smoka są w słowniku `COLORS` w `scripts/dragon_look.gd`, a wzory i rodzaj skóry w `shaders/dragon_skin.gdshader`.
