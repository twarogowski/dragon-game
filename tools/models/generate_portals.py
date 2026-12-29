"""Buduje siedem portali: wspólny jest krąg i dwanaście run, reszta zależy od miejsca.

Użycie: blender --background --factory-startup --python tools/models/generate_portals.py [-- nazwa ...]

Krąg stoi w płaszczyźnie X i Z Blendera, a przechodzi się przez niego wzdłuż Y. Środek otworu jest
na wysokości HUB, a sam otwór ma promień HOLE, więc jego dół leży równo z progiem.
Część Runes ma w kolorze wierzchołka numer runy, a części Wheel i Fan obraca gra.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, blob, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["stone", "mossy", "basalt", "ice", "snow", "turf", "leaf", "foliage", "wood", "timber", "rope", "bone", "gold", "iron",
         "lava", "flame", "cloth", "dark", "glow", "rune"]
HOLE, HUB = 6.0, 5.95
# Runy z kresek w kwadracie -1..1: początek i koniec każdej kreski.
RUNES = [
    [(-0.5, -1, -0.5, 1), (-0.5, 1, 0.5, 0.4), (-0.5, 0.3, 0.5, -0.3)],
    [(-0.6, -1, -0.6, 1), (0.6, -1, 0.6, 0.4), (-0.6, 1, 0.6, 0.4)],
    [(-0.4, -1, -0.4, 1), (-0.4, 0.6, 0.6, 0), (0.6, 0, -0.4, -0.6)],
    [(0, -1, 0, 1), (0, 1, 0.7, 0.4), (0, 1, -0.7, 0.4)],
    [(-0.5, -1, -0.5, 1), (-0.5, 1, 0.5, 0.5), (0.5, 0.5, -0.5, 0), (-0.5, 0, 0.6, -1)],
    [(0.5, 1, -0.5, 0), (-0.5, 0, 0.5, -1)],
    [(-0.7, -1, 0.7, 1), (0.7, -1, -0.7, 1)],
    [(-0.6, -1, -0.6, 1), (0.6, -1, 0.6, 1), (-0.6, 0.4, 0.6, -0.4)],
    [(0, -1, 0, 1), (-0.6, 0.5, 0.6, -0.1)],
    [(0.1, 1, -0.5, 0.3), (-0.5, 0.3, 0.5, -0.3), (0.5, -0.3, -0.1, -1)],
    [(0, -1, 0, 1), (0, 0.2, 0.7, 1), (0, 0.2, -0.7, 1)],
    [(0, 1, 0.7, 0.2), (0.7, 0.2, 0, -0.5), (0, -0.5, -0.7, 0.2), (-0.7, 0.2, 0, 1), (0, -0.5, 0.6, -1), (0, -0.5, -0.6, -1)],
]


def spot(a, r, y=0.0):
    """Punkt na kręgu; kąt 0 to szczyt, a rośnie w prawo."""
    return Vector((r * sin(a), y, HUB + r * cos(a)))


def block(p, c, mat):
    """Bryła o ośmiu rogach i ostrych krawędziach: najpierw cztery z przodu, potem te same z tyłu."""
    for ids in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        base, q = len(p.verts), [Vector(c[i]) for i in ids]
        p.verts += q
        wide, tall = (q[1] - q[0]).length / 2.2, (q[2] - q[1]).length / 2.2
        p.face([base, base + 1, base + 2, base + 3], [(0, 0), (wide, 0), (wide, tall), (0, tall)], mat)


def segment(p, a, half, near, far, deep, mat, push=0.0, tilt=0.0):
    """Klin kręgu wokół kąta a."""
    sides = [(a - half + tilt, near), (a + half + tilt, near), (a + half - tilt, far), (a - half - tilt, far)]
    block(p, [spot(t, r + push, y) for y in (deep, -deep) for t, r in sides], mat)


def hoop(p, r, thick, mat, y=0.0, sides=6, steps=40):
    p.tube([(*spot(2 * pi * k / steps, r, y), thick, thick) for k in range(steps + 1)], sides=sides, steps=1, mat=mat, around=1)


def sill(p, mat, wide=6.6, deep=2.6, seed=1):
    """Próg z płyt wpuszczonych w ziemię, bo grunt bywa pochyły."""
    rng = random.Random(seed)
    count = 7
    for i in range(count):
        x0, x1 = -wide + 2 * wide * i / count + 0.05, -wide + 2 * wide * (i + 1) / count - 0.05
        d, top = deep + rng.uniform(-0.35, 0.35), rng.uniform(0.02, 0.09)
        block(p, [(x0, d, -4.2), (x1, d, -4.2), (x1, d, top), (x0, d, top), (x0, -d, -4.2), (x1, -d, -4.2), (x1, -d, top), (x0, -d, top)], mat)
    for s in (1, -1):  # podjazd, który chowa się w ziemi; taki sam ma przeszkoda w grze
        front, back = (9.5, -3.0), (2.55, 0.03)
        c = [(-wide, front[0] * s, -4.2), (wide, front[0] * s, -4.2), (wide, front[0] * s, front[1]), (-wide, front[0] * s, front[1]),
             (-wide, back[0] * s, -4.2), (wide, back[0] * s, -4.2), (wide, back[0] * s, back[1]), (-wide, back[0] * s, back[1])]
        block(p, c if s > 0 else [c[i] for i in (1, 0, 3, 2, 5, 4, 7, 6)], mat)


def runes(root, r=6.75, deep=0.86, size=0.5):
    """Dwanaście run z przodu i z tyłu. Numer runy trafia do czerwonej składowej koloru."""
    p = Part("Runes", root)
    p.shades = []
    for k in range(12):
        a = 2 * pi * (k + 0.5) / 12
        out, side = Vector((sin(a), 0, cos(a))), Vector((cos(a), 0, -sin(a)))
        for face in (1, -1):
            for x0, y0, x1, y1 in RUNES[k]:
                one, two = (spot(a, r, face * deep) + side * x * size * face * -1 + out * y * size for x, y in ((x0, y0), (x1, y1)))
                along = (two - one).normalized()
                flat = along.cross(Vector((0, face, 0))) * 0.1
                one, two, base = one - along * 0.05, two + along * 0.05, len(p.verts)
                p.verts += [one - flat, one + flat, two + flat, two - flat]
                p.shades += [((k + 0.5) / 12, 1, 1, 1)] * 4
                p.face([base, base + 1, base + 2, base + 3], [(0, 0), (1, 0), (1, 1), (0, 1)], "rune")
    p.build()


def petals(p, x, y, z, rng, mat="glow", r=0.16):
    r *= rng.uniform(0.7, 1.2)
    p.tube([(x, y, z - r * 0.6, 0.02, 0.02), (x, y, z, r, r), (x, y, z + r * 0.6, 0.02, 0.02)], sides=5, steps=1, mat=mat, around=1)


def big_leaf(p, at, way, long, rng):
    """Szeroki liść, który wygina się ku ziemi i jest złożony wzdłuż nerwu."""
    way = way.normalized()
    side = way.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 0.1 else Vector((1, 0, 0))
    up = side.cross(way)
    rows = []
    for t, w in ((0.0, 0.06), (0.35, 0.3), (0.7, 0.24), (1.0, 0.01)):
        middle = at + way * long * t - Vector((0, 0, 0.55 * long * t * t))
        rows.append([middle - side * w * long * 0.62 + up * w * 0.4, middle, middle + side * w * long * 0.62 + up * w * 0.4])
    for face in (1, -1):
        for i in range(3):
            for j in (0, 1):
                base = len(p.verts)
                quad = [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
                p.verts += quad if face > 0 else quad[::-1]
                v = [(j * 0.5, i / 3), (j * 0.5 + 0.5, i / 3), (j * 0.5 + 0.5, (i + 1) / 3), (j * 0.5, (i + 1) / 3)]
                p.face([base, base + 1, base + 2, base + 3], v if face > 0 else v[::-1], "leaf")


# --- portale ----------------------------------------------------------------------
def stone_dragon(p, s):
    """Kamienny smok, który siedzi przy kręgu i patrzy na przechodzących."""
    x = 7.9 * s
    block(p, [(x - 1.25, 1.95, -4.2), (x + 1.25, 1.95, -4.2), (x + 1.15, 1.85, 0.12), (x - 1.15, 1.85, 0.12),
              (x - 1.25, -1.95, -4.2), (x + 1.25, -1.95, -4.2), (x + 1.15, -1.85, 0.12), (x - 1.15, -1.85, 0.12)], "mossy")
    p.tube([(x + 0.2 * s, -0.9, 0.0, 1.0, 0.9), (x, -0.2, 0.9, 1.05, 1.0), (x - 0.1 * s, 0.35, 2.0, 0.8, 0.85), (x, 0.4, 3.0, 0.5, 0.5),
            (x, 0.9, 3.9, 0.4, 0.42), (x - 0.05 * s, 1.5, 4.35, 0.42, 0.4), (x - 0.1 * s, 2.3, 4.2, 0.27, 0.22), (x - 0.12 * s, 2.75, 4.1, 0.16, 0.13)],
           sides=9, steps=2, mat="stone")
    for t in (-1, 1):
        p.cone((x + 0.22 * t, 1.25, 4.65), (x + 0.5 * t, 0.35, 5.35), 0.15, "bone")
        p.tube([(x + 0.55 * t, 0.7, 1.5, 0.3, 0.3), (x + 0.65 * t, 1.25, 0.7, 0.24, 0.24), (x + 0.6 * t, 1.6, 0.1, 0.32, 0.2)], sides=6, steps=2, mat="stone")
        p.ball((x + 0.27 * t, 1.75, 4.48), 0.09, "glow")
        wing = [(x + 0.5 * t, -0.4, 2.2), (x + 1.0 * t, -0.9, 4.6), (x + 1.5 * t, -1.9, 3.7), (x + 1.45 * t, -2.2, 2.4), (x + 0.9 * t, -1.8, 1.0)]
        for side in (0.06, -0.06):
            base = len(p.verts)
            p.verts += [Vector(v) + Vector((side, 0, 0)) for v in wing]
            ids = [base + i for i in range(5)]
            p.face(ids if side * t > 0 else ids[::-1], [(0, 0), (0, 1), (0.6, 0.8), (1, 0.5), (0.8, 0)], "stone")
    for k in range(6):
        t = k / 5
        p.cone((x, 0.75 - 1.1 * t, 4.5 - 2.9 * t), (x, 0.2 - 1.3 * t, 4.95 - 2.9 * t), 0.15, "stone")


def portal_meadow(p, root, rng):
    sill(p, "mossy", seed=3)
    for k in range(16):
        a = 2 * pi * k / 16 + rng.uniform(-0.03, 0.03)
        if k == 2:  # pęknięty głaz
            segment(p, a - 0.1, 0.098, 6.02, 7.6, 0.74, "mossy", tilt=0.02)
            segment(p, a + 0.1, 0.096, 6.05, 7.35, 0.72, "mossy", push=0.05, tilt=-0.03)
            continue
        segment(p, a, rng.uniform(0.185, 0.2), 6.0, rng.uniform(7.45, 8.0), rng.uniform(0.72, 0.83), "mossy", tilt=rng.uniform(-0.03, 0.03))
    for k in range(-3, 4):  # darń na górnych głazach
        blob(p, spot(k * 0.3 + rng.uniform(-0.05, 0.05), 7.72), rng.uniform(0.5, 0.8), "turf", rng, 0.45)
    for s in (-1, 1):
        stone_dragon(p, s)
    for _ in range(26):
        x, y = rng.uniform(5.2, 8.4) * rng.choice((-1, 1)), rng.uniform(-2.4, 2.6)
        p.cone((x, y, -1.6), (x + rng.uniform(-0.1, 0.1), y, 0.45), 0.05, "leaf")
        petals(p, x, y, 0.5, rng)
    runes(root)


def portal_volcano(p, root, rng):
    sill(p, "basalt", seed=5)
    hoop(p, 6.72, 0.52, "lava", sides=6)
    for k in range(18):  # bazaltowe bloki, między którymi świeci lawa
        a = 2 * pi * k / 18
        segment(p, a, 0.152, 6.02, rng.uniform(7.4, 8.3), rng.uniform(0.74, 0.84), "basalt", tilt=rng.uniform(-0.025, 0.025))
    for k in range(-4, 5):
        a = k * 0.26 + 0.1
        p.tube([(*spot(a, 7.4, 0.1), 0.42, 0.42), (*spot(a, rng.uniform(8.2, 9.3), 0.1), 0.1, 0.1)], sides=5, steps=1, mat="basalt")
    for s in (-1, 1):  # słupy z maskami tiki i miską ognia
        x = 8.6 * s
        p.tube([(x, 0, -4.2, 0.85, 0.85), (x, 0, 1.2, 0.8, 0.8), (x, 0, 3.6, 0.95, 0.95), (x, 0, 4.0, 0.7, 0.7)], sides=8, steps=1, mat="wood")
        for t in (-1, 1):
            p.ball((x + 0.36 * t, 0.82, 3.0), 0.24, "bone")
            p.ball((x + 0.36 * t, 0.99, 3.0), 0.11, "glow")
            block(p, [(x + 0.36 * t - 0.33, 1.0, 3.3), (x + 0.36 * t + 0.33, 1.0, 3.3), (x + 0.36 * t + 0.33, 1.0, 3.5), (x + 0.36 * t - 0.33, 1.0, 3.5),
                      (x + 0.36 * t - 0.33, 0.5, 3.3), (x + 0.36 * t + 0.33, 0.5, 3.3), (x + 0.36 * t + 0.33, 0.5, 3.5), (x + 0.36 * t - 0.33, 0.5, 3.5)], "cloth")
        p.cone((x, 0.7, 2.9), (x, 1.35, 2.2), 0.2, "wood")
        block(p, [(x - 0.55, 0.95, 1.3), (x + 0.55, 0.95, 1.3), (x + 0.55, 0.95, 1.85), (x - 0.55, 0.95, 1.85),
                  (x - 0.55, 0.5, 1.3), (x + 0.55, 0.5, 1.3), (x + 0.55, 0.5, 1.85), (x - 0.55, 0.5, 1.85)], "dark")
        for i in range(5):
            p.cone((x - 0.42 + 0.21 * i, 0.98, 1.85), (x - 0.42 + 0.21 * i, 1.0, 1.5), 0.09, "bone")
        p.tube([(x, 0, 4.0, 0.5, 0.5), (x, 0, 4.4, 1.0, 1.0), (x, 0, 4.5, 0.85, 0.85)], sides=10, steps=1, mat="basalt")
        for i in range(5):
            b = i * 2 * pi / 5
            p.cone((x + 0.35 * sin(b), 0.35 * cos(b), 4.45), (x + 0.15 * sin(b), 0.15 * cos(b), rng.uniform(5.1, 5.7)), 0.28, "flame", bend=(0.12, 0.05, 0))
    runes(root, deep=0.88)


def portal_ice(p, root, rng):
    sill(p, "ice", seed=7)
    hoop(p, 6.75, 0.74, "ice", sides=7, steps=30)
    for k in range(34):  # kły na zewnątrz, najdłuższe u góry
        a = 2 * pi * k / 34 + rng.uniform(-0.05, 0.05)
        if abs(a - pi) < 0.75:
            continue
        long = rng.uniform(0.9, 1.7) + 1.5 * max(cos(a), 0) * rng.uniform(0.4, 1)
        y = rng.uniform(-0.35, 0.35)
        lean = rng.uniform(-0.1, 0.1)
        p.tube([(*spot(a, 6.9, y), 0.46, 0.46), (*spot(a + lean * 0.4, 6.9 + long * 0.6, y * 1.4), 0.3, 0.3), (*spot(a + lean, 6.9 + long, y * 1.8), 0.02, 0.02)],
               sides=5, steps=1, mat="ice", around=1)
    for k in range(-6, 7):  # sople u góry otworu
        a = k * 0.12 + rng.uniform(-0.03, 0.03)
        top = spot(a, 6.2, rng.uniform(-0.3, 0.3))
        p.cone(top, top - Vector((0, 0, rng.uniform(0.5, 1.15))), 0.13, "ice")
    for k in range(-3, 4):
        blob(p, spot(k * 0.3, 7.35), rng.uniform(0.45, 0.65), "snow", rng, 0.5)
    for s in (-1, 1):  # kamienie wikingów w zaspach
        x = 8.7 * s
        block(p, [(x - 0.95, 0.35, -4), (x + 0.95, 0.35, -4), (x + 0.6, 0.3, 3.1), (x - 0.75, 0.3, 3.6),
                  (x - 0.95, -0.35, -4), (x + 0.95, -0.35, -4), (x + 0.6, -0.3, 3.1), (x - 0.75, -0.3, 3.6)], "stone")
        for i in range(3):
            z = 0.9 + 0.75 * i
            for t in (-1, 1):
                block(p, [(x + 0.3 * t - 0.06, 0.4, z), (x + 0.3 * t + 0.06, 0.4, z), (x + 0.06, 0.4, z + 0.5), (x - 0.06, 0.4, z + 0.5),
                          (x + 0.3 * t - 0.06, 0.2, z), (x + 0.3 * t + 0.06, 0.2, z), (x + 0.06, 0.2, z + 0.5), (x - 0.06, 0.2, z + 0.5)], "glow")
        for _ in range(4):
            blob(p, (x + rng.uniform(-1.3, 1.3), rng.uniform(-1, 1), -0.1), rng.uniform(0.6, 1.0), "snow", rng, 0.5)
        for i in range(4):
            b = rng.uniform(-0.5, 0.5)
            p.tube([(x + 1.3 * s + b, b, -0.3, 0.3, 0.3), (x + (1.5 + 0.4 * i) * s, b * 2, rng.uniform(1.2, 2.6), 0.02, 0.02)], sides=5, steps=1, mat="ice", around=1)
    runes(root, deep=0.76)


def cog(part, r, deep, teeth, mat="gold", spokes=5):
    """Koło zębate w płaszczyźnie X i Z, ze środkiem w początku części."""
    ring = [(r * sin(2 * pi * k / 36), 0, r * cos(2 * pi * k / 36), r * 0.09, deep) for k in range(37)]
    part.tube(ring, sides=4, steps=1, mat=mat, around=1)
    for k in range(teeth):
        a, w = 2 * pi * k / teeth, pi / teeth * 0.5
        corner = [(a - w, r * 1.02), (a + w, r * 1.02), (a + w * 0.7, r * 1.02 + 0.42), (a - w * 0.7, r * 1.02 + 0.42)]
        block(part, [(q * sin(t), y, q * cos(t)) for y in (deep, -deep) for t, q in corner], mat)
    for k in range(spokes):
        a = 2 * pi * k / spokes
        part.tube([(0, 0, 0, 0.13, 0.13), (r * sin(a), 0, r * cos(a), 0.1, 0.1)], sides=5, steps=1, mat="iron", around=1)
    if spokes:
        part.tube([(0, -deep * 1.6, 0, 0.3, 0.3), (0, deep * 1.6, 0, 0.3, 0.3)], sides=10, steps=1, mat=mat, around=1)


def portal_autumn(p, root, rng):
    sill(p, "stone", seed=9)
    for k in range(20):  # równa krasnoludzka robota: na przemian szerokie i wąskie ciosy
        wide = k % 2 == 0
        segment(p, 2 * pi * k / 20, 0.153, 6.0, 7.75 if wide else 7.45, 0.86 if wide else 0.72, "stone")
        if wide:
            c = spot(2 * pi * k / 20, 7.4)
            for y in (0.9, -0.9):
                p.ball((c.x, y, c.z), 0.13, "gold")
    hoop(p, 6.08, 0.13, "gold", y=0.72, sides=5)
    hoop(p, 6.08, 0.13, "gold", y=-0.72, sides=5)
    wheel = Part("Wheel", root, (0, -1.25, HUB))
    cog(wheel, 7.9, 0.16, 40, spokes=0)
    wheel.build()
    for i, (x, z, r, teeth) in enumerate(((-9.75, 2.6, 1.55, 12), (9.7, 3.6, 1.45, 11), (10.6, 0.95, 1.15, 9))):
        small = Part(f"Wheel{i + 2}", root, (x, -1.25, z))
        cog(small, r, 0.16, teeth)
        small.build()
        p.tube([(x, -1.7, z, 0.12, 0.12), (x, -0.2, z, 0.12, 0.12)], sides=8, steps=1, mat="iron")
    for s in (-1, 1):  # wieżyczki trzymające osie, z lampami
        x = 9.4 * s
        block(p, [(x - 1.3, 0.6, -4.2), (x + 1.3, 0.6, -4.2), (x + 1.0, 0.45, 4.6), (x - 1.0, 0.45, 4.6),
                  (x - 1.3, -0.8, -4.2), (x + 1.3, -0.8, -4.2), (x + 1.0, -0.6, 4.6), (x - 1.0, -0.6, 4.6)], "stone")
        block(p, [(x - 1.2, 0.65, 4.6), (x + 1.2, 0.65, 4.6), (x + 1.2, 0.65, 4.95), (x - 1.2, 0.65, 4.95),
                  (x - 1.2, -0.8, 4.6), (x + 1.2, -0.8, 4.6), (x + 1.2, -0.8, 4.95), (x - 1.2, -0.8, 4.95)], "gold")
        p.tube([(x, 0, 4.95, 0.4, 0.4), (x, 0, 5.7, 0.4, 0.4)], sides=8, steps=1, mat="glow")
        p.tube([(x, 0, 5.7, 0.62, 0.62), (x, 0, 6.25, 0.05, 0.05)], sides=8, steps=1, mat="gold")
        for z in (0.9, 2.1, 3.3):  # młoty i romby na ścianie
            block(p, [(x, 0.68, z - 0.35), (x + 0.3, 0.68, z), (x, 0.68, z + 0.35), (x - 0.3, 0.68, z),
                      (x, 0.4, z - 0.35), (x + 0.3, 0.4, z), (x, 0.4, z + 0.35), (x - 0.3, 0.4, z)], "gold")
    runes(root, deep=0.9)


def portal_jungle(p, root, rng):
    sill(p, "mossy", seed=11)
    hoop(p, 6.62, 0.4, "wood", sides=7, steps=32)
    for s in (-1, 1):  # dwa drzewa, które oplatają krąg i spotykają się u góry
        for turn, thick in ((0.0, 0.62), (2.1, 0.42), (4.2, 0.34)):
            way = []
            for k in range(15):
                t = k / 14
                a = s * (pi * 0.86 * (1 - t) - 0.12)
                twist = turn + t * 9 * s
                r = 6.85 + 0.42 * cos(twist) + (0.8 * (1 - t) ** 3)
                w = thick * (1.25 - 0.75 * t)
                way.append((*spot(a, r, 0.5 * sin(twist)), w, w))
            p.tube(way, sides=7, steps=2, mat="wood")
        for k in range(6):  # korzenie
            b = pi * (0.1 + 0.16 * k)
            x = 5.2 * s
            p.tube([(x, 0, 1.4, 0.45, 0.45), (x + 1.6 * sin(b) * s + 0.8 * s, 1.7 * cos(b), 0.45, 0.3, 0.3), (x + 3.3 * sin(b) * s + s, 3.0 * cos(b), -0.5, 0.1, 0.1)],
                   sides=6, steps=3, mat="wood")
    for k in range(12):  # korona: gęstwina, a z niej na wszystkie strony wielkie liście
        a = rng.uniform(-1.05, 1.05)
        blob(p, spot(a, rng.uniform(7.3, 8.0), rng.uniform(-0.8, 0.8)), rng.uniform(0.7, 1.15), "foliage", rng, 0.7)
    for k in range(34):
        a = rng.uniform(-1.35, 1.35)
        start_at = spot(a, rng.uniform(7.0, 8.1), rng.uniform(-0.7, 0.7))
        big_leaf(p, start_at, Vector((sin(a) + rng.uniform(-0.8, 0.8), rng.uniform(-1.2, 1.2), cos(a) * 0.9 + 0.1)), rng.uniform(1.3, 2.5), rng)
    for k in range(11):  # liany z kwiatami
        a = rng.uniform(-1.0, 1.0)
        top = spot(a, 6.35, rng.choice((-0.6, 0.6)))
        long = rng.uniform(1.0, 2.6) * (1.2 - abs(a) * 0.5)
        p.tube([(*top, 0.05, 0.05), (top.x + 0.15, top.y, top.z - long * 0.5, 0.045, 0.045), (top.x, top.y, top.z - long, 0.03, 0.03)], sides=4, steps=2, mat="leaf")
        petals(p, top.x, top.y, top.z - long, rng, r=0.2)
    for k in range(22):
        a = rng.uniform(-2.3, 2.3)
        c = spot(a, rng.uniform(6.9, 7.5), rng.choice((-0.75, 0.75)))
        petals(p, *c, rng, r=0.2)
    runes(root, r=6.62, deep=0.98, size=0.36)


def portal_swamp(p, root, rng):
    sill(p, "mossy", seed=13)
    for turn, thick, wild in ((0.0, 0.55, 0.3), (1.6, 0.42, 0.42), (3.1, 0.36, 0.5), (4.6, 0.3, 0.55)):  # splątane korzenie
        way = []
        for k in range(29):
            a = 2 * pi * k / 28
            twist = turn + 5 * a
            bump = 0.18 * sin(3 * a + turn) if 0 < k < 28 else 0
            w = thick * (1 + 0.22 * sin(7 * a + turn))
            way.append((*spot(a, 6.95 + wild * cos(twist) + bump, wild * 1.3 * sin(twist)), w, w))
        p.tube(way, sides=6, steps=2, mat="wood")
    for k in range(15):  # suche gałęzie
        a = rng.uniform(-1.9, 1.9)
        long = rng.uniform(1.0, 2.7)
        y = rng.uniform(-0.8, 0.8)
        b = a + rng.uniform(-0.25, 0.25)
        p.tube([(*spot(a, 7.2, y * 0.4), 0.24, 0.24), (*spot(b, 7.2 + long * 0.55, y), 0.13, 0.13), (*spot(b + rng.uniform(-0.2, 0.2), 7.2 + long, y * 1.6), 0.02, 0.02)],
               sides=5, steps=2, mat="wood")
    for s in (-1, 1):  # żebra wielkiego stwora
        for k in range(4):
            y = 1.9 - 1.25 * k
            x = 8.3 * s
            p.tube([(x + 1.3 * s, y, -3.0, 0.24, 0.24), (x + 1.7 * s, y, 1.5, 0.21, 0.21), (x + 0.9 * s, y + 0.1, 3.3 - 0.3 * k, 0.14, 0.14), (x - 0.4 * s, y + 0.2, 4.0 - 0.4 * k, 0.03, 0.03)],
                   sides=6, steps=3, mat="bone")
    top = spot(0, 7.7)  # czaszka na szczycie
    p.tube([(0, -0.75, top.z + 0.35, 0.3, 0.25), (0, -0.3, top.z + 0.5, 0.72, 0.62), (0, 0.45, top.z + 0.4, 0.66, 0.5), (0, 1.2, top.z + 0.1, 0.42, 0.28), (0, 1.75, top.z, 0.3, 0.18)],
           sides=10, steps=2, mat="bone")
    for t in (-1, 1):
        p.ball((0.42 * t, 0.72, top.z + 0.55), 0.2, "glow")
        p.cone((0.5 * t, -0.2, top.z + 0.8), (1.7 * t, -0.5, top.z + 1.8), 0.22, "bone", bend=(0.3 * t, 0, -0.2))
        for i in range(3):
            p.cone((0.26 * t, 1.1 + 0.25 * i, top.z - 0.1), (0.27 * t, 1.12 + 0.25 * i, top.z - 0.45), 0.07, "bone")
    for k in range(20):  # świecące grzyby
        if k < 12:
            a = rng.uniform(0.9, 2.5) * rng.choice((-1, 1))
            c = spot(a, 7.45, rng.uniform(-0.6, 0.8))
        else:
            c = Vector((rng.uniform(6.6, 10) * rng.choice((-1, 1)), rng.uniform(-2.4, 2.8), -0.1))
        h, r = rng.uniform(0.35, 0.8), rng.uniform(0.2, 0.42)
        p.tube([(*c, 0.09, 0.09), (c.x, c.y, c.z + h, 0.07, 0.07)], sides=5, steps=1, mat="bone", around=1)
        p.tube([(c.x, c.y, c.z + h - 0.05, r, r), (c.x, c.y, c.z + h + r * 0.45, r * 0.7, r * 0.7), (c.x, c.y, c.z + h + r * 0.7, 0.02, 0.02)], sides=8, steps=1, mat="glow", around=1)
    runes(root, r=6.95, deep=1.08, size=0.38)


def portal_sky(p, root, rng):
    for k in range(16):  # obręcz z belek na zakład
        a = 2 * pi * k / 16
        segment(p, a, 0.205, 6.0, 7.35, 0.42 if k % 2 else 0.55, "timber", tilt=0.012)
        c = 2 * pi * (k + 0.5) / 16
        for y in (0.6, -0.6):  # mosiężne okucia na łączeniach
            q = [spot(c - 0.05, 6.0, y), spot(c + 0.05, 6.0, y), spot(c + 0.05, 7.42, y), spot(c - 0.05, 7.42, y)]
            back = [v * 1.0 - Vector((0, 0.12 * (1 if y > 0 else -1), 0)) for v in q]
            block(p, q + back if y > 0 else back + q, "gold")
    hoop(p, 7.5, 0.13, "rope", y=0.25, sides=5)
    hoop(p, 7.5, 0.13, "rope", y=-0.25, sides=5)
    for s in (-1, 1):
        for y in (1.7, -1.7):  # zastrzały
            p.tube([(7.0 * s, 0.4 * y / 1.7, 6.3, 0.2, 0.2), (7.9 * s, y, -0.2, 0.24, 0.24)], sides=5, steps=1, mat="timber", around=1)
        p.tube([(7.9 * s, -2.0, 0.15, 0.24, 0.24), (7.9 * s, 2.0, 0.15, 0.24, 0.24)], sides=5, steps=1, mat="timber", around=1)
        p.tube([(5.2 * s, 0, 11.0, 0.14, 0.14), (7.2 * s, 0, 12.4, 0.1, 0.1)], sides=6, steps=1, mat="timber", around=1)
        fan = Part("FanL" if s < 0 else "FanR", root, (7.35 * s, 0.35, 12.5))
        fan.tube([(0, -0.35, 0, 0.18, 0.18), (0, 0.25, 0, 0.2, 0.2), (0, 0.5, 0, 0.04, 0.04)], sides=8, steps=1, mat="gold", around=1)
        for k in range(4):
            a = pi / 2 * k
            u, v = Vector((sin(a), 0, cos(a))), Vector((cos(a), 0, -sin(a)))
            quad = [u * 0.2 - v * 0.08, u * 0.2 + v * 0.08, u * 1.45 + v * 0.36 + Vector((0, 0.16, 0)), u * 1.45 - v * 0.16 - Vector((0, 0.1, 0))]
            for flip in (False, True):
                base = len(fan.verts)
                fan.verts += quad
                ids = [base, base + 1, base + 2, base + 3]
                fan.face(ids[::-1] if flip else ids, [(0, 0), (0.3, 0), (0.3, 1), (0, 1)], "cloth")
        fan.build()
        p.ball((8.1 * s, 0, 5.4), 0.36, "glow")  # lampiony
        p.tube([(7.2 * s, 0, 6.6, 0.07, 0.07), (8.1 * s, 0, 6.5, 0.05, 0.05), (8.1 * s, 0, 5.7, 0.03, 0.03)], sides=5, steps=2, mat="iron")
    for k in range(-5, 6):  # chorągiewki
        a = k * 0.16
        q, r = spot(a - 0.055, 7.55), spot(a + 0.055, 7.55)
        tip = spot(a, 8.5)
        for flip in (False, True):
            base = len(p.verts)
            p.verts += [q, r, tip]
            ids = [base, base + 1, base + 2]
            p.face(ids[::-1] if flip else ids, [(0, 0), (0.4, 0), (0.2, 0.5)], "cloth" if k % 2 else "glow")
    runes(root, r=6.68, deep=0.6, size=0.4)


LOOKS = {  # nierówności powierzchni dla wybranych materiałów
    portal_meadow: {"mossy": 0.14, "turf": 0.1, "stone": 0.05},
    portal_volcano: {"basalt": 0.13, "wood": 0.05},
    portal_ice: {"ice": 0.08, "snow": 0.1, "stone": 0.06},
    portal_autumn: {"stone": 0.03},
    portal_jungle: {"wood": 0.09, "leaf": 0.22, "mossy": 0.14},
    portal_swamp: {"wood": 0.14, "bone": 0.05, "mossy": 0.14},
    portal_sky: {"timber": 0.03},
}

if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in LOOKS]
    for build, rough in LOOKS.items():
        if build.__name__ not in only:
            continue
        start(SLOTS)
        root = empty("Root")
        frame = Part("Frame", root)
        build(frame, root, random.Random(build.__name__))
        natural(frame, build.__name__, small=rough)
        frame.build()
        export(MODELS / f"{build.__name__}.glb")
