"""Buduje ruiny obcej cywilizacji z podniebnych wysp: łuki, iglice, tablice, skarbiec i strażnika.

Użycie: blender --background --factory-startup --python tools/models/generate_ruins.py [-- nazwa ...]

Wszystko jest z gładkiego, ciemnego kamienia (slab), a linie świecą (sigil). Przód to +Y.
Tablica ma sześć obrazków Pic1..Pic6 i gra pokazuje jeden z nich. Obręcz iglicy (Ring) obraca gra.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from generate_cave_monsters import body, dress, limb  # noqa: E402
from generate_folk_village import ALL_SLOTS  # noqa: E402
from generate_monsters import bones  # noqa: E402
from generate_rider import NECK, place  # noqa: E402
from mesh_parts import MODELS, Part, empty, export, natural, start  # noqa: E402
from skin import Skin  # noqa: E402

SLOTS = ALL_SLOTS + ["slab", "sigil"]


def finish(p, seed="ruiny", big=0.0):
    natural(p, seed, big, shade=0.3)
    p.build()


def line(p, points, r=0.045):
    """Świecąca linia przez punkty (x, y, z)."""
    p.tube([(*at, r, r) for at in points], sides=4, steps=1, mat="sigil", around=1)


def ring(p, at, r, thick=0.03, steps=14, mat="sigil"):
    x, y, z = at
    p.tube([(x + r * sin(2 * pi * k / steps), y, z + r * cos(2 * pi * k / steps), thick, thick) for k in range(steps + 1)],
           sides=4, steps=1, mat=mat, around=1)


def slab(p, wide, deep, tall, lean=0.0, top=0.72):
    """Płyta o ściętych bokach: zwęża się ku górze, a dół chowa się w ziemi."""
    rows = [(-1.2, 1.0), (tall * 0.8, 0.94), (tall, top)]
    base = len(p.verts)
    for z, k in rows:
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            p.verts.append(Vector((sx * wide / 2 * k, sy * deep / 2 - max(z, 0) * lean, z)))
    for i in range(len(rows) - 1):
        for k in range(4):
            a, b = base + i * 4 + k, base + i * 4 + (k + 1) % 4
            u = (wide if k % 2 == 0 else deep) / 2.2
            v0, v1 = rows[i][0] / 2.2, rows[i + 1][0] / 2.2
            p.face([a, b, b + 4, a + 4], [(0, v0), (u, v0), (u, v1), (0, v1)], "slab")
    a = base + 8
    p.face([a, a + 1, a + 2, a + 3], [(0, 0), (0.6, 0), (0.6, 0.2), (0, 0.2)], "slab")


def ruin_arch(broken=False):
    p = Part("Arch", empty("Archroot"))
    for s in (-1, 1):
        rib = [(3.3 * s, 0, -1.5, 0.75, 0.6), (3.4 * s, 0, 1.5, 0.62, 0.52), (3.0 * s, 0, 4.2, 0.5, 0.45), (2.0 * s, 0, 6.6, 0.38, 0.36), (0.55 * s, 0, 8.3, 0.12, 0.14)]
        if broken and s > 0:
            rib = rib[:3]
        p.tube(rib, sides=6, steps=2, mat="slab", around=2)
        for y in (0.5, -0.5):
            path = [(3.4 * s, y * 1.12, 0.3), (3.38 * s, y * 1.06, 1.6), (3.02 * s, y * 0.92, 4.0), (2.2 * s, y * 0.76, 6.1)]
            line(p, path[:3] if len(rib) == 3 else path)
    if broken:  # odłamana część leży obok
        p.tube([(4.6, 1.2, 0.2, 0.42, 0.4), (3.4, 2.4, 0.35, 0.36, 0.36), (2.0, 3.0, 0.3, 0.14, 0.14)], sides=6, steps=2, mat="slab", around=1)
    else:
        key = Part("Ring", p.parent, (0, 0, 8.9))
        key.tube([(0, 0, -0.55, 0.02, 0.02), (0, 0, 0, 0.34, 0.34), (0, 0, 0.75, 0.02, 0.02)], sides=6, steps=1, mat="sigil", around=1)
        finish(key)
    finish(p, "luk", 0.02)


def ruin_arch_b():
    ruin_arch(broken=True)


def ruin_spire():
    root = empty("Spireroot")
    p = Part("Spire", root)
    p.tube([(0, 0, -1.5, 1.0, 1.0), (0, 0, 0.4, 0.85, 0.85), (0.05, 0, 3.5, 0.5, 0.5), (0.0, 0, 6.5, 0.3, 0.3), (0, 0, 9.0, 0.02, 0.02)], sides=5, steps=2, mat="slab", around=2)
    for k in range(5):
        a = 2 * pi * (k + 0.5) / 5
        line(p, [(0.72 * sin(a), 0.72 * cos(a), 0.4), (0.05 + 0.44 * sin(a), 0.44 * cos(a), 3.5), (0.26 * sin(a), 0.26 * cos(a), 6.4)], 0.035)
    finish(p, "iglica", 0.02)
    hoop = Part("Ring", root, (0, 0, 6.2))
    for r, thick in ((1.15, 0.09), (1.32, 0.035)):
        hoop.tube([(r * sin(2 * pi * k / 18), r * cos(2 * pi * k / 18), 0, thick, thick) for k in range(19)], sides=4, steps=1, mat="slab" if thick > 0.05 else "sigil", around=1)
    finish(hoop)


def ruin_plinth():
    """Postument pod kryształ: trzy zakrzywione kły trzymają go w powietrzu."""
    p = Part("Plinth", empty("Plinthroot"))
    p.tube([(0, 0, -1.2, 0.8, 0.8), (0, 0, 0.35, 0.72, 0.72), (0, 0, 0.5, 0.55, 0.55)], sides=6, steps=1, mat="slab", around=2)
    p.tube([(0.735 * sin(2 * pi * k / 6 + pi / 6), 0.735 * cos(2 * pi * k / 6 + pi / 6), 0.3, 0.035, 0.035) for k in range(7)], sides=4, steps=1, mat="sigil", around=1)
    for k in range(3):
        a = 2 * pi * k / 3
        p.tube([(0.5 * sin(a), 0.5 * cos(a), 0.3, 0.14, 0.12), (0.72 * sin(a), 0.72 * cos(a), 0.95, 0.09, 0.08), (0.42 * sin(a), 0.42 * cos(a), 1.5, 0.01, 0.01)], sides=5, steps=2, mat="slab", around=1)
    finish(p, "postument")


def ruin_crystal():
    p = Part("Crystal", empty("Crystalroot"))
    p.tube([(0, 0, -0.5, 0.01, 0.01), (0, 0, -0.1, 0.26, 0.26), (0, 0, 0.12, 0.24, 0.24), (0, 0, 0.6, 0.01, 0.01)], sides=6, steps=1, mat="paint", around=1)
    p.build()


def ruin_stone():
    """Kamień z wolnym miejscem na rysunek, który dodaje gra."""
    p = Part("Stone", empty("Stoneroot"))
    slab(p, 1.7, 0.42, 2.7)
    for s in (-1, 1):
        line(p, [(0.72 * s, 0.2, 0.1), (0.68 * s, 0.2, 2.1), (0.5 * s, 0.2, 2.5)], 0.03)
    finish(p, "kamien", 0.02)


PICTURES = {
    # gwiazda, z której przylecieli
    "Pic1": [[(0, 0.42), (0.1, 0.1), (0.42, 0), (0.1, -0.1), (0, -0.42), (-0.1, -0.1), (-0.42, 0), (-0.1, 0.1), (0, 0.42)]],
    # smok
    "Pic2": [[(-0.5, 0.1), (-0.25, -0.08), (0.1, -0.05), (0.3, 0.12), (0.5, 0.1)], [(-0.05, -0.05), (-0.25, 0.4), (0.0, 0.25), (0.12, 0.42), (0.12, -0.03)]],
    # wyspa w chmurach
    "Pic3": [[(-0.5, 0.1), (0.5, 0.1), (0.15, -0.2), (0, -0.45), (-0.2, -0.2), (-0.5, 0.1)], [(-0.2, 0.1), (-0.2, 0.32)], [(0.15, 0.1), (0.15, 0.4)]],
    # kryształ
    "Pic4": [[(0, 0.45), (0.25, 0.1), (0, -0.45), (-0.25, 0.1), (0, 0.45)], [(-0.25, 0.1), (0.25, 0.1)]],
    # strażnik
    "Pic5": [[(-0.2, 0.2), (0.2, 0.2), (0.14, 0.45), (-0.14, 0.45), (-0.2, 0.2)], [(-0.4, 0.1), (0.4, 0.1), (0.2, -0.45), (-0.2, -0.45), (-0.4, 0.1)]],
    # droga do gwiazd
    "Pic6": [[(-0.45, -0.4), (-0.1, -0.2), (0.1, 0.1), (0.15, 0.4)], [(0.0, 0.25), (0.15, 0.45), (0.3, 0.25)], [(-0.4, 0.3), (-0.3, 0.3)], [(0.35, -0.3), (0.45, -0.3)]],
}


def ruin_tablet():
    root = empty("Tabletroot")
    p = Part("Tablet", root)
    slab(p, 1.5, 0.3, 1.9, 0.1, 0.85)

    def spot(x, z):
        return (x, 0.17 - max(z, 0) * 0.1, z)

    rng = random.Random("pismo")
    for row in range(3):  # obce pismo: kreski, haczyki i kółka
        for k in range(5):
            x, z = -0.44 + 0.22 * k, 0.72 - 0.22 * row
            what = rng.randrange(3)
            if what == 0:
                ring(p, spot(x, z), 0.055, 0.014, 6)
            elif what == 1:
                line(p, [spot(x - 0.05, z - 0.07), spot(x, z + 0.07), spot(x + 0.06, z - 0.02)], 0.014)
            else:
                line(p, [spot(x, z - 0.07), spot(x, z + 0.07)], 0.014)
    finish(p, "tablica", 0.01)
    for name, strokes in PICTURES.items():
        pic = Part(name, root)
        for stroke in strokes:
            line(pic, [spot(x * 0.9, 1.32 + z * 0.8) for x, z in stroke], 0.022)
        pic.build()


def ruin_petal():
    """Płatek skarbca: wypukła łupina z zawiasem w zerze, wygięta na zewnątrz (+Y)."""
    p = Part("Petal", empty("Petalroot"))
    rows, cols = 7, 5
    for side in (0, 1):
        base = len(p.verts)
        for i in range(rows):
            t = i / (rows - 1)
            half = 0.63 * (1 - t**2.2) + 0.01  # kąt, który zajmuje płatek
            r = 1.75 * cos(t * pi / 2 * 0.98) ** 0.75 * (1 + 0.25 * sin(pi * t)) - side * 0.12 + 0.02
            z = 3.0 * sin(t * pi / 2) - side * 0.1 * t
            for k in range(cols):
                a = half * (2 * k / (cols - 1) - 1)
                p.verts.append(Vector((r * sin(a), r * cos(a) - 1.75, z)))
        for i in range(rows - 1):
            for k in range(cols - 1):
                a = base + i * cols + k
                ids = [a + 1, a, a + cols, a + cols + 1]
                uv = [((k + 1) / 4, i / 4), (k / 4, i / 4), (k / 4, (i + 1) / 4), ((k + 1) / 4, (i + 1) / 4)]
                p.face(ids if side == 0 else ids[::-1], uv if side == 0 else uv[::-1], "slab")
    for k in (1, 2, 3):
        path = [p.verts[i * cols + k].copy() for i in range(rows - (1 if k == 2 else 3))]
        line(p, [(v.x, v.y + 0.015, v.z) for v in path], 0.03)
    finish(p, "platek")


def ruin_dais():
    p = Part("Dais", empty("Daisroot"))
    p.tube([(0, 0, -1.5, 2.9, 2.9), (0, 0, 0.12, 2.75, 2.75), (0, 0, 0.3, 2.45, 2.45)], sides=15, steps=1, mat="slab", around=5)
    for r, z in ((2.6, 0.23), (1.95, 0.31)):
        p.tube([(r * sin(2 * pi * k / 30), r * cos(2 * pi * k / 30), z, 0.03, 0.03) for k in range(31)], sides=4, steps=1, mat="sigil", around=1)
    finish(p, "podest")


def hat_builder():
    """Korona Budowniczych: ciemna obręcz i świecące odłamki, które unoszą się nad głową."""
    p = Part("Hat", empty("Hatroot"))
    p.tube([(0.178 * sin(2 * pi * k / 18), 0.185 * cos(2 * pi * k / 18), 0.265, 0.016, 0.026) for k in range(19)], sides=6, steps=1, mat="slab", around=1)
    for k in range(9):
        a = 2 * pi * k / 9
        tall = 0.13 + 0.08 * max(cos(a), 0)
        x, y = 0.185 * sin(a), 0.192 * cos(a)
        p.tube([(x, y, 0.31, 0.003, 0.003), (x * 1.06, y * 1.06, 0.31 + tall * 0.4, 0.022, 0.014), (x * 1.1, y * 1.1, 0.31 + tall, 0.002, 0.002)], sides=4, steps=1, mat="sigil", around=1)
    p.ball((0, 0.206, 0.268), 0.028, "sigil")
    finish(p, "korona")


def saddle_builder():
    """Siodło Budowniczych: ten sam kształt co zwykłe, ale z ciemnego kamienia i ze świecącymi żebrami."""
    p = Part("Saddle", empty("Saddleroot"))
    p.tube([(0, 0.42, 1.52, 0.815, 0.835), (0, 0.8, 1.59, 0.79, 0.81), (0, 1.22, 1.69, 0.68, 0.72)], sides=20, steps=3, mat="slab", around=3)
    for y, z, r in ((0.44, 1.525, 0.83), (0.82, 1.6, 0.805), (1.2, 1.685, 0.7)):
        p.tube([(0, y - 0.03, z, r, r + 0.02), (0, y + 0.03, z, r, r + 0.02)], sides=20, steps=1, mat="sigil", around=3)
    p.tube([(0, 0.5, 2.42, 0.3, 0.1), (0, 0.7, 2.38, 0.27, 0.07), (0, 1.0, 2.36, 0.22, 0.06), (0, 1.2, 2.44, 0.14, 0.09)], sides=12, steps=2, mat="slab", around=1)
    for s in (-1, 0, 1):  # trzy świecące odłamki przed jeźdźcem
        x, y = 0.16 * s, 1.26 - 0.05 * abs(s)
        p.tube([(x, y, 2.5, 0.01, 0.01), (x * 1.3, y + 0.03, 2.64, 0.045, 0.03), (x * 1.6, y + 0.06, 2.92 - 0.1 * abs(s), 0.005, 0.005)], sides=4, steps=1, mat="sigil", around=1)
    finish(p, "siodlo")


def stoneguard():
    """Kamienny strażnik: gładka, wysmukła postać bez twarzy, z jednym okiem i ostrzami zamiast dłoni."""
    skin = Skin("Rider", bones())
    skin.file = "stoneguard"
    whole = body(0.12, 0.23, 0.07, 0.09, 0.06)
    whole.add(limb([(0.02, 0, 0.1, 0.05, 0.06), (0.03, 0, 0.02, 0.13, 0.14), (0.02, 0, -0.12, 0.09, 0.09)], 2), 0.03, both=True)
    dress(skin, whole, "slab", 1500)
    head = Part("Head")
    head.tube([(0, 0.0, NECK - 0.02, 0.07, 0.08), (0, 0.03, NECK + 0.12, 0.14, 0.15), (0, 0.0, NECK + 0.27, 0.11, 0.13), (0, -0.08, NECK + 0.46, 0.015, 0.02)], sides=8, steps=2, mat="slab", around=1)
    head.ball((0, 0.17, NECK + 0.14), 0.05, "sigil", squash=0.7)
    line(head, [(0, 0.185, NECK + 0.2), (0, 0.15, NECK + 0.3), (0, 0.05, NECK + 0.41)], 0.014)
    ring(head, (0, -0.1, NECK + 0.2), 0.26, 0.014, 16)
    skin.part(head, "Head")
    chest = Part("Lines")
    ring(chest, (0, 0.17, 1.26), 0.07, 0.014, 10)
    for s in (-1, 1):
        line(chest, [(0.07 * s, 0.17, 1.27), (0.16 * s, 0.13, 1.33), (0.22 * s, 0.03, 1.4)], 0.013)
    line(chest, [(0, 0.17, 1.18), (0, 0.13, 1.0), (0, 0.11, 0.86)], 0.013)
    skin.part(chest, "Torso")
    blade = Part("Blade")  # ostrze wyrasta z przedramienia
    blade.tube([(0.02, 0, -0.42, 0.06, 0.05), (0.02, 0.03, -0.75, 0.05, 0.085), (0.02, 0.06, -1.12, 0.004, 0.006)], sides=4, steps=2, mat="slab", around=1)
    line(blade, [(0.02, 0.09, -0.5), (0.02, 0.12, -0.8), (0.02, 0.07, -1.1)], 0.012)
    skin.part(blade, "ForearmR", place)
    skin.build()


BUILDERS = [ruin_arch, ruin_arch_b, ruin_spire, ruin_plinth, ruin_crystal, ruin_stone, ruin_tablet, ruin_petal, ruin_dais, hat_builder, saddle_builder, stoneguard]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ in only:
            start(SLOTS)
            build()
            export(MODELS / f"{build.__name__}.glb")
