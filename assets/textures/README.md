# Tekstury

![Podgląd tekstur w Godocie](../../docs/images/tekstury.webp)

Prawie każdy materiał ma dwa pliki 1024×1024, które łączą się bez szwów: `_albedo` (kolor) i `_normal` (wypukłości, format OpenGL używany przez Godota).

| Materiał | Do czego | Sugerowana szorstkość (`roughness`) |
|---|---|---|
| `grass` | łąki | 0,9 |
| `rock` | góry i skały | 0,85 |
| `sand` | plaża | 0,95 |
| `water` | morze i jeziora | 0,12 |
| `ocean` | zmarszczki na morzu (tylko `_normal`) | – |
| `foam` | piana (tylko `_albedo`) | – |
| `bark` | pnie drzew | 0,95 |
| `leaves` | korony drzew i krzewy | 0,7 |
| `sprigs` | gałązki wystające z koron, z przezroczystością (tylko `_albedo`, 512×256) | 0,9 |
| `dragon_red`, `dragon_blue` | łuski smoków | 0,35 |

Tekstur nie edytujemy ręcznie. Tworzy je `tools/textures/generate_textures.py`, bez obcych materiałów:

```bash
uv run --with numpy --with pillow tools/textures/generate_textures.py             # wszystkie
uv run --with numpy --with pillow tools/textures/generate_textures.py dragon_red  # jedna
```

Nowy kolor smoka to cztery kolory w funkcji `dragon_red` lub `dragon_blue`: cień, środek, jasny i krawędź łuski.
