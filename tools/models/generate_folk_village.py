"""Buduje domy i sprzęty elfów i krasnoludów; pełna lista jest w BUILDERS na końcu pliku.

Użycie: blender --background --factory-startup --python tools/models/generate_folk_village.py [-- nazwa ...]
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from generate_village import SLOTS, box, leaf, make, posts, roof  # noqa: E402

ALL_SLOTS = [*SLOTS, "gold", "lava", "ice"]


def ring(p, z, r, thick, mat, sides=20, y=0.0):
    p.tube([(r * sin(2 * pi * k / sides), y + r * cos(2 * pi * k / sides), z, thick, thick) for k in range(sides + 1)],
           sides=5, steps=1, mat=mat, around=1)


def lantern(p, x, y, z, drop):
    """Świecąca kula na sznurku."""
    p.tube([(x, y, z, 0.02, 0.02), (x, y, z - drop, 0.02, 0.02)], sides=4, steps=1, mat="wood")
    p.ball((x, y, z - drop - 0.14), 0.16, "flame")
    p.cone((x, y, z - drop - 0.02), (x, y, z - drop + 0.18), 0.15, "gold")


def slab(p, low, high, inset, mat):
    """Kamienny blok, którego ściany schylają się do środka."""
    base = len(p.verts)
    box(p, low, high, mat)
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, 0))
    for v in p.verts[base + 4 : base + 8]:
        v.x -= inset if v.x > middle.x else -inset
        v.y -= inset if v.y > middle.y else -inset


def round_door(p, y, r, low, frame, mat="wood"):
    """Okrągłe drzwi w ścianie zwróconej w stronę +Y."""
    for depth, radius, colour in ((0.16, r * 1.2, frame), (0.24, r, mat)):
        p.tube([(0, y - 0.1, low + r, radius, radius), (0, y + depth, low + r, radius, radius)], sides=16, steps=1, mat=colour, around=2)
    p.ball((r * 0.55, y + 0.28, low + r), 0.08, "gold")


# --- elfy -----------------------------------------------------------------------
def treehouse(p):
    """Dom elfów na wielkim drzewie: kręte schody, taras z lampionami i korona liści."""
    rng = random.Random("treehouse")
    p.tube([(0, 0, -1.0, 2.0, 2.0), (0, 0, 0.0, 1.55, 1.55), (0.05, 0, 1.4, 1.1, 1.1), (0, 0.1, 4.0, 0.95, 0.95),
            (-0.1, 0, 7.5, 0.8, 0.8), (0.1, 0, 10.5, 0.45, 0.45)], sides=12, steps=3, mat="wood", around=3)
    for k in range(6):  # korzenie
        a = 2 * pi * (k + rng.uniform(-0.2, 0.2)) / 6
        x, y, far = sin(a), cos(a), rng.uniform(2.4, 3.2)
        p.tube([(0.7 * x, 0.7 * y, 1.3, 0.4, 0.4), (1.5 * x, 1.5 * y, 0.35, 0.32, 0.34), (far * x, far * y, -0.5, 0.12, 0.12)],
               sides=7, steps=3, mat="wood", around=1)
    for k in range(17):  # kręte schody
        a = 0.5 + 2 * pi * 1.25 * k / 17
        x, y, z = sin(a), cos(a), 0.3 + 0.265 * k
        p.tube([(0.7 * x, 0.7 * y, z, 0.24, 0.05), (2.25 * x, 2.25 * y, z + 0.02, 0.3, 0.05)], sides=6, steps=1, mat="plank", around=1)
        if k % 2:
            p.tube([(2.2 * x, 2.2 * y, z, 0.035, 0.035), (2.2 * x, 2.2 * y, z + 0.9, 0.03, 0.03)], sides=4, steps=1, mat="wood")
    p.tube([(0, 0, 4.6, 2.9, 2.9), (0, 0, 4.72, 3.7, 3.7), (0, 0, 4.86, 3.7, 3.7)], sides=20, steps=1, mat="plank", around=6)
    for k in range(6):  # podpory tarasu
        a = 2 * pi * (k + 0.5) / 6
        p.tube([(0.75 * sin(a), 0.75 * cos(a), 3.0, 0.15, 0.15), (2.9 * sin(a), 2.9 * cos(a), 4.65, 0.11, 0.11)], sides=6, steps=2, mat="wood", around=1)
    for k in range(14):  # balustrada
        a = 2 * pi * k / 14
        p.tube([(3.55 * sin(a), 3.55 * cos(a), 4.8, 0.05, 0.05), (3.6 * sin(a), 3.6 * cos(a), 5.65, 0.04, 0.04)], sides=5, steps=1, mat="wood")
    ring(p, 5.62, 3.6, 0.06, "wood")
    ring(p, 5.25, 3.57, 0.035, "leaf")
    p.tube([(0, 0, 4.8, 2.15, 2.15), (0, 0, 7.1, 2.35, 2.35)], sides=14, steps=1, mat="plank", around=5)
    p.tube([(0, 0, 6.95, 3.2, 3.2), (0, 0, 7.15, 2.9, 2.9), (0, 0, 8.1, 1.75, 1.75), (0, 0, 9.4, 0.9, 0.9)], sides=14, steps=2, mat="leaf", around=6)
    for k in range(20):  # postrzępiony okap
        a = 2 * pi * k / 20
        leaf(p, (2.8 * cos(a), 2.8 * sin(a), 7.12), a, 0.95, 0.42, 0.75)
    for x, mat, wide, tall in ((0, "gold", 0.66, 1.85), (0, "wood", 0.55, 1.72)):  # łukowe drzwi
        depth = 2.5 if mat == "gold" else 2.57
        p.tube([(x, depth - 0.6, 4.85 + tall / 2, wide, tall / 2), (x, depth, 4.85 + tall / 2, wide, tall / 2)], sides=14, steps=1, mat=mat, around=1)
    for a in (0.75, -0.75, 1.7, -1.7, 2.7, -2.7):  # świecące okna
        p.ball((2.13 * sin(a), 2.13 * cos(a), 6.05), 0.33, "flame")
    for k in range(6):
        a = 2 * pi * (k + 0.25) / 6
        lantern(p, 3.45 * sin(a), 3.45 * cos(a), 4.65, 0.5 + 0.35 * (k % 3))
    for k in range(8):  # korona
        a = 2 * pi * k / 8 * (1 if k < 7 else 0)
        far, z, r = (0.0, 12.6, 2.1) if k == 7 else (2.6 + 0.5 * (k % 2), 10.4 + 0.7 * (k % 3), rng.uniform(1.6, 2.0))
        x, y = far * sin(a), far * cos(a)
        p.ball((x, y, z), r, "leaf", squash=1.15)
        for j in range(15):  # odstające liście łamią gładki zarys
            turn, up = rng.uniform(0, 2 * pi), rng.uniform(-0.7, 1.3)
            out = r * 0.93
            leaf(p, (x + out * 1.1 * cos(up) * cos(turn), y + out * cos(up) * sin(turn), z + out * sin(up)), turn, 1.1, 0.34, 0.9)
        if far:
            p.tube([(0, 0, 9.0, 0.32, 0.32), (0.6 * x, 0.6 * y, 9.9, 0.2, 0.2), (x, y, z, 0.08, 0.08)], sides=6, steps=2, mat="wood", around=1)
    for k in range(9):  # zwisające pnącza
        a = 2 * pi * k / 9 + 0.3
        x, y = 3.0 * sin(a), 3.0 * cos(a)
        p.tube([(x, y, 9.7, 0.05, 0.05), (x * 1.05, y * 1.05, 8.4, 0.09, 0.05), (x, y, 7.4 - 0.4 * (k % 3), 0.02, 0.02)], sides=5, steps=2, mat="leaf")


def roothouse(p):
    """Mały dom elfów wyrośnięty z korzeni, z dachem z liści i zawiniętym czubkiem."""
    p.tube([(0, 0, -0.6, 2.6, 2.6), (0, 0, 0.4, 2.35, 2.35), (0, 0, 1.6, 2.2, 2.2), (0, 0, 2.6, 2.4, 2.4)], sides=14, steps=2, mat="plank", around=5)
    for k in range(9):  # splecione korzenie wokół ścian
        a = 2 * pi * (k + 0.5) / 9
        b = a + (0.5 if k % 2 else -0.5)
        p.tube([(3.0 * sin(a), 3.0 * cos(a), -0.5, 0.26, 0.26), (2.45 * sin(a), 2.45 * cos(a), 0.8, 0.19, 0.19),
                (2.45 * sin(b), 2.45 * cos(b), 2.5, 0.13, 0.13)], sides=6, steps=3, mat="wood", around=1)
    p.tube([(0, 0, 2.35, 3.5, 3.5), (0, 0, 2.6, 3.1, 3.1), (0, 0, 3.7, 1.9, 1.9), (0.1, 0, 5.0, 0.85, 0.85), (0.4, 0, 6.1, 0.35, 0.35),
            (1.0, 0, 6.6, 0.14, 0.14), (1.4, 0, 6.3, 0.03, 0.03)], sides=14, steps=3, mat="leaf", around=6)
    for k in range(20):
        a = 2 * pi * k / 20
        leaf(p, (3.05 * cos(a), 3.05 * sin(a), 2.58), a, 0.95, 0.42, 0.75)
    lantern(p, 1.36, 0, 6.3, 0.3)
    round_door(p, 2.3, 0.85, 0.1, "gold")
    for a in (0.95, -0.95, 2.2, -2.2):
        p.ball((2.22 * sin(a), 2.22 * cos(a), 1.55), 0.34, "flame")
    for k in range(7):  # kwiaty przy dachu
        a = 2 * pi * k / 7 + 0.3
        p.ball((3.25 * sin(a), 3.25 * cos(a), 2.55), 0.17, "cloth")


def moonwell(p):
    """Księżycowe źródło: świecąca woda w kamiennym kręgu."""
    p.tube([(0, 0, -0.5, 1.9, 1.9), (0, 0, 0.55, 1.8, 1.8), (0, 0, 0.7, 1.65, 1.65), (0, 0, 0.6, 1.4, 1.4)], sides=16, steps=1, mat="stone", around=4)
    p.tube([(0, 0, 0.5, 1.5, 1.5), (0, 0, 0.69, 1.5, 1.5)], sides=16, steps=1, mat="water", around=2)
    for k in range(5):
        a = 2 * pi * (k + 0.5) / 5
        x, y = sin(a), cos(a)
        p.tube([(2.3 * x, 2.3 * y, -0.4, 0.34, 0.2), (2.4 * x, 2.4 * y, 1.4, 0.26, 0.16), (1.9 * x, 1.9 * y, 2.6, 0.13, 0.1), (1.3 * x, 1.3 * y, 3.1, 0.03, 0.03)],
               sides=7, steps=3, mat="stone", around=1)
        p.ball((1.28 * x, 1.28 * y, 2.95), 0.11, "rune")
        p.ball((2.02 * x, 2.02 * y, 1.3), 0.09, "rune")
    p.ball((0, 0, 0.95), 0.24, "rune")


def elflamp(p):
    """Wygięta lampa jak pęd paproci."""
    p.tube([(0, 0, -0.4, 0.13, 0.13), (0, 0, 1.4, 0.09, 0.09), (0.1, 0, 2.6, 0.07, 0.07), (0.65, 0, 3.1, 0.055, 0.055),
            (1.05, 0, 2.8, 0.045, 0.045), (0.9, 0, 2.5, 0.03, 0.03)], sides=6, steps=4, mat="wood", around=1)
    lantern(p, 1.02, 0, 2.7, 0.35)
    for k in range(4):
        a = 2 * pi * k / 4 + 0.4
        p.tube([(0, 0, 0, 0.09, 0.03), (0.35 * cos(a), 0.35 * sin(a), 0.4, 0.12, 0.02), (0.6 * cos(a), 0.6 * sin(a), 0.2, 0.01, 0.01)], sides=5, steps=2, mat="leaf")


def archery(p):
    """Tarcza łucznicza ze strzałami."""
    for x, y in ((-0.65, 0.1), (0.65, 0.1), (0, -0.9)):
        p.tube([(x, y, -0.3, 0.06, 0.06), (x * 0.15, 0, 2.2, 0.05, 0.05)], sides=6, steps=1, mat="wood", around=1)
    for depth, r, mat in ((0.0, 0.75, "thatch"), (0.02, 0.6, "paint"), (0.04, 0.42, "bone"), (0.06, 0.2, "gold")):
        p.tube([(0, 0.08, 1.35, r, r), (0, 0.3 + depth, 1.35, r, r)], sides=16, steps=1, mat=mat, around=2)
    for x, z in ((0.05, 1.42), (-0.3, 1.2), (0.25, 1.65)):
        p.tube([(x, 0.3, z, 0.014, 0.014), (x * 1.3, 0.95, z + 0.05, 0.014, 0.014)], sides=4, steps=1, mat="wood")
        for tilt in (0, pi / 2):
            p.tube([(x * 1.25, 0.8, z + 0.04, 0.05 if tilt else 0.006, 0.006 if tilt else 0.05), (x * 1.3, 0.97, z + 0.05, 0.05 if tilt else 0.006, 0.006 if tilt else 0.05)],
                   sides=4, steps=1, mat="cloth")


def glowgarden(p):
    """Kępa świecących grzybów i liści."""
    rng = random.Random("glowgarden")
    for k in range(9):
        a, far, tall = rng.uniform(0, 2 * pi), 1.2 * (k / 9) ** 0.5, rng.uniform(0.35, 1.1)
        x, y, r = far * cos(a), far * sin(a), 0.18 + 0.22 * tall
        p.tube([(x, y, -0.2, 0.08, 0.08), (x + 0.05, y, tall, 0.05, 0.05)], sides=6, steps=2, mat="bone", around=1)
        p.tube([(x + 0.05, y, tall - 0.06, r, r), (x + 0.05, y, tall + 0.05, r * 0.92, r * 0.92), (x + 0.05, y, tall + r * 0.7, 0.03, 0.03)],
               sides=10, steps=2, mat="rune" if k % 3 else "cloth", around=1)
    for k in range(10):
        a = 2 * pi * k / 10
        p.tube([(0.5 * cos(a), 0.5 * sin(a), -0.1, 0.1, 0.02), (1.1 * cos(a), 1.1 * sin(a), 0.55, 0.14, 0.02), (1.6 * cos(a), 1.6 * sin(a), 0.25, 0.01, 0.01)],
               sides=5, steps=2, mat="leaf")


# --- krasnoludy ------------------------------------------------------------------
def stonehouse(p):
    """Przysadzisty dom krasnoludów: grube kamienne ściany, okrągłe drzwi i dach z darni."""
    slab(p, (-2.9, -3.4, -0.9), (2.9, 3.2, 2.3), 0.3, "stone")
    for s in (-1, 1):  # narożne przypory
        for y in (-3.2, 3.0):
            slab(p, (2.5 * s - 0.5, y - 0.5, -0.9), (2.5 * s + 0.5, y + 0.5, 2.5), 0.14, "stone")
    roof(p, 3.3, 7.6, 2.05, 4.3, "turf", bulge=0.3, thick=0.4)
    for y, way in ((2.86, 1), (-3.06, -1)):  # szczyty
        a = len(p.verts)
        p.verts += [Vector(v) for v in ((-2.6, y, 2.2), (2.6, y, 2.2), (1.3, y, 3.6), (0, y, 4.35), (-1.3, y, 3.6))]
        ids, uv = [a, a + 1, a + 2, a + 3, a + 4], [(0, 0), (2.4, 0), (1.8, 0.6), (1.2, 1), (0.6, 0.6)]
        p.face(ids[::-1] if way > 0 else ids, uv[::-1] if way > 0 else uv, "stone")
    round_door(p, 3.22, 0.95, 0.0, "gold")
    for s in (-1, 1):
        box(p, (1.75 * s - 0.28, 2.8, 0.95), (1.75 * s + 0.28, 3.3, 1.5), "flame")
        for x in (-0.3, 0.02, 0.3):
            box(p, (1.75 * s + x - 0.035, 3.24, 0.9), (1.75 * s + x + 0.035, 3.36, 1.55), "iron")
        p.tube([(1.3 * s, 3.65, -0.3, 0.13, 0.13), (1.3 * s, 3.65, 2.5, 0.11, 0.11)], sides=6, steps=1, mat="wood", around=1)
    p.tube([(-1.8, 3.65, 2.5, 0.13, 0.13), (1.8, 3.65, 2.5, 0.13, 0.13)], sides=6, steps=1, mat="wood", around=1)
    slab(p, (1.0, -2.2, 2.0), (2.1, -1.1, 5.4), 0.1, "stone")
    box(p, (0.95, -2.25, 5.3), (2.15, -1.05, 5.55), "stone")


def deephall(p):
    """Brama pod górę: schodkowa skała, kolumny i wrota z runami."""
    slab(p, (-4.8, -4.2, -1.0), (4.8, 2.4, 3.2), 0.5, "stone")
    slab(p, (-3.7, -3.6, 3.1), (3.7, 1.9, 5.1), 0.5, "stone")
    slab(p, (-2.4, -3.0, 5.0), (2.4, 1.3, 6.6), 0.5, "stone")
    box(p, (-1.75, 1.6, -0.5), (1.75, 2.62, 3.4), "stone")
    box(p, (-1.3, 2.5, 0.0), (1.3, 2.7, 2.9), "wood")
    box(p, (-0.03, 2.7, 0.0), (0.03, 2.73, 2.9), "dark")
    for s in (-1, 1):  # kolumny z ogniem
        slab(p, (2.5 * s - 0.6, 2.3, -0.8), (2.5 * s + 0.6, 3.5, 0.5), 0.1, "stone")
        p.tube([(2.5 * s, 2.9, 0.4, 0.42, 0.42), (2.5 * s, 2.9, 3.5, 0.36, 0.36)], sides=8, steps=1, mat="stone", around=2)
        slab(p, (2.5 * s - 0.55, 2.35, 3.4), (2.5 * s + 0.55, 3.45, 3.8), -0.08, "stone")
        p.tube([(2.5 * s, 2.9, 3.8, 0.3, 0.3), (2.5 * s, 2.9, 4.1, 0.48, 0.48), (2.5 * s, 2.9, 4.05, 0.4, 0.4)], sides=10, steps=1, mat="iron", around=1)
        p.tube([(2.5 * s, 2.9, 4.0, 0.36, 0.36), (2.5 * s + 0.05, 2.9, 4.4, 0.22, 0.22), (2.5 * s, 2.9, 4.95, 0.02, 0.02)], sides=7, steps=2, mat="flame")
        for z in (0.9, 1.7, 2.5):
            box(p, (2.5 * s - 0.09, 3.27, z), (2.5 * s + 0.09, 3.33, z + 0.4), "rune")
            box(p, (0.68 * s - 0.4, 2.68, z - 0.35), (0.68 * s + 0.4, 2.76, z - 0.2), "gold")
    box(p, (-2.0, 2.3, 3.3), (2.0, 2.9, 3.85), "stone")
    for x, z in ((0, 4.4), ):  # herb: kowadło i młot
        box(p, (x - 0.7, 1.7, z + 0.05), (x + 0.7, 2.0, z + 0.35), "gold")
        box(p, (x - 0.3, 1.7, z - 0.3), (x + 0.3, 2.0, z + 0.05), "gold")
        box(p, (x - 0.07, 1.5, z + 0.4), (x + 0.07, 1.68, z + 1.3), "gold")
        box(p, (x - 0.42, 1.35, z + 1.05), (x + 0.42, 1.7, z + 1.45), "gold")
    for k in range(3):
        box(p, (-1.7, 2.6 + 0.35 * k, -0.6), (1.7, 3.0 + 0.35 * k, 0.05 - 0.17 * k), "stone")


def greatforge(p):
    """Kuźnia krasnoludów: wielki piec z kominem, rynna z żarem, miech i kowadło."""
    box(p, (-2.7, -2.3, -0.6), (2.7, 2.3, 0.12), "stone")
    slab(p, (-2.4, -2.1, 0.0), (0.6, -0.1, 2.6), 0.35, "stone")
    slab(p, (-1.7, -1.7, 2.4), (-0.1, -0.5, 5.8), 0.22, "stone")
    box(p, (-1.6, -1.65, 5.7), (-0.2, -0.55, 6.0), "stone")
    p.tube([(-0.9, -0.6, 0.95, 0.6, 0.6), (-0.9, 0.08, 0.95, 0.6, 0.6)], sides=12, steps=1, mat="iron", around=1)
    p.tube([(-0.9, -0.3, 0.95, 0.48, 0.48), (-0.9, 0.14, 0.95, 0.48, 0.48)], sides=12, steps=1, mat="flame", around=1)
    box(p, (-1.1, -0.2, 0.1), (-0.7, 1.7, 0.32), "stone")
    box(p, (-1.0, -0.2, 0.3), (-0.8, 1.6, 0.36), "flame")
    p.tube([(1.1, 0.5, 0.1, 0.42, 0.42), (1.1, 0.5, 0.65, 0.36, 0.36)], sides=9, steps=1, mat="wood", around=1)
    box(p, (0.95, 0.3, 0.62), (1.25, 0.7, 0.8), "iron")
    box(p, (0.6, 0.25, 0.8), (1.6, 0.75, 1.05), "iron")
    p.cone((1.55, 0.5, 0.95), (2.15, 0.5, 1.0), 0.14, "iron")
    p.tube([(1.05, 0.1, 1.12, 0.025, 0.025), (1.05, 0.95, 1.16, 0.025, 0.025)], sides=5, steps=1, mat="wood")
    box(p, (0.9, 0.0, 1.05), (1.2, 0.2, 1.27), "iron")
    p.tube([(1.3, -1.4, 0.75, 0.5, 0.12), (1.3, -1.4, 0.95, 0.55, 0.16), (0.7, -1.4, 0.95, 0.1, 0.1)], sides=8, steps=2, mat="cloth", around=1)
    posts(p, [(2.3, -1.9), (2.3, 1.9), (-2.3, 1.9)], 3.0, 0.15)
    for x0, x1, back in ((-2.9, 0.2, 0.0), (0.2, 2.9, -2.6)):  # pochyły daszek omija komin
        a, high = len(p.verts), 2.8 + 0.14 * (2.6 - back)
        for lift in (0.0, 0.14):
            p.verts += [Vector(v) for v in ((x0, 2.6, 2.8 + lift), (x1, 2.6, 2.8 + lift), (x1, back, high + lift), (x0, back, high + lift))]
        uv = [(0, 0), ((x1 - x0) / 2, 0), ((x1 - x0) / 2, (2.6 - back) / 2), (0, (2.6 - back) / 2)]
        p.face([a + 4, a + 5, a + 6, a + 7], uv, "plank")
        p.face([a + 3, a + 2, a + 1, a], uv[::-1], "plank")
        for k in range(4):
            n = (k + 1) % 4
            p.face([a + k, a + n, a + 4 + n, a + 4 + k], [(0, 0), (1, 0), (1, 0.1), (0, 0.1)], "wood")
    for k in range(4):  # gotowe topory pod ścianą
        x = 1.0 + 0.4 * k
        p.tube([(x, -2.0, 0.1, 0.03, 0.03), (x, -2.1, 1.3, 0.03, 0.03)], sides=5, steps=1, mat="wood")
        p.tube([(x + 0.02, -2.1, 1.15, 0.03, 0.05), (x + 0.26, -2.1, 1.15, 0.01, 0.2)], sides=6, steps=1, mat="iron")


def goldcart(p):
    """Wózek z kopalni pełen złota i kryształów, na torach."""
    rng = random.Random("goldcart")
    for s in (-1, 1):
        box(p, (0.48 * s - 0.04, -2.4, 0.06), (0.48 * s + 0.04, 2.4, 0.16), "iron")
    for k in range(7):
        box(p, (-0.8, -2.15 + 0.7 * k, -0.2), (0.8, -1.95 + 0.7 * k, 0.07), "wood")
    for s in (-1, 1):
        for y in (-0.55, 0.55):
            p.tube([(0.43 * s, y, 0.36, 0.22, 0.22), (0.55 * s, y, 0.36, 0.22, 0.22)], sides=10, steps=1, mat="iron", around=1)
    slab(p, (-0.62, -0.95, 0.5), (0.62, 0.95, 1.25), -0.14, "plank")
    for z, grow in ((0.55, 0.02), (1.18, 0.14)):
        box(p, (-0.62 - grow, -0.95 - grow, z), (0.62 + grow, 0.95 + grow, z + 0.09), "iron")
    for k in range(16):
        p.ball((rng.uniform(-0.55, 0.55), rng.uniform(-0.8, 0.8), 1.28 + rng.uniform(0, 0.14)), rng.uniform(0.14, 0.24), "gold")
    for x, y, tall in ((-0.2, 0.3, 0.75), (0.25, -0.2, 0.6), (0.05, 0.6, 0.5)):
        p.tube([(x, y, 1.2, 0.09, 0.09), (x * 1.4, y, 1.2 + tall * 0.75, 0.1, 0.1), (x * 1.6, y, 1.25 + tall, 0.01, 0.01)], sides=5, steps=1, mat="rune")


def barrels(p):
    """Beczki ułożone w stos i kufel."""
    def barrel(x, y, z, lying):
        for low, high, r, mat in ((-0.5, 0.5, 0.42, "plank"), (-0.36, -0.28, 0.45, "iron"), (0.28, 0.36, 0.45, "iron")):
            if mat == "plank":
                way = [(low, 0.38), (0, r), (high, 0.38)]
            else:
                way = [(low, r * 0.95), (high, r * 0.95)]
            p.tube([(x, y + t, z, q, q) if lying else (x, y, z + t, q, q) for t, q in way], sides=10, steps=2 if mat == "plank" else 1, mat=mat, around=2)
    for x, z in ((-0.9, 0.4), (0, 0.4), (0.9, 0.4), (-0.45, 1.15), (0.45, 1.15), (0, 1.9)):
        barrel(x, 0, z, True)
    barrel(1.75, 0.4, 0.5, False)
    p.tube([(1.75, 0.4, 1.0, 0.12, 0.12), (1.75, 0.4, 1.26, 0.13, 0.13)], sides=8, steps=1, mat="iron", around=1)
    p.ball((1.75, 0.4, 1.26), 0.12, "bone")


def kingstone(p):
    """Pomnik: krasnolud wykuty w skale, wsparty na młocie."""
    slab(p, (-1.2, -1.2, -0.6), (1.2, 1.2, 0.8), 0.15, "stone")
    p.tube([(0, 0, 0.7, 0.72, 0.6), (0, 0, 1.4, 0.8, 0.62), (0, 0, 2.2, 0.85, 0.6), (0, 0, 2.6, 0.4, 0.36)], sides=10, steps=2, mat="stone", around=2)
    p.ball((0, 0.05, 2.95), 0.48, "stone", squash=0.95)
    p.tube([(0, 0.4, 2.85, 0.4, 0.2), (0, 0.55, 2.3, 0.36, 0.16), (0, 0.6, 1.6, 0.08, 0.06)], sides=8, steps=2, mat="stone", around=1)
    p.tube([(0, 0.05, 3.1, 0.52, 0.52), (0, 0.05, 3.35, 0.4, 0.4), (0, 0.05, 3.6, 0.03, 0.03)], sides=10, steps=2, mat="gold", around=1)
    for s in (-1, 1):
        p.tube([(0.8 * s, 0, 2.25, 0.27, 0.27), (0.95 * s, 0.4, 1.75, 0.22, 0.22), (0.15 * s, 0.85, 1.7, 0.18, 0.18)], sides=7, steps=2, mat="stone", around=1)
        p.ball((0.17 * s, 0.47, 3.02), 0.07, "rune")
    p.tube([(0, 0.95, 0.8, 0.08, 0.08), (0, 0.95, 2.0, 0.08, 0.08)], sides=6, steps=1, mat="wood")
    box(p, (-0.5, 0.7, 0.78), (0.5, 1.2, 1.2), "gold")


BUILDERS = [treehouse, roothouse, moonwell, elflamp, archery, glowgarden, stonehouse, deephall, greatforge, goldcart, barrels, kingstone]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ in only:
            make(build.__name__, build, ALL_SLOTS, small={"leaf": 0.45} if build is treehouse else None)
