"""Buduje bramy, wystrój i miecze pięciu lochów na dalszych wyspach; lista jest w BUILDERS.

Użycie: blender --background --factory-startup --python tools/models/generate_dungeon_themes.py [-- nazwa ...]

Każdy loch ma ten sam zestaw co krypta, bo komnaty są wspólne: filar, złamany filar, stertę, naczynia,
blok (1,8 × 3,2 m) i tron strażnika. Wymiary muszą pasować do pudełek kolizji w scenes/rooms/.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from generate_dungeon import blade, bone, rivet, skull  # noqa: E402
from generate_folk_village import ALL_SLOTS, slab  # noqa: E402
from generate_village import MODELS, box, make  # noqa: E402
from mesh_parts import Part, blob, empty, export, start  # noqa: E402


def column(p, mat, r=0.48, top=5.4, sides=10, foot="stone"):
    slab(p, (-0.72, -0.72, -0.1), (0.72, 0.72, 0.45), 0.08, foot)
    p.tube([(0, 0, 0.4, r * 1.1, r * 1.1), (0, 0, 0.8, r, r), (0, 0, top * 0.5, r * 1.02, r * 0.98), (0, 0, top - 0.6, r * 0.92, r * 0.92), (0, 0, top - 0.1, r * 1.25, r * 1.25)],
           sides=sides, steps=2, mat=mat, around=2)
    slab(p, (-0.72, -0.72, top - 0.15), (0.72, 0.72, 6.6), 0.0, foot)


def pebbles(p, mat, seed, count, far, low=0.12, high=0.24, tall=0.75):
    rng = random.Random(seed)
    for _ in range(count):
        a, d, r = rng.uniform(0, 2 * pi), far * rng.random() ** 0.5, rng.uniform(low, high)
        blob(p, (d * cos(a), d * sin(a), r * 0.5 + (1 - d / far) * high * 0.8), r, mat, rng, tall)


def shard(p, x, y, long, r, mat, lean=(0, 0)):
    """Kryształ: graniasty słupek ze szpicem."""
    p.tube([(x, y, -0.05, r, r), (x + lean[0] * 0.7, y + lean[1] * 0.7, long * 0.7, r * 0.85, r * 0.85), (x + lean[0], y + lean[1], long, 0.01, 0.01)], sides=6, steps=1, mat=mat, around=1)


def flames(p, x, y, z, size, mat="flame", count=5):
    for k in range(count):
        a = 2 * pi * k / count
        far = 0.45 * size if k else 0
        p.cone((x + far * cos(a), y + far * sin(a), z), (x + far * 1.2 * cos(a), y + far * 1.2 * sin(a), z + size * (1.5 if k == 0 else 0.8 + 0.25 * (k % 2))), 0.3 * size, mat)


def doorway(p, wall, floor=None):
    """Ciemne wejście w bryle; pasuje do pudełek kolizji w DungeonGate."""
    slab(p, (-3.6, -3.2, -1.4), (3.6, 3.4, 0.14), 0.05, floor or wall)
    for s in (-1, 1):
        slab(p, (min(1.25 * s, 2.7 * s), -2.8, 0.05), (max(1.25 * s, 2.7 * s), 1.6, 3.4), 0.08, wall)
    slab(p, (-2.7, -2.8, 3.1), (2.7, 1.65, 3.7), 0.1, wall)
    box(p, (-1.3, -2.8, 0.1), (1.3, 0.5, 0.2), "dark")
    box(p, (-1.3, 0.35, 0.1), (1.3, 0.45, 3.2), "dark")


# --- Kuźnia ognia ----------------------------------------------------------------
def forgegate(p):
    """Brama w skale: kowalskie młoty, paleniska i czaszka z ognia."""
    doorway(p, "stone")
    rng = random.Random("forgegate")
    for x, y, z, r in ((-2.4, -1.2, 2.6, 1.9), (2.5, -1.4, 2.4, 1.8), (0, -1.8, 4.0, 2.0), (-3.0, 0.2, 0.7, 1.1), (3.1, 0.1, 0.7, 1.1)):
        blob(p, (x, y, z), r, "dark", rng, 0.85)
    slab(p, (-1.9, 1.3, 3.0), (1.9, 2.1, 3.6), 0.06, "iron")
    for s in (-1, 1):
        slab(p, (min(1.3 * s, 1.9 * s), 1.3, 0.1), (max(1.3 * s, 1.9 * s), 2.1, 3.1), 0.04, "iron")
        for z in (0.6, 1.5, 2.4):
            rivet(p, (1.6 * s, 2.1, z), 0.1)
        p.tube([(2.9 * s, 2.9, 0.1, 0.4, 0.4), (2.9 * s, 2.9, 0.7, 0.25, 0.25), (2.9 * s, 2.9, 1.1, 0.55, 0.55)], sides=8, steps=1, mat="iron", around=1)
        flames(p, 2.9 * s, 2.9, 1.05, 0.55)
        p.tube([(-0.9 * s, 2.15, 3.5, 0.07, 0.07), (0.75 * s, 2.2, 4.75, 0.07, 0.07)], sides=6, steps=1, mat="wood")  # skrzyżowane młoty
        slab(p, (min(0.45 * s, 1.15 * s), 2.0, 4.6), (max(0.45 * s, 1.15 * s), 2.4, 5.05), 0.02, "iron")
    for x, z in ((-0.9, 5.2), (0.6, 5.4), (1.9, 3.9), (-2.3, 4.2)):  # żyły lawy
        p.ball((x, -0.35, z), 0.3, "lava", squash=0.8)


def lavapillar(p):
    """Filar z ciemnej skały ściśnięty żelaznymi obręczami; w pęknięciach świeci lawa."""
    column(p, "dark", 0.5, foot="iron")
    for z in (1.2, 2.7, 4.2):
        p.tube([(0, 0, z, 0.56, 0.56), (0, 0, z + 0.22, 0.56, 0.56)], sides=10, steps=1, mat="iron", around=2)
    for k in range(7):
        a, z = 2.4 * k, 0.75 + 0.55 * k
        p.tube([(0.5 * cos(a), 0.5 * sin(a), z, 0.03, 0.03), (0.52 * cos(a + 0.25), 0.52 * sin(a + 0.25), z + 0.2, 0.05, 0.05), (0.49 * cos(a + 0.1), 0.49 * sin(a + 0.1), z + 0.42, 0.02, 0.02)], sides=5, steps=2, mat="lava")


def lavabroken(p):
    """Skała, z której sączy się lawa."""
    rng = random.Random("lavabroken")
    for x, y, z, r in ((0, 0, 0.5, 0.75), (0.15, 0.1, 1.3, 0.5), (-0.45, 0.4, 0.3, 0.4), (0.7, -0.5, 0.25, 0.4)):
        blob(p, (x, y, z), r, "dark", rng, 0.95)
    p.tube([(0.15, 0.1, 1.72, 0.2, 0.2), (0.4, 0.45, 1.4, 0.13, 0.13), (0.6, 0.65, 0.6, 0.12, 0.12), (0.8, 0.95, 0.03, 0.3, 0.06)], sides=7, steps=3, mat="lava")


def coalheap(p):
    pebbles(p, "dark", "coal", 14, 0.65)
    for x, y in ((0.1, 0.1), (-0.3, 0.25), (0.35, -0.2)):
        p.ball((x, y, 0.24), 0.12, "lava")


def smithtools(p):
    """Wiadro z wodą, młot i gotowe sztaby."""
    p.tube([(0, 0, 0, 0.27, 0.27), (0, 0, 0.55, 0.34, 0.34)], sides=10, steps=1, mat="wood", around=2)
    for z in (0.1, 0.42):
        p.tube([(0, 0, z, 0.32 + z * 0.08, 0.32 + z * 0.08), (0, 0, z + 0.06, 0.325 + z * 0.08, 0.325 + z * 0.08)], sides=10, steps=1, mat="iron")
    p.tube([(0, 0, 0.5, 0.29, 0.29), (0, 0, 0.565, 0.29, 0.29)], sides=10, steps=1, mat="water")
    for k in range(3):
        slab(p, (0.45, -0.35 + 0.25 * k, 0), (1.0, -0.15 + 0.25 * k, 0.12), 0.03, "gold" if k == 1 else "iron")
    p.tube([(-0.45, -0.35, 0.05, 0.03, 0.03), (-0.6, 0.45, 0.08, 0.03, 0.03)], sides=6, steps=1, mat="wood")
    slab(p, (-0.76, 0.35, 0), (-0.44, 0.56, 0.2), 0.02, "iron")


def anvil(p):
    """Wielkie kowadło na kamiennym bloku, na nim rozżarzony miecz."""
    slab(p, (-0.85, -1.5, -0.1), (0.85, 1.5, 0.5), 0.08, "stone")
    slab(p, (-0.5, -0.8, 0.45), (0.5, 0.8, 0.8), 0.14, "iron")
    slab(p, (-0.45, -1.0, 0.78), (0.45, 1.0, 1.2), -0.05, "iron")
    p.tube([(0, 0.95, 1.02, 0.3, 0.17), (0, 1.35, 1.05, 0.16, 0.1), (0, 1.62, 1.1, 0.02, 0.02)], sides=8, steps=2, mat="iron", around=1)
    p.tube([(0.1, -0.85, 1.24, 0.09, 0.02), (0.0, 0.6, 1.24, 0.08, 0.02), (-0.03, 0.85, 1.24, 0.01, 0.01)], sides=6, steps=1, mat="lava")
    p.tube([(0.1, -0.85, 1.24, 0.03, 0.03), (0.13, -1.2, 1.24, 0.03, 0.03)], sides=6, steps=1, mat="wood")


def cauldron(p):
    """Wielki piec Magmowego Golema z kotłem płynnego metalu."""
    slab(p, (-2.4, -2.0, -0.1), (2.4, 2.0, 0.3), 0.1, "stone")
    slab(p, (-1.7, -1.6, 0.25), (1.7, -0.7, 3.4), 0.25, "dark")
    p.tube([(0, -1.2, 3.2, 0.75, 0.55), (0, -1.2, 5.6, 0.6, 0.45)], sides=8, steps=1, mat="dark", around=2)
    p.tube([(0, 0.15, 0.35, 0.5, 0.5), (0, 0.15, 0.7, 1.05, 1.05), (0, 0.15, 1.4, 1.2, 1.2), (0, 0.15, 1.75, 1.12, 1.12)], sides=16, steps=2, mat="iron", around=2)
    p.tube([(0, 0.15, 1.7, 1.02, 1.02), (0, 0.15, 1.8, 0.98, 0.98)], sides=16, steps=1, mat="lava")
    for s in (-1, 1):
        p.tube([(1.1 * s, -0.9, 2.6, 0.12, 0.12), (1.25 * s, 0.1, 2.4, 0.1, 0.1), (1.2 * s, 0.15, 1.6, 0.08, 0.08)], sides=6, steps=2, mat="iron")
        flames(p, 1.95 * s, 0.9, 0.3, 0.4)
    box(p, (-0.7, -0.74, 2.0), (0.7, -0.68, 2.9), "lava")
    for k in range(4):
        box(p, (-0.62 + 0.36 * k, -0.7, 1.95), (-0.5 + 0.36 * k, -0.62, 2.95), "iron")


# --- Lodowy grobowiec ---------------------------------------------------------------
def icegate(p):
    """Kurhan z lodu i śniegu, przed nim dziób łodzi i kamienie runiczne."""
    doorway(p, "snow")
    rng = random.Random("icegate")
    for x, y, z, r in ((0, -1.4, 3.7, 2.5), (-2.6, -1.3, 1.9, 1.7), (2.6, -1.3, 1.9, 1.7)):
        blob(p, (x, y, z), r, "snow", rng, 0.62)
    for s in (-1, 1):
        for k, (x, y, long, r) in enumerate(((1.75, 1.9, 4.6, 0.42), (2.45, 1.7, 3.4, 0.36), (3.05, 1.3, 2.3, 0.3), (1.35, 2.25, 0.9, 0.18))):
            shard(p, x * s, y, long, r, "rune" if k % 2 == 0 else "ice", (0.25 * s, 0.05))
        slab(p, (min(2.6 * s, 3.4 * s), 3.0, -0.2), (max(2.6 * s, 3.4 * s), 3.35, 1.9), 0.1, "stone")
        for z in (0.6, 1.0, 1.4):
            box(p, (3.0 * s - 0.14, 3.35, z), (3.0 * s + 0.14, 3.37, z + 0.07), "rune")
        p.tube([(0.1 * s, 2.0, 4.2, 0.1, 0.1), (0.8 * s, 2.0, 4.4, 0.13, 0.13), (1.15 * s, 2.05, 5.2, 0.03, 0.03)], sides=7, steps=3, mat="bone", around=1)  # rogi nad wejściem
    skull(p, (0, 1.75, 4.15), 0.42, "rune")
    for k in range(9):
        p.cone((-1.2 + 0.3 * k, 1.7, 3.2), (-1.2 + 0.3 * k, 1.75, 2.75 - 0.25 * (k % 3)), 0.1, "rune")


def icepillar(p):
    """Bryła lodu od podłogi do sklepienia, wokół mniejsze kryształy."""
    p.tube([(0, 0, -0.1, 0.62, 0.62), (0.03, 0, 1.0, 0.45, 0.47), (-0.02, 0.03, 2.7, 0.36, 0.38), (0.02, 0, 4.4, 0.46, 0.44), (0, 0, 6.4, 0.75, 0.75)], sides=7, steps=1, mat="ice", around=1)
    for k in range(6):
        a = 2 * pi * k / 6 + 0.3
        shard(p, 0.42 * cos(a), 0.42 * sin(a), 0.8 + 0.35 * (k % 3), 0.15, "rune" if k % 2 else "snow", (0.12 * cos(a), 0.12 * sin(a)))
    p.tube([(0, 0, -0.05, 0.74, 0.74), (0, 0, 0.12, 0.5, 0.5)], sides=10, steps=1, mat="snow", around=1)


def icebroken(p):
    for x, y, long, r, mat, lean in ((0, 0, 2.1, 0.36, "ice", (0.15, 0.1)), (0.42, 0.2, 1.4, 0.24, "rune", (0.35, 0.1)), (-0.4, 0.15, 1.5, 0.26, "snow", (-0.3, 0.1)), (0.1, -0.45, 1.0, 0.22, "rune", (0.1, -0.3)), (-0.2, 0.5, 0.8, 0.18, "ice", (-0.1, 0.25))):
        shard(p, x, y, long, r, mat, lean)
    p.tube([(0, 0, -0.05, 0.8, 0.8), (0, 0, 0.14, 0.45, 0.45)], sides=10, steps=1, mat="snow", around=1)


def snowheap(p):
    """Zaspa, z której wystają kości i topór."""
    rng = random.Random("snow")
    blob(p, (0, 0, 0.05), 0.75, "snow", rng, 0.42)
    blob(p, (0.5, 0.3, 0.0), 0.45, "snow", rng, 0.45)
    bone(p, (-0.3, 0.2, 0.2), (0.1, 0.55, 0.5), 0.035)
    skull(p, (0.25, 0.45, 0.42), 0.15)
    p.tube([(-0.3, -0.2, 0.2, 0.025, 0.025), (-0.5, -0.3, 0.95, 0.025, 0.025)], sides=6, steps=1, mat="wood")
    p.tube([(-0.49, -0.3, 0.8, 0.03, 0.08), (-0.35, -0.24, 0.84, 0.01, 0.17)], sides=6, steps=1, mat="iron")


def frosturns(p):
    """Beczka i skrzynia pokryte szronem."""
    p.tube([(0, 0, 0, 0.27, 0.27), (0, 0, 0.45, 0.36, 0.36), (0, 0, 0.9, 0.27, 0.27)], sides=10, steps=2, mat="wood", around=2)
    for z in (0.15, 0.68):
        p.tube([(0, 0, z, 0.335, 0.335), (0, 0, z + 0.07, 0.345, 0.345)], sides=10, steps=1, mat="iron")
    p.tube([(0, 0, 0.88, 0.29, 0.29), (0, 0, 0.98, 0.18, 0.18)], sides=10, steps=1, mat="snow")
    slab(p, (0.45, -0.1, 0), (1.05, 0.5, 0.5), 0.0, "plank")
    slab(p, (0.42, -0.13, 0.48), (1.08, 0.53, 0.6), 0.08, "snow")


def icecoffin(p):
    """Wiking zamknięty w bryle lodu."""
    slab(p, (-0.92, -1.65, -0.1), (0.92, 1.65, 0.3), 0.06, "stone")
    slab(p, (-0.72, -1.45, 0.28), (0.72, 1.45, 0.85), 0.1, "ice")
    p.tube([(0, -1.2, 0.9, 0.2, 0.09), (0, -0.2, 0.92, 0.28, 0.13), (0, 0.6, 0.93, 0.33, 0.15), (0, 0.85, 0.9, 0.12, 0.09)], sides=10, steps=2, mat="snow", around=1)
    p.ball((0, 1.08, 0.94), 0.19, "snow")
    for s in (-1, 1):
        p.tube([(0.15 * s, 1.12, 0.98, 0.05, 0.05), (0.36 * s, 1.15, 1.03, 0.04, 0.04), (0.42 * s, 1.32, 1.06, 0.01, 0.01)], sides=6, steps=2, mat="bone")
        shard(p, 0.75 * s, -1.2 * s, 1.0, 0.15, "rune", (0.1 * s, 0))
    p.tube([(0, -1.0, 1.05, 0.05, 0.02), (0, 0.4, 1.09, 0.06, 0.02)], sides=6, steps=1, mat="iron")


def icethrone(p):
    """Tron Jarla wycięty z lodowca, po bokach dzioby łodzi."""
    slab(p, (-2.4, -2.0, -0.1), (2.4, 2.0, 0.3), 0.12, "snow")
    slab(p, (-1.0, -0.9, 0.25), (1.0, 0.7, 1.3), 0.06, "ice")
    for k in range(7):  # oparcie z kryształów
        x = -1.2 + 0.4 * k
        shard(p, x, -1.1, 4.6 - 1.7 * abs(x), 0.3, "rune" if k % 2 else "ice", (0.25 * x, -0.1))
    for s in (-1, 1):
        slab(p, (min(0.8 * s, 1.2 * s), -0.8, 1.1), (max(0.8 * s, 1.2 * s), 0.8, 1.75), 0.05, "ice")
        p.tube([(1.75 * s, 0.6, 0.2, 0.2, 0.25), (1.85 * s, 0.9, 1.5, 0.16, 0.2), (1.8 * s, 0.7, 2.6, 0.13, 0.16), (1.8 * s, 1.0, 3.1, 0.12, 0.13), (1.8 * s, 1.45, 3.0, 0.06, 0.07)], sides=8, steps=3, mat="wood", around=1)
        p.ball((1.8 * s + 0.1, 1.08, 3.13), 0.045, "rune")
        p.ball((1.8 * s - 0.1, 1.08, 3.13), 0.045, "rune")
    slab(p, (-0.9, -0.5, 1.28), (0.9, 0.72, 1.4), 0.05, "snow")


# --- Stara kopalnia ------------------------------------------------------------------
def frame(p, wide, top, y, r=0.17):
    for s in (-1, 1):
        p.tube([(wide * s, y, -0.2, r, r), (wide * 0.94 * s, y, top, r * 0.92, r * 0.92)], sides=8, steps=1, mat="wood", around=1)
        p.tube([(wide * 0.95 * s, y, top - 0.9, r * 0.55, r * 0.55), (wide * 0.5 * s, y, top - 0.05, r * 0.55, r * 0.55)], sides=6, steps=1, mat="wood")
    p.tube([(-wide * 1.2, y, top, r, r), (wide * 1.2, y, top + 0.05, r, r)], sides=8, steps=1, mat="wood", around=1)


def minegate(p):
    """Wejście do kopalni w pagórku: stemple, tory, wózek i latarnia."""
    doorway(p, "stone")
    rng = random.Random("minegate")
    for x, y, z, r in ((0, -1.6, 3.5, 2.4), (-2.8, -1.2, 1.7, 1.9), (2.8, -1.3, 1.6, 1.8)):
        blob(p, (x, y, z), r, "turf", rng, 0.72)
    frame(p, 1.55, 3.25, 1.95, 0.22)
    frame(p, 1.5, 3.1, 0.9)
    for s in (-1, 1):
        p.tube([(0.45 * s, 0.5, 0.24, 0.045, 0.06), (0.45 * s, 4.6, 0.1, 0.045, 0.06)], sides=5, steps=1, mat="iron")
    for k in range(6):
        slab(p, (-0.75, 0.9 + 0.62 * k, 0.02), (0.75, 1.15 + 0.62 * k, 0.19 - 0.012 * k), 0.02, "wood")
    slab(p, (-1.2, 2.1, 3.45), (1.2, 2.2, 4.05), 0.0, "plank")
    for s in (-1, 1):  # skrzyżowane kilofy na szyldzie
        p.tube([(-0.5 * s, 2.25, 3.5, 0.04, 0.04), (0.5 * s, 2.25, 4.2, 0.04, 0.04)], sides=5, steps=1, mat="wood")
        p.tube([(0.2 * s, 2.27, 4.35, 0.02, 0.02), (0.48 * s, 2.27, 4.2, 0.06, 0.06), (0.72 * s, 2.27, 3.92, 0.02, 0.02)], sides=6, steps=2, mat="iron")
    p.tube([(1.95, 2.0, 2.75, 0.02, 0.02), (1.95, 2.0, 2.35, 0.02, 0.02)], sides=4, steps=1, mat="iron")
    p.ball((1.95, 2.0, 2.2), 0.17, "flame")
    p.tube([(1.95, 2.0, 2.0, 0.2, 0.2), (1.95, 2.0, 2.05, 0.2, 0.2)], sides=8, steps=1, mat="iron")


def mineprop(p):
    """Stempel: cztery belki związane łańcuchem i strop z desek."""
    for x, y in ((-0.3, -0.3), (0.3, -0.3), (0.3, 0.3), (-0.3, 0.3)):
        p.tube([(x, y, -0.1, 0.2, 0.2), (x * 0.95, y * 0.95, 5.4, 0.18, 0.18)], sides=7, steps=1, mat="wood", around=1)
    for z in (1.0, 2.8, 4.4):
        p.tube([(0, 0, z, 0.55, 0.55), (0, 0, z + 0.16, 0.55, 0.55)], sides=8, steps=1, mat="iron", around=2)
    slab(p, (-1.2, -0.45, 5.05), (1.2, 0.45, 5.35), 0.0, "plank")
    p.ball((0.0, 0.62, 2.3), 0.13, "flame")
    p.tube([(0, 0.62, 2.42, 0.16, 0.16), (0, 0.62, 2.5, 0.06, 0.06)], sides=8, steps=1, mat="iron")


def minebroken(p):
    """Zawalone belki na stercie skał."""
    rng = random.Random("minebroken")
    for x, y, z, r in ((0, 0, 0.35, 0.6), (0.5, -0.4, 0.25, 0.45), (-0.5, 0.35, 0.2, 0.4)):
        blob(p, (x, y, z), r, "stone", rng, 0.8)
    p.tube([(-0.9, -0.5, 0.2, 0.16, 0.16), (0.55, 0.4, 1.9, 0.15, 0.15)], sides=7, steps=1, mat="wood", around=1)
    p.tube([(0.8, -0.6, 0.1, 0.14, 0.14), (-0.4, 0.4, 1.4, 0.13, 0.13)], sides=7, steps=1, mat="wood", around=1)
    for x, y, z in ((0.2, 0.5, 0.55), (-0.3, -0.35, 0.6), (0.65, -0.1, 0.55)):
        p.ball((x, y, z), 0.1, "gold")


def orepile(p):
    pebbles(p, "stone", "ore", 9, 0.6)
    pebbles(p, "gold", "gold", 9, 0.5, 0.06, 0.13)


def minetools(p):
    """Skrzynka z dynamitem, kilof i lina."""
    slab(p, (-0.4, -0.3, 0), (0.4, 0.3, 0.42), -0.02, "plank")
    for k in range(4):
        x = -0.24 + 0.16 * k
        p.tube([(x, 0, 0.35, 0.07, 0.07), (x, 0, 0.62, 0.07, 0.07)], sides=8, steps=1, mat="paint", around=1)
        p.tube([(x, 0, 0.6, 0.012, 0.012), (x + 0.03, 0.02, 0.75, 0.01, 0.01)], sides=4, steps=1, mat="bone")
    p.tube([(0.6, -0.5, 0.05, 0.03, 0.03), (0.75, 0.5, 0.1, 0.03, 0.03)], sides=6, steps=1, mat="wood")
    p.tube([(0.42, 0.42, 0.06, 0.015, 0.015), (0.75, 0.52, 0.12, 0.05, 0.05), (1.08, 0.36, 0.06, 0.015, 0.015)], sides=6, steps=3, mat="iron")


def minecart(p):
    """Wózek pełen złota na kawałku torów."""
    for s in (-1, 1):
        p.tube([(0.45 * s, -1.6, 0.1, 0.04, 0.06), (0.45 * s, 1.6, 0.1, 0.04, 0.06)], sides=5, steps=1, mat="iron")
    for k in range(5):
        slab(p, (-0.8, -1.5 + 0.7 * k, -0.05), (0.8, -1.25 + 0.7 * k, 0.07), 0.02, "wood")
    slab(p, (-0.6, -0.95, 0.4), (0.6, 0.95, 1.1), -0.14, "iron")
    box(p, (-0.66, -1.0, 1.05), (0.66, 1.0, 1.12), "dark")
    rng = random.Random("cart")
    for _ in range(13):
        blob(p, (rng.uniform(-0.45, 0.45), rng.uniform(-0.75, 0.75), 1.12 + rng.uniform(0, 0.1)), rng.uniform(0.13, 0.22), rng.choice(("gold", "gold", "stone")), rng, 0.8)
    for x in (-0.55, 0.55):
        for y in (-0.6, 0.6):
            p.tube([(x - 0.05, y, 0.3, 0.22, 0.22), (x + 0.05, y, 0.3, 0.22, 0.22)], sides=12, steps=1, mat="iron")


def molehill(p):
    """Wielki kopiec Kreta: ziemia, skradzione skarby i krzywe krzesło z desek."""
    rng = random.Random("molehill")
    for x, y, z, r in ((0, -0.8, 0.7, 1.7), (-1.3, -0.5, 0.3, 1.0), (1.3, -0.6, 0.3, 1.1), (0, -1.3, 1.9, 0.95)):
        blob(p, (x, y, z), r, "turf", rng, 0.8)
    slab(p, (-0.7, 0.0, 1.3), (0.7, 1.0, 1.55), 0.0, "plank")
    for k in range(5):
        x = -0.56 + 0.28 * k
        slab(p, (x - 0.12, -0.12, 1.4), (x + 0.12, 0.02, 3.0 + 0.35 * (k % 2)), 0.01, "plank")
    for s in (-1, 1):
        p.tube([(0.65 * s, 0.9, 0.1, 0.09, 0.09), (0.65 * s, 0.9, 2.0, 0.08, 0.08)], sides=6, steps=1, mat="wood")
        p.ball((0.65 * s, 0.9, 2.1), 0.15, "flame")
    for _ in range(16):
        a = rng.uniform(0, pi)
        p.ball((1.9 * cos(a), 0.4 + 0.9 * sin(a), 0.12 + rng.uniform(0, 0.12)), rng.uniform(0.1, 0.18), "gold")


# --- Świątynia korzeni -----------------------------------------------------------------
def root(p, points, r, mat="wood"):
    n = len(points) - 1
    p.tube([(*at, r * (1 - 0.75 * k / n), r * (1 - 0.75 * k / n)) for k, at in enumerate(points)], sides=7, steps=3, mat=mat, around=1)


def coil(p, r, low, high, turns, thick, start_at=0.0, mat="wood"):
    steps = int(turns * 7)
    p.tube([(r * cos(start_at + 2 * pi * turns * k / steps), r * sin(start_at + 2 * pi * turns * k / steps), low + (high - low) * k / steps, thick, thick) for k in range(steps + 1)], sides=6, steps=1, mat=mat, around=1)


def web(p, middle, size, y):
    """Pajęczyna z cienkich nici w pionie."""
    x0, z0 = middle
    for k in range(8):
        a = pi * k / 4 + 0.2
        p.tube([(x0, y, z0, 0.012, 0.012), (x0 + size * cos(a), y, z0 + size * sin(a), 0.012, 0.012)], sides=4, steps=1, mat="snow")
    for ring in (0.35, 0.65, 0.92):
        p.tube([(x0 + size * ring * cos(pi * k / 4 + 0.2), y, z0 + size * ring * sin(pi * k / 4 + 0.2), 0.009, 0.009) for k in range(9)], sides=4, steps=1, mat="snow")


def templegate(p):
    """Świątynia, którą połknęło drzewo: kamienna twarz, korzenie i pajęczyny."""
    doorway(p, "stone")
    slab(p, (-3.1, -3.0, 3.6), (3.1, 1.7, 4.2), 0.25, "stone")
    slab(p, (-2.3, -2.6, 4.15), (2.3, 1.3, 4.9), 0.25, "stone")
    slab(p, (-1.4, -2.2, 4.85), (1.4, 0.9, 5.5), 0.2, "stone")
    for s in (-1, 1):
        p.ball((0.75 * s, 1.75, 4.3), 0.26, "rune")
        slab(p, (min(0.4 * s, 1.15 * s), 1.6, 4.5), (max(0.4 * s, 1.15 * s), 2.0, 4.68), 0.02, "stone")
        root(p, [(0.3 * s, 0.3, 5.7), (1.7 * s, 1.5, 4.9), (2.2 * s, 2.0, 3.2), (2.4 * s, 2.3, 1.4), (3.2 * s, 3.2, -0.1)], 0.42)
        root(p, [(0.5 * s, -0.5, 5.7), (2.7 * s, 0.4, 4.4), (3.1 * s, 0.6, 2.0), (4.1 * s, 0.9, -0.2)], 0.36)
        web(p, (0.95 * s, 2.75), 0.75, 1.72)
    slab(p, (-0.2, 1.6, 3.75), (0.2, 2.05, 4.35), 0.05, "stone")
    rng = random.Random("temple")
    for x, y, z, r in ((0, -0.8, 6.1, 1.1), (-1.0, -0.6, 5.7, 0.8), (1.1, -0.9, 5.7, 0.8)):
        blob(p, (x, y, z), r, "leaf", rng, 0.75)


def rootpillar(p):
    column(p, "stone", 0.42)
    coil(p, 0.48, 0.1, 5.3, 1.6, 0.13)
    coil(p, 0.46, 0.1, 5.2, 1.4, 0.09, 2.6)
    coil(p, 0.52, 1.2, 4.6, 1.1, 0.045, 4.2, "leaf")


def rootbroken(p):
    """Kamienna głowa opleciona korzeniem."""
    slab(p, (-0.62, -0.55, -0.1), (0.62, 0.55, 1.35), 0.1, "stone")
    slab(p, (-0.72, -0.62, 1.25), (0.72, 0.62, 1.75), 0.18, "stone")
    slab(p, (-0.13, 0.42, 0.65), (0.13, 0.72, 1.1), 0.02, "stone")
    for s in (-1, 1):
        p.ball((0.3 * s, 0.53, 1.02), 0.1, "rune")
    slab(p, (-0.32, 0.45, 0.32), (0.32, 0.6, 0.45), 0.0, "dark")
    root(p, [(0.9, -0.7, -0.1), (0.72, 0.1, 0.9), (0.1, 0.5, 1.75), (-0.65, 0.2, 1.2), (-0.95, -0.4, 0.0)], 0.17)


def eggs(p):
    """Jaja pająka owinięte pajęczyną."""
    for x, y, r in ((0, 0, 0.3), (0.42, 0.22, 0.22), (-0.38, 0.2, 0.25), (0.1, -0.42, 0.2), (0.12, 0.48, 0.18)):
        p.tube([(x, y, -0.02, r * 0.6, r * 0.6), (x, y, r * 0.6, r, r), (x, y, r * 1.6, r * 0.75, r * 0.75), (x, y, r * 2.1, 0.02, 0.02)], sides=10, steps=2, mat="bone", around=1)
        for k in range(4):
            a = pi * k / 2 + x
            p.tube([(x + 0.7 * r * cos(a), y + 0.7 * r * sin(a), r * 1.6, 0.01, 0.01), (x + 2.1 * r * cos(a), y + 2.1 * r * sin(a), 0.0, 0.01, 0.01)], sides=4, steps=1, mat="snow")


def glowshrooms(p):
    """Świecące grzyby."""
    for x, y, tall, r in ((0, 0, 0.7, 0.3), (0.42, 0.2, 0.45, 0.22), (-0.32, 0.3, 0.35, 0.18), (0.18, -0.35, 0.28, 0.15)):
        p.tube([(x, y, 0, 0.09 * tall + 0.03, 0.09 * tall + 0.03), (x + 0.03, y, tall, 0.045, 0.045)], sides=7, steps=2, mat="bone", around=1)
        p.tube([(x + 0.03, y, tall - 0.06, r, r), (x + 0.03, y, tall + 0.05, r * 0.92, r * 0.92), (x + 0.03, y, tall + 0.2, r * 0.35, r * 0.35)], sides=10, steps=2, mat="rune", around=1)


def templealtar(p):
    """Ołtarz z misą, przez który przerósł korzeń."""
    slab(p, (-0.92, -1.65, -0.1), (0.92, 1.65, 0.25), 0.08, "stone")
    slab(p, (-0.68, -1.35, 0.2), (0.68, 1.35, 0.95), -0.08, "stone")
    p.tube([(0, 0.3, 0.92, 0.2, 0.2), (0, 0.3, 1.1, 0.45, 0.45), (0, 0.3, 1.2, 0.48, 0.48)], sides=12, steps=1, mat="stone", around=1)
    p.tube([(0, 0.3, 1.16, 0.42, 0.42), (0, 0.3, 1.22, 0.4, 0.4)], sides=12, steps=1, mat="rune")
    root(p, [(-0.95, -1.4, 0.0), (-0.5, -0.9, 1.05), (0.3, -0.8, 1.1), (0.85, -0.5, 0.6), (1.0, 0.4, 0.0)], 0.15)


def webnest(p):
    """Gniazdo Królowej: pajęczyna między dwoma pniami i kokony."""
    slab(p, (-2.4, -2.0, -0.1), (2.4, 2.0, 0.2), 0.12, "stone")
    for s in (-1, 1):
        root(p, [(2.0 * s, -0.9, -0.1), (1.9 * s, -1.0, 2.2), (2.3 * s, -1.1, 4.0), (1.7 * s, -1.1, 5.8)], 0.42)
        root(p, [(1.2 * s, 0.7, -0.1), (1.7 * s, 0.0, 0.8), (1.95 * s, -0.8, 1.6)], 0.2)
        p.tube([(1.15 * s, -0.7, 3.4, 0.015, 0.015), (1.15 * s, -0.6, 2.7, 0.2, 0.2), (1.15 * s, -0.6, 2.0, 0.27, 0.27), (1.15 * s, -0.6, 1.4, 0.03, 0.03)], sides=9, steps=2, mat="bone", around=1)
    web(p, (0, 2.6), 2.1, -1.0)
    web(p, (0.1, 2.5), 1.7, -0.92)
    for x, y, r in ((0, 0.2, 0.42), (0.6, 0.6, 0.3), (-0.65, 0.5, 0.34), (-0.2, 1.0, 0.25)):
        p.tube([(x, y, 0.15, r * 0.6, r * 0.6), (x, y, 0.15 + r * 0.7, r, r), (x, y, 0.15 + r * 1.7, r * 0.7, r * 0.7), (x, y, 0.15 + r * 2.1, 0.02, 0.02)], sides=10, steps=2, mat="bone", around=1)


# --- Zatopione podziemia ------------------------------------------------------------------
def slimegate(p):
    """Zapadnięta wieża na bagnach: krzywe mury, pnącza i zielone latarnie."""
    doorway(p, "stone")
    for k in range(9):  # resztki okrągłej wieży
        a = pi * (k + 0.5) / 9 + pi
        x, y, tall = 2.6 * cos(a), -0.7 + 2.2 * sin(a), 5.6 - 1.7 * abs(cos(a * 2.7))
        slab(p, (x - 0.55, y - 0.45, 0), (x + 0.55, y + 0.45, tall), 0.06, "stone")
    for s in (-1, 1):
        p.tube([(2.05 * s, 2.1, -0.2, 0.42, 0.42), (2.1 * s, 2.1, 1.5, 0.34, 0.34), (2.0 * s, 2.05, 3.5, 0.3, 0.3)], sides=9, steps=2, mat="stone", around=2)
        p.tube([(2.95 * s, 2.7, -0.3, 0.1, 0.1), (3.0 * s, 2.8, 2.2, 0.07, 0.07), (2.75 * s, 3.1, 2.5, 0.05, 0.05)], sides=6, steps=3, mat="wood", around=1)
        p.ball((2.72 * s, 3.12, 2.2), 0.2, "rune")
        for k in range(5):  # zwisające glony
            x = (0.3 + 0.42 * k) * s
            p.tube([(x, 1.75, 3.5, 0.09, 0.05), (x + 0.05, 1.9, 3.0, 0.08, 0.04), (x, 1.88, 2.5 - 0.25 * (k % 3), 0.01, 0.01)], sides=5, steps=2, mat="leaf", around=1)
    p.tube([(-2.2, 2.0, 3.6, 0.33, 0.33), (2.2, 2.0, 3.45, 0.33, 0.33)], sides=8, steps=2, mat="stone", around=2)
    skull(p, (0, 2.3, 3.6), 0.36, "rune")
    pebbles(p, "stone", "ruina", 7, 1.0)


def slimepillar(p):
    """Filar porośnięty glonami i małżami; do jednej trzeciej jest ciemny od wody."""
    column(p, "stone", 0.46)
    p.tube([(0, 0, 0.4, 0.56, 0.56), (0, 0, 1.2, 0.52, 0.52), (0, 0, 1.45, 0.47, 0.47)], sides=10, steps=1, mat="turf", around=2)
    for k in range(9):
        a, z = 2.4 * k, 1.5 + 0.38 * k
        p.tube([(0.47 * cos(a), 0.47 * sin(a), z, 0.08, 0.08), (0.56 * cos(a), 0.56 * sin(a), z - 0.35, 0.06, 0.06), (0.52 * cos(a), 0.52 * sin(a), z - 0.8, 0.01, 0.01)], sides=5, steps=2, mat="leaf", around=1)
        p.ball((0.52 * cos(a + 1), 0.52 * sin(a + 1), 0.55 + 0.09 * k), 0.07, "bone")


def slimebroken(p):
    """Złamana kolumna w kałuży szlamu."""
    p.tube([(0, 0, 0.02, 0.98, 0.98), (0, 0, 0.06, 0.8, 0.8)], sides=14, steps=1, mat="water")
    p.tube([(0, 0, -0.1, 0.5, 0.5), (0, 0, 1.2, 0.46, 0.46), (0.1, 0.05, 1.75, 0.35, 0.3), (0.2, 0.1, 2.0, 0.08, 0.1)], sides=9, steps=2, mat="stone", around=2)
    p.tube([(0, 0, 0.0, 0.56, 0.56), (0, 0, 0.6, 0.5, 0.5)], sides=9, steps=1, mat="turf", around=2)
    for a in (0.5, 2.2, 4.0):
        p.tube([(0.4 * cos(a), 0.4 * sin(a), 1.5, 0.08, 0.08), (0.52 * cos(a), 0.52 * sin(a), 0.9, 0.06, 0.06), (0.48 * cos(a), 0.48 * sin(a), 0.4, 0.01, 0.01)], sides=5, steps=2, mat="leaf", around=1)


def slimepuddle(p):
    """Kałuża z bąblami i czaszką."""
    p.tube([(0, 0, 0.02, 0.85, 0.7), (0, 0, 0.07, 0.65, 0.52)], sides=14, steps=1, mat="water")
    for x, y, r in ((0.3, 0.1, 0.14), (-0.25, -0.2, 0.1), (0.05, 0.35, 0.08), (-0.45, 0.15, 0.07)):
        p.ball((x, y, 0.07), r, "water")
    skull(p, (-0.1, 0.05, 0.2), 0.16)


def slimejars(p):
    """Słoje z czymś, co świeci."""
    for x, y, tall, mat in ((0, 0, 0.8, "rune"), (0.5, 0.2, 0.55, "leaf"), (-0.35, 0.4, 0.45, "water")):
        p.tube([(x, y, 0, 0.2, 0.2), (x, y, tall * 0.7, 0.23, 0.23), (x, y, tall * 0.9, 0.12, 0.12)], sides=10, steps=2, mat=mat, around=1)
        p.tube([(x, y, tall * 0.88, 0.14, 0.14), (x, y, tall, 0.13, 0.13)], sides=8, steps=1, mat="wood", around=1)


def rottenboat(p):
    """Zatopiona łódka, w której rosną nenufary."""
    for s in (-1, 1):
        for k in range(3):
            z, out = 0.15 + 0.3 * k, 0.45 + 0.17 * k
            p.tube([(0.05 * s, -1.6, z + 0.25, 0.04, 0.15), (out * s, -0.8, z, 0.05, 0.17), (out * 1.08 * s, 0.2, z, 0.05, 0.17), (out * 0.75 * s, 1.1, z + 0.05, 0.05, 0.16), (0.05 * s, 1.6, z + 0.35, 0.04, 0.15)], sides=5, steps=3, mat="wood", around=1)
    slab(p, (-0.55, -1.1, 0.05), (0.55, 1.1, 0.55), -0.12, "water")
    slab(p, (-0.75, -0.25, 0.85), (0.75, 0.1, 0.95), 0.0, "plank")
    for x, y in ((0.2, 0.6), (-0.25, -0.7), (0.3, -0.5)):
        p.tube([(x, y, 0.56, 0.22, 0.2), (x, y, 0.59, 0.2, 0.18)], sides=9, steps=1, mat="leaf", around=1)
    p.ball((0.2, 0.6, 0.68), 0.09, "paint")


def slimeidol(p):
    """Kamienny ropuch, na którym przesiaduje Bagienny Potwór."""
    slab(p, (-2.4, -2.0, -0.1), (2.4, 2.0, 0.25), 0.12, "stone")
    p.tube([(0, 1.5, 0.27, 1.9, 0.5), (0, 1.5, 0.3, 1.7, 0.4)], sides=12, steps=1, mat="water")
    p.tube([(0, -1.6, 1.0, 1.0, 0.9), (0, -0.7, 1.35, 1.55, 1.25), (0, 0.3, 1.5, 1.35, 1.1), (0, 0.95, 1.55, 0.9, 0.7), (0, 1.15, 1.5, 0.4, 0.3)], sides=14, steps=3, mat="stone", around=3)
    p.tube([(-0.95, 0.85, 1.55, 0.05, 0.05), (0, 1.27, 1.35, 0.06, 0.06), (0.95, 0.85, 1.55, 0.05, 0.05)], sides=6, steps=3, mat="dark")
    for s in (-1, 1):
        p.ball((0.7 * s, 0.35, 2.65), 0.42, "stone")
        p.ball((0.74 * s, 0.62, 2.72), 0.25, "rune")
        p.tube([(1.3 * s, 0.2, 1.2, 0.4, 0.45), (1.75 * s, 0.6, 0.7, 0.3, 0.3), (1.6 * s, 1.1, 0.3, 0.32, 0.14)], sides=8, steps=2, mat="stone", around=1)
        for k in range(4):
            p.tube([((0.5 + 0.28 * k) * s, -0.4, 2.55 - 0.15 * k, 0.1, 0.1), ((0.7 + 0.32 * k) * s, 0.0 + 0.1 * k, 2.0 - 0.15 * k, 0.07, 0.07), ((0.72 + 0.33 * k) * s, 0.2, 1.3 - 0.15 * k, 0.01, 0.01)], sides=5, steps=2, mat="leaf", around=1)


# --- miecze ---------------------------------------------------------------------------------
def hilt(p, x, z, grip, guard, wide=0.13, gem="paint"):
    p.tube([(x, -0.12, z, 0.015, 0.015), (x, 0.09, z, 0.018, 0.018)], sides=7, steps=1, mat=grip, around=1)
    p.ball((x, -0.145, z), 0.033, gem)
    p.tube([(x, 0.1, z - wide, 0.01, 0.012), (x, 0.095, z, 0.022, 0.028), (x, 0.1, z + wide, 0.01, 0.012)], sides=7, steps=2, mat=guard)


def flamesword(p):
    """Falista klinga prosto z pieca, z płomieniami na krawędzi."""
    def build(x, z):
        hilt(p, x, z, "dark", "iron", 0.12, "lava")
        p.tube([(x, 0.1 + 0.1 * k, z + 0.016 * (-1) ** k, 0.009, 0.04 - 0.002 * k) for k in range(9)] + [(x, 1.04, z, 0.002, 0.003)], sides=8, steps=2, mat="lava", around=1)
        p.tube([(x, 0.1, z, 0.013, 0.016), (x, 0.8, z, 0.011, 0.006)], sides=6, steps=1, mat="dark", around=1)
        for k in range(6):
            s = (-1) ** k
            p.cone((x, 0.22 + 0.12 * k, z + 0.03 * s), (x, 0.36 + 0.12 * k, z + 0.09 * s), 0.013, "lava")
    blade(p, build)


def frostsword(p):
    """Klinga z sopla lodu."""
    def build(x, z):
        hilt(p, x, z, "cloth", "bone", 0.11, "rune")
        p.tube([(x, 0.1, z, 0.018, 0.042), (x, 0.45, z, 0.015, 0.036), (x, 0.8, z, 0.01, 0.028), (x, 1.02, z, 0.002, 0.003)], sides=6, steps=1, mat="rune", around=1)
        for y, long, s in ((0.14, 0.13, 1), (0.16, 0.13, -1), (0.36, 0.1, 1), (0.5, 0.09, -1)):
            p.cone((x, y, z + 0.03 * s), (x, y + long, z + 0.1 * s), 0.016, "snow")
    blade(p, build)


def goldpick(p):
    """Złoty kilof mistrza górników."""
    def build(x, z):
        p.tube([(x, -0.2, z, 0.016, 0.016), (x, 0.72, z, 0.02, 0.02)], sides=7, steps=1, mat="wood", around=1)
        p.tube([(x, 0.52, z - 0.34, 0.003, 0.003), (x, 0.64, z - 0.2, 0.016, 0.022), (x, 0.69, z, 0.03, 0.036), (x, 0.64, z + 0.2, 0.016, 0.022), (x, 0.52, z + 0.34, 0.003, 0.003)], sides=7, steps=3, mat="gold", around=1)
        p.ball((x, 0.74, z), 0.035, "rune")
        for y in (-0.14, 0.05):
            p.tube([(x, y, z, 0.022, 0.022), (x, y + 0.05, z, 0.022, 0.022)], sides=7, steps=1, mat="gold")
    blade(p, build)


def fangblade(p):
    """Zakrzywiona szabla z kła Królowej Pająków."""
    def build(x, z):
        hilt(p, x, z, "wood", "leaf", 0.09, "rune")
        p.tube([(x, 0.09, z, 0.02, 0.034), (x, 0.35, z - 0.02, 0.018, 0.046), (x, 0.65, z + 0.03, 0.013, 0.04), (x, 0.88, z + 0.13, 0.008, 0.022), (x, 1.0, z + 0.24, 0.002, 0.003)], sides=8, steps=3, mat="bone", around=1)
        for k in range(4):
            p.cone((x, 0.22 + 0.13 * k, z - 0.04 + 0.015 * k), (x, 0.3 + 0.13 * k, z - 0.095 + 0.02 * k), 0.014, "leaf")
        p.tube([(x, 0.1, z, 0.024, 0.038), (x, 0.17, z, 0.023, 0.041)], sides=8, steps=1, mat="wood", around=1)
    blade(p, build)


def bogtrident(p):
    """Trójząb z zatopionych podziemi."""
    def build(x, z):
        p.tube([(x, -0.35, z, 0.014, 0.014), (x, 0.62, z, 0.018, 0.018)], sides=7, steps=1, mat="wood", around=1)
        p.tube([(x, 0.6, z - 0.15, 0.012, 0.014), (x, 0.58, z, 0.024, 0.028), (x, 0.6, z + 0.15, 0.012, 0.014)], sides=7, steps=2, mat="gold")
        for s, long in ((-1, 0.92), (0, 1.05), (1, 0.92)):
            p.tube([(x, 0.6, z + 0.14 * s, 0.014, 0.016), (x, long - 0.12, z + 0.15 * s, 0.013, 0.018), (x, long, z + 0.13 * s, 0.002, 0.003)], sides=6, steps=1, mat="gold", around=1)
        p.ball((x, 0.6, z), 0.036, "rune")
        p.tube([(x, 0.4, z, 0.026, 0.026), (x + 0.03, 0.33, z + 0.03, 0.03, 0.012), (x + 0.02, 0.2, z + 0.05, 0.004, 0.004)], sides=5, steps=2, mat="leaf", around=1)
    blade(p, build)


SWORDS = [flamesword, frostsword, goldpick, fangblade, bogtrident]
BUILDERS = [forgegate, lavapillar, lavabroken, coalheap, smithtools, anvil, cauldron,
            icegate, icepillar, icebroken, snowheap, frosturns, icecoffin, icethrone,
            minegate, mineprop, minebroken, orepile, minetools, minecart, molehill,
            templegate, rootpillar, rootbroken, eggs, glowshrooms, templealtar, webnest,
            slimegate, slimepillar, slimebroken, slimepuddle, slimejars, rottenboat, slimeidol, *SWORDS]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ not in only:
            continue
        if build in SWORDS:
            start(ALL_SLOTS)
            part = Part(build.__name__.capitalize(), empty("Root"))
            build(part)
            part.build()
            export(MODELS / f"{build.__name__}.glb")
        else:
            make(build.__name__, build, ALL_SLOTS, small={"stone": 0.03})
