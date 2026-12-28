"""Buduje różne gatunki drzew, krzaków i kwiatów (.glb) dla trzech stref klimatycznych.

Użycie: blender --background --factory-startup --python tools/models/generate_forest.py
Materiały: leaves, bark, flower, fruit mają kolory z gry, a frost (biały), dark i stem są stałe.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, blob, empty, export, frond, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["leaves", "bark", "flower", "fruit", "frost", "dark", "stem"]


def plant(name):
    """Dekorator: buduje model i zapisuje tylko te materiały, których używa."""
    def run(shape):
        for slots in (SLOTS, None):
            if slots is None:
                slots = [SLOTS[i] for i in sorted(set(part.mats))]
            start(slots)
            part = Part(name.capitalize(), empty("Root"))
            shape(part, random.Random(name))
        part.build()
        export(MODELS / f"{name}.glb")
    return run


def trunk(p, points, mat="bark", sides=7, steps=2):
    p.tube([(x, y, z, r, r) for x, y, z, r in points], sides=sides, steps=steps, mat=mat, around=1)


def around(n, shift=0.0):
    return [(k, 2 * pi * k / n + shift) for k in range(n)]


def bud(p, at, r, mat):
    x, y, z = at
    p.tube([(x, y, z - r, 0.01, 0.01), (x, y, z, r, r), (x, y, z + r, 0.01, 0.01)], sides=4, steps=1, mat=mat, around=1)


def on_blob(rng, at, r):
    """Punkt na górnej połowie bryły liści."""
    a, up = rng.uniform(0, 2 * pi), rng.uniform(-0.15, 0.9)
    flat = (1 - up * up) ** 0.5
    return at[0] + r * flat * cos(a), at[1] + r * flat * sin(a), at[2] + r * 0.85 * up


@plant("birch")
def birch(p, rng):
    trunk(p, [(0, 0, -0.5, 0.2), (0.05, 0, 1.5, 0.15), (-0.05, 0.05, 3.6, 0.11), (0.05, 0, 6.0, 0.04)], "frost")
    for k in range(9):  # ciemne kreski na białej korze
        a, z = 2.4 * k, 0.35 + 0.42 * k
        r = 0.175 - 0.016 * z
        bud(p, (r * cos(a) * 0.85, r * sin(a) * 0.85, z), 0.06, "dark")
    for k, a in around(5):
        z = 2.7 + 0.55 * k
        r = 1.2 - 0.12 * k
        trunk(p, [(0, 0, z - 0.6, 0.05), (r * 0.8 * cos(a * 2), r * 0.8 * sin(a * 2), z, 0.02)], "frost", 5, 1)
        blob(p, (r * 0.75 * cos(a * 2), r * 0.75 * sin(a * 2), z), r * 0.85, "leaves", rng, 0.8)
    blob(p, (0, 0, 5.4), 1.0, "leaves", rng, 1.2)


@plant("oak")
def oak(p, rng):
    trunk(p, [(0, 0, -0.6, 0.85), (0, 0, 0.35, 0.5), (0.1, 0, 1.6, 0.42), (0, 0, 2.6, 0.36)], sides=9)
    for k, a in around(6):
        tip = (2.0 * cos(a), 2.0 * sin(a), 3.7 + 0.35 * (k % 2))
        trunk(p, [(0, 0, 2.0, 0.26), (1.0 * cos(a), 1.0 * sin(a), 2.9, 0.17), (*tip, 0.08)], sides=5, steps=1)
        blob(p, tip, rng.uniform(1.25, 1.5), "leaves", rng, 0.75)
    blob(p, (0, 0, 5.0), 2.0, "leaves", rng, 0.75)


@plant("willow")
def willow(p, rng):
    trunk(p, [(0, 0, -0.5, 0.5), (0.1, 0, 1.0, 0.33), (0.3, 0.1, 2.6, 0.26), (0.1, 0, 3.6, 0.15)], sides=8)
    blob(p, (0.1, 0, 4.0), 1.5, "leaves", rng, 0.6)
    for ring, (n, out, low) in enumerate(((13, 1.9, 0.7), (9, 1.25, 1.4))):
        for k, a in around(n, ring * 0.3):  # długie, zwisające witki
            r, w, end = out * rng.uniform(0.9, 1.1), 0.27, low + rng.uniform(-0.3, 0.4)
            base = len(p.verts)
            path = [(0.45 * r, 4.55), (0.85 * r, 4.1), (r, 3.1), (1.03 * r, end + 0.8), (0.98 * r, end)]
            for i, (d, z) in enumerate(path):
                half = w * (1 - 0.18 * i)
                for s in (-1, 1):
                    p.verts.append(Vector((0.1 + d * cos(a) - s * half * sin(a), d * sin(a) + s * half * cos(a), z)))
            for i in range(len(path) - 1):
                b = base + 2 * i
                p.face([b, b + 1, b + 3, b + 2], [(0, i / 2), (0.5, i / 2), (0.5, (i + 1) / 2), (0, (i + 1) / 2)], "leaves")


@plant("appletree")
def appletree(p, rng):
    trunk(p, [(0, 0, -0.5, 0.32), (0.08, 0, 0.8, 0.2), (0, 0.05, 1.8, 0.15)])
    crowns = [((0, 0, 2.9), 1.15)] + [((0.85 * cos(a), 0.85 * sin(a), 2.3), 0.85) for _, a in around(4)]
    for at, r in crowns:
        blob(p, at, r, "leaves", rng)
    for k in range(20):
        at, r = crowns[k % len(crowns)]
        bud(p, on_blob(rng, at, r * 1.0), 0.13, "fruit")


@plant("poplar")
def poplar(p, rng):
    trunk(p, [(0, 0, -0.5, 0.26), (0, 0, 1.4, 0.17)])
    p.tube([(0, 0, 0.8, 0.12, 0.12), (0.05, 0, 1.6, 0.62, 0.6), (-0.04, 0.05, 3.2, 0.85, 0.8), (0.04, 0, 5.0, 0.68, 0.72),
            (0, 0, 6.8, 0.36, 0.34), (0, 0, 8.0, 0.02, 0.02)], sides=9, steps=2, mat="leaves", around=2)


@plant("deadtree")
def deadtree(p, rng):
    trunk(p, [(0, 0, -0.5, 0.42), (0.05, 0, 0.8, 0.25), (-0.1, 0.1, 2.4, 0.17), (0.2, 0, 4.0, 0.05)])
    for k, a in around(6):
        z, r = 1.3 + 0.4 * k, 1.5 - 0.14 * k
        a *= 2.3
        mid, tip = (0.5 * r * cos(a), 0.5 * r * sin(a), z + 0.35), (r * cos(a + 0.3), r * sin(a + 0.3), z + 1.1)
        trunk(p, [(0, 0, z, 0.1), (*mid, 0.065), (*tip, 0.015)], sides=5)
        trunk(p, [(*mid, 0.05), (mid[0] + 0.5 * cos(a - 0.9), mid[1] + 0.5 * sin(a - 0.9), z + 0.85, 0.01)], sides=4, steps=1)


@plant("snowpine")
def snowpine(p, rng):
    trunk(p, [(0, 0, -0.6, 0.3), (0, 0, 1.4, 0.2)], steps=1)
    for z, r, h in ((0.9, 1.6, 2.0), (2.1, 1.3, 1.9), (3.3, 0.98, 1.7), (4.4, 0.62, 1.6)):
        p.tube([(0, 0, z + 0.12, r * 0.3, r * 0.3), (0, 0, z, r, r), (0, 0, z + h * 0.45, r * 0.5, r * 0.5),
                (0, 0, z + h, 0.02, 0.02)], sides=9, steps=1, mat="leaves", around=2)
        p.tube([(0, 0, z + h * 0.2, r * 0.6, r * 0.6), (0, 0, z + h * 0.17, r * 0.84, r * 0.84), (0, 0, z + h * 0.52, r * 0.52, r * 0.52),
                (0, 0, z + h * 1.06, 0.03, 0.03)], sides=9, steps=1, mat="frost", around=1)


@plant("berrybush")
def berrybush(p, rng):
    parts = [((0, 0, 0.5), 0.72), ((0.55, 0.2, 0.35), 0.5), ((-0.5, 0.25, 0.36), 0.52), ((0.1, -0.5, 0.33), 0.48)]
    for at, r in parts:
        blob(p, at, r, "leaves", rng)
    for k in range(18):
        at, r = parts[k % 4]
        bud(p, on_blob(rng, at, r), 0.085, "fruit")


@plant("juniper")
def juniper(p, rng):
    for x, y, h, r in ((0, 0, 2.1, 0.4), (0.45, 0.1, 1.4, 0.32), (-0.35, 0.3, 1.6, 0.33), (0.05, -0.42, 1.2, 0.3)):
        p.tube([(x, y, -0.2, r * 0.6, r * 0.6), (x, y, h * 0.35, r, r), (x * 1.3, y * 1.3, h * 0.75, r * 0.6, r * 0.6),
                (x * 1.4, y * 1.4, h, 0.02, 0.02)], sides=8, steps=1, mat="leaves", around=1)


@plant("lavender")
def lavender(p, rng):
    blob(p, (0, 0, 0.12), 0.42, "leaves", rng, 0.7)
    for k in range(15):
        a, d = 2.4 * k, 0.09 * k ** 0.5
        x, y, lean = d * cos(a), d * sin(a), 1.9
        h = rng.uniform(0.65, 0.9)
        trunk(p, [(x, y, 0.2, 0.014), (x * lean, y * lean, h, 0.01)], "stem", 3, 1)
        p.tube([(x * 1.6, y * 1.6, h - 0.22, 0.02, 0.02), (x * 1.8, y * 1.8, h - 0.1, 0.055, 0.055), (x * 2.1, y * 2.1, h + 0.12, 0.01, 0.01)],
               sides=5, steps=1, mat="flower", around=1)


@plant("reeds")
def reeds(p, rng):
    for k in range(11):
        a, d = 2.4 * k, 0.13 * k ** 0.5
        x, y, h = d * cos(a), d * sin(a), rng.uniform(1.3, 2.0)
        frond(p, (x, y, -0.05), a, 0.45, 0.05, -h * 0.75, "stem", 3)
        if k % 2 == 0:
            p.tube([(x, y, -0.1, 0.018, 0.018), (x * 1.3, y * 1.3, h, 0.014, 0.014)], sides=4, steps=1, mat="stem")
            p.tube([(x * 1.3, y * 1.3, h - 0.3, 0.02, 0.02), (x * 1.3, y * 1.3, h - 0.26, 0.055, 0.055),
                    (x * 1.3, y * 1.3, h, 0.055, 0.055), (x * 1.3, y * 1.3, h + 0.04, 0.012, 0.012)], sides=6, steps=1, mat="dark")


@plant("mushrooms")
def mushrooms(p, rng):
    for x, y, h, r in ((0, 0, 0.42, 0.26), (0.36, 0.12, 0.27, 0.18), (-0.24, 0.28, 0.2, 0.13), (0.1, -0.33, 0.24, 0.16)):
        p.tube([(x, y, -0.08, r * 0.38, r * 0.38), (x, y, h, r * 0.25, r * 0.25)], sides=7, steps=1, mat="frost")
        p.tube([(x, y, h - 0.03, r * 0.3, r * 0.3), (x, y, h - 0.05, r, r), (x, y, h + r * 0.38, r * 0.78, r * 0.78), (x, y, h + r * 0.68, 0.02, 0.02)],
               sides=10, steps=2, mat="flower")
        for k, a in around(5, x):
            bud(p, (x + r * 0.72 * cos(a), y + r * 0.72 * sin(a), h + r * 0.4), r * 0.15, "frost")


@plant("wildflowers")
def wildflowers(p, rng):
    for k in range(8):
        a, d = 2.4 * k, 0.2 * k ** 0.5
        x, y, h = d * cos(a), d * sin(a), rng.uniform(0.3, 0.55)
        p.tube([(x, y, -0.05, 0.014, 0.014), (x, y, h, 0.01, 0.01)], sides=3, steps=1, mat="stem")
        p.tube([(x, y, h - 0.02, 0.02, 0.02), (x, y, h + 0.03, 0.1, 0.1), (x, y, h + 0.02, 0.03, 0.03)], sides=6, steps=1, mat="flower")
        bud(p, (x, y, h + 0.03), 0.035, "dark")


@plant("banana")
def banana(p, rng):
    for x, y, h in ((0, 0, 2.3), (0.7, 0.3, 1.6)):
        trunk(p, [(x, y, -0.4, 0.24), (x, y, h * 0.6, 0.17), (x, y, h, 0.1)], "stem")
        for k, a in around(7, x):
            frond(p, (x, y, h - 0.1), a, 1.75 + 0.25 * (k % 2), 0.36, 0.6 + 0.45 * (k % 3), "leaves", 5)
    for row in range(4):  # kiść bananów
        for k, a in around(6, row * 0.5):
            r, z = 0.15 - 0.015 * row, 1.75 - 0.16 * row
            x, y = 0.4 + r * cos(a), -0.12 + r * sin(a)
            trunk(p, [(x, y, z - 0.06, 0.045), (x + 0.09 * cos(a), y + 0.09 * sin(a), z + 0.13, 0.015)], "fruit", 5, 1)
    trunk(p, [(0, 0, 2.2, 0.05), (0.35, -0.1, 2.25, 0.045), (0.4, -0.12, 1.1, 0.03)], "stem", 5)


@plant("banyan")
def banyan(p, rng):
    trunk(p, [(0, 0, -0.6, 1.0), (0, 0, 0.6, 0.55), (0, 0, 2.6, 0.45)], sides=9)
    for k, a in around(7):
        x, y = 2.3 * cos(a), 2.3 * sin(a)
        trunk(p, [(0, 0, 2.2, 0.28), (0.5 * x, 0.5 * y, 3.1, 0.18), (x, y, 3.5, 0.1)], sides=5, steps=1)
        blob(p, (x, y, 4.0), rng.uniform(1.2, 1.45), "leaves", rng, 0.6)
        for d in (0.55, 0.95):  # korzenie powietrzne schodzące z gałęzi
            q = rng.uniform(-0.15, 0.15)
            trunk(p, [(d * x + q, d * y, 3.3, 0.05), (d * x, d * y + q, 1.6, 0.045), (d * x + q, d * y - q, -0.5, 0.09)], sides=4, steps=1)
    blob(p, (0, 0, 4.7), 2.1, "leaves", rng, 0.6)


@plant("bamboo")
def bamboo(p, rng):
    for k in range(9):
        a, d = 2.4 * k, 0.24 * k ** 0.5
        x, y, h = d * cos(a), d * sin(a), rng.uniform(4.2, 6.2)
        lean = 1.5 + 0.7 * d
        rings = []
        for i in range(8):  # kolanka na łodydze
            t = i / 7
            rings += [(x * (1 + lean * t * t), y * (1 + lean * t * t), h * t - 0.2, 0.062 - 0.03 * t)]
        trunk(p, rings[::2] + rings[-1:], "stem", 4, 1)
        for i in range(2, 8):
            q = rings[i]
            if i > 3:
                for s in (0, 2.2):
                    frond(p, q[:3], a + 1.3 * i + s, 0.8, 0.13, 0.55, "leaves", 2)


@plant("bigleaf")
def bigleaf(p, rng):
    for k in range(10):
        a, up = 2.4 * k, 0.5 + 0.06 * k
        r = 0.75 - 0.04 * k
        x, y = 0.35 * r * cos(a), 0.35 * r * sin(a)
        trunk(p, [(0, 0, -0.05, 0.03), (x, y, up, 0.015)], "stem", 4, 1)
        frond(p, (x, y, up), a, r * 1.25, 0.36, 0.55, "leaves", 4)


@plant("agave")
def agave(p, rng):
    for ring, (n, tilt) in enumerate(((10, 0.35), (8, 0.8), (5, 1.4))):
        for k, a in around(n, ring * 0.35):
            out, up = 0.95 * cos(tilt), 0.95 * sin(tilt)
            p.tube([(0.08 * cos(a), 0.08 * sin(a), 0, 0.07, 0.04), (0.5 * out * cos(a), 0.5 * out * sin(a), 0.4 * up, 0.1, 0.035),
                    (out * cos(a), out * sin(a), up + 0.05, 0.006, 0.006)], sides=4, steps=1, mat="leaves", around=1)


@plant("frostbush")
def frostbush(p, rng):
    """Zimowy krzew: gołe gałązki, czapa śniegu i czerwone jagody."""
    for k in range(13):
        a, d = 2.4 * k, 0.07 * k
        tip = (d * cos(a), d * sin(a), 1.15 - 0.045 * k)
        trunk(p, [(0, 0, -0.1, 0.045), (0.45 * tip[0], 0.45 * tip[1], 0.5, 0.03), (*tip, 0.01)], sides=4, steps=1)
        for j in range(3):
            t = 0.65 + 0.16 * j
            bud(p, (tip[0] * t + 0.06 * cos(a + j * 2), tip[1] * t + 0.06 * sin(a + j * 2), tip[2] * t + 0.08), 0.06, "fruit")
        if k % 3 == 0:
            bud(p, (tip[0], tip[1], tip[2] + 0.02), 0.13, "frost")
