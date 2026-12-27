"""Buduje rośliny i skałę: assets/models/{tree,pine,bush,boulder}.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_plants.py
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"


def blob(part, at, r, mat, rng, squash=0.85):
    """Nierówna bryła liści lub skały."""
    x, y, z = at
    rings = []
    for i in range(6):
        a = pi * i / 5
        w = max(r * sin(a), 0.02) * rng.uniform(0.88, 1.14)
        rings.append((x + rng.uniform(-0.08, 0.08) * r, y + rng.uniform(-0.08, 0.08) * r,
                      z - r * squash * cos(a), w, w * rng.uniform(0.9, 1.1)))
    part.tube(rings, sides=9, steps=1, mat=mat, around=2)


rng = random.Random(4)
start(["leaves", "bark"])
tree = Part("Tree", empty("Root"))
tree.tube([(0, 0, -0.6, 0.42, 0.42), (0, 0, 0.4, 0.27, 0.27), (0.08, 0, 2.0, 0.2, 0.2),
           (0.0, 0.1, 3.6, 0.12, 0.12)], sides=7, steps=1, mat="bark", around=1)
blob(tree, (0, 0, 4.7), 1.75, "leaves", rng)
for k in range(4):
    a = 2 * pi * k / 4 + 0.4
    blob(tree, (1.15 * cos(a), 1.15 * sin(a), 3.75 + rng.uniform(-0.25, 0.4)),
         rng.uniform(1.0, 1.3), "leaves", rng)
tree.build()
export(MODELS / "tree.glb")

start(["leaves", "bark"])
pine = Part("Pine", empty("Root"))
pine.tube([(0, 0, -0.6, 0.32, 0.32), (0, 0, 1.6, 0.2, 0.2)], sides=7, steps=1, mat="bark", around=1)
for z, r, h in ((1.1, 1.75, 2.3), (2.4, 1.4, 2.1), (3.7, 1.02, 1.9), (4.9, 0.62, 1.7)):
    pine.tube([(0, 0, z + 0.12, r * 0.3, r * 0.3), (0, 0, z, r, r), (0, 0, z + h * 0.45, r * 0.5, r * 0.5),
               (0, 0, z + h, 0.02, 0.02)], sides=9, steps=1, mat="leaves", around=2)
pine.build()
export(MODELS / "pine.glb")

start(["leaves"])
bush = Part("Bush", empty("Root"))
for x, y, r in ((0, 0, 0.7), (0.55, 0.15, 0.5), (-0.45, 0.3, 0.52), (0.05, -0.5, 0.45)):
    blob(bush, (x, y, r * 0.55), r, "leaves", rng)
bush.build()
export(MODELS / "bush.glb")

start(["rock"])
boulder = Part("Boulder", empty("Root"))
blob(boulder, (0, 0, 0.35), 1.0, "rock", rng, 0.75)
boulder.build()
export(MODELS / "boulder.glb")

start(["leaves", "bark", "fruit"])
palm = Part("Palm", empty("Root"))
palm.tube([(0, 0, -0.6, 0.3, 0.3), (0.12, 0, 1.0, 0.2, 0.2), (0.55, 0, 3.4, 0.15, 0.15),
           (1.25, 0, 5.8, 0.13, 0.13)], sides=7, steps=3, mat="bark", around=1)
for k in range(9):
    a = 2 * pi * k / 9 + (k % 2) * 0.15
    droop = 1.5 + 0.5 * (k % 3)
    edge = []
    for side in (-1, 1):  # liść to dwie połówki opadające od środkowego nerwu
        for t in (0.0, 0.25, 0.5, 0.75, 1.0) if side < 0 else (1.0, 0.75, 0.5, 0.25, 0.0):
            reach = 2.9 * t
            wide = 0.48 * sin(pi * min(t * 0.92 + 0.08, 1.0)) * side
            edge.append((1.25 + cos(a) * reach - sin(a) * wide, sin(a) * reach + cos(a) * wide,
                         5.85 + 0.9 * sin(pi * t * 0.55) - droop * t * t - abs(wide) * 0.45, 0))
    base = len(palm.verts)
    palm.verts += [Vector(p[:3]) for p in edge]
    n = len(edge)
    for i in range(4):
        quad = [base + i, base + i + 1, base + n - 2 - i, base + n - 1 - i]
        uv = [(0.1, i / 4), (0.1, (i + 1) / 4), (0.9, (i + 1) / 4), (0.9, i / 4)]
        palm.face(quad, uv, "leaves")
for k in range(3):
    a = 2 * pi * k / 3
    palm.ball((1.25 + 0.2 * cos(a), 0.2 * sin(a), 5.6), 0.17, "fruit")
palm.build()
export(MODELS / "palm.glb")

start(["leaves", "flower"])
flowers = Part("Flowers", empty("Root"))
for x, y, r in ((0, 0, 0.6), (0.5, 0.2, 0.42)):
    blob(flowers, (x, y, r * 0.55), r, "leaves", rng)
for k in range(9):
    a = 2.4 * k
    d = 0.15 + 0.065 * k
    x, y, z = d * cos(a), d * sin(a) + 0.1, 0.9 - d * 0.6
    flowers.tube([(x, y, z - 0.04, 0.02, 0.02), (x, y, z + 0.05, 0.17, 0.17), (x, y, z + 0.09, 0.02, 0.02)],
                 sides=5, steps=1, mat="flower", around=1)
flowers.build()
export(MODELS / "flowers.glb")


def frond(part, at, way, length, wide, droop, mat="leaves", pieces=4):
    """Pierzasty liść: wąski pas opadający od środka."""
    base = len(part.verts)
    x, y, z = at
    for i in range(pieces + 1):
        t = i / pieces
        w = wide * sin(pi * min(t * 0.9 + 0.1, 1.0))
        d = length * t
        h = z + length * 0.42 * sin(pi * t * 0.6) - droop * t * t
        for s in (-1, 1):
            part.verts.append(Vector((x + cos(way) * d - sin(way) * w * s, y + sin(way) * d + cos(way) * w * s, h - 0.35 * w)))
    for i in range(pieces):
        a = base + 2 * i
        part.face([a, a + 1, a + 3, a + 2], [(0, i / pieces), (1, i / pieces), (1, (i + 1) / pieces), (0, (i + 1) / pieces)], mat)


start(["leaves", "bark", "flower"])
blossom = Part("Blossom", empty("Root"))
blossom.tube([(0, 0, -0.5, 0.3, 0.3), (0.1, 0, 1.3, 0.2, 0.2)], sides=7, steps=2, mat="bark", around=1)
for k in range(5):
    a = 2 * pi * k / 5
    tip = (0.1 + 1.25 * cos(a), 1.25 * sin(a), 2.7 + 0.25 * (k % 2))
    blossom.tube([(0.1, 0, 1.2, 0.13, 0.13), (0.1 + 0.6 * cos(a), 0.6 * sin(a), 1.9, 0.09, 0.09), (*tip, 0.05, 0.05)],
                 sides=5, steps=2, mat="bark", around=1)
    blob(blossom, (tip[0], tip[1], tip[2] + 0.2), 0.8, "leaves", rng, 0.6)
    for j in range(8):
        b = 2.4 * j
        r = 0.72 * (0.35 + 0.65 * (j / 8))
        x, y, z = tip[0] + r * cos(b), tip[1] + r * sin(b), tip[2] + 0.72 - 0.4 * (r / 0.72) ** 2
        blossom.tube([(x, y, z - 0.04, 0.02, 0.02), (x, y, z + 0.05, 0.17, 0.17), (x, y, z + 0.1, 0.02, 0.02)], sides=5, steps=1, mat="flower")
blossom.build()
export(MODELS / "blossom.glb")

start(["leaves", "bark"])
fern = Part("Fern", empty("Root"))
fern.tube([(0, 0, -0.4, 0.2, 0.2), (0, 0, 1.5, 0.15, 0.15)], sides=7, steps=1, mat="bark", around=1)
for k in range(11):
    frond(fern, (0, 0, 1.45), 2 * pi * k / 11, 1.9 + 0.3 * (k % 2), 0.27, 1.1 + 0.3 * (k % 3))
fern.build()
export(MODELS / "fern.glb")

start(["leaves"])
tuft = Part("Tuft", empty("Root"))
for k in range(7):
    a = 2.4 * k
    d = 0.05 * k
    x, y = d * cos(a), d * sin(a)
    h = 0.42 - 0.03 * k
    base = len(tuft.verts)
    tuft.verts += [Vector((x - 0.035 * sin(a), y + 0.035 * cos(a), -0.03)), Vector((x + 0.035 * sin(a), y - 0.035 * cos(a), -0.03)),
                   Vector((x + 0.2 * cos(a), y + 0.2 * sin(a), h))]
    tuft.face([base, base + 1, base + 2], [(0.4, 0), (0.6, 0), (0.5, 1)], "leaves")
tuft.build()
export(MODELS / "tuft.glb")

start(["flower"])
coral = Part("Coral", empty("Root"))
for k in range(6):
    a = 2 * pi * k / 6
    lean = 0.25 + 0.12 * (k % 3)
    top = 0.9 + 0.25 * (k % 2)
    coral.tube([(0, 0, -0.2, 0.14, 0.14), (lean * 0.6 * cos(a), lean * 0.6 * sin(a), top * 0.5, 0.1, 0.1),
                (lean * 1.8 * cos(a), lean * 1.8 * sin(a), top, 0.07, 0.07)], sides=6, steps=2, mat="flower")
    coral.cone((lean * cos(a), lean * sin(a), top * 0.6), (lean * 2.2 * cos(a + 0.6), lean * 2.2 * sin(a + 0.6), top * 0.85), 0.06, "flower")
coral.build()
export(MODELS / "coral.glb")

start(["rock"])
basalt = Part("Basalt", empty("Root"))
for q in range(-2, 3):
    for r in range(-2, 3):
        if abs(q + r) > 2:
            continue
        x, y = 0.88 * (q + r / 2), 0.76 * r
        h = 3.4 - 0.75 * (abs(q) + abs(r) + abs(q + r)) / 2 + rng.uniform(-0.5, 0.6)
        basalt.tube([(x, y, -1.5, 0.49, 0.49), (x, y, h, 0.49, 0.49)], sides=6, steps=1, mat="rock", around=2)
basalt.build()
export(MODELS / "basalt.glb")

start(["snow"])
cave = Part("Icecave", empty("Root"))
steps, sides = 9, 14
for shell, grow in ((0, 0.0), (1, 1.1)):  # ściana wewnętrzna i zewnętrzna
    base = len(cave.verts)
    for i in range(steps + 1):
        y = -8 + 16 * i / steps
        for k in range(sides + 1):
            a = pi * k / sides
            wob = 1 + 0.10 * sin(i * 1.7 + k * 0.9) + 0.07 * sin(i * 0.8 - k * 2.1)
            r = 3.6 * wob + grow * (1 + 0.35 * sin(i * 2.3 + k))
            cave.verts.append(Vector((-r * cos(a), y + (0.6 if shell else 0) * sin(k), -0.8 + r * 1.25 * sin(a))))
    for i in range(steps):
        for k in range(sides):
            a = base + i * (sides + 1) + k
            ids = [a, a + 1, a + sides + 2, a + sides + 1]
            cave.face(ids if shell else ids[::-1], [(k / 5, i / 4), ((k + 1) / 5, i / 4), ((k + 1) / 5, (i + 1) / 4), (k / 5, (i + 1) / 4)], "snow")
for end in (0, steps):  # zamknięcie grubości ścian na końcach
    for k in range(sides):
        a = end * (sides + 1) + k
        b = (steps + 1) * (sides + 1) + a
        ids = [a, a + 1, b + 1, b]
        cave.face(ids if end else ids[::-1], [(0, 0), (1, 0), (1, 1), (0, 1)], "snow")
for k in range(16):
    y = -7 + 0.95 * k
    x = 1.9 * sin(k * 2.2)
    cave.cone((x, y, 3.5 - 0.22 * abs(x)), (x, y, 2.4 - 0.1 * (k % 4)), 0.17, "snow")
cave.build()
export(MODELS / "icecave.glb")
