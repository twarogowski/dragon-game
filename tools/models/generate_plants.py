"""Buduje podstawowe rośliny, skały, koral i jaskinię lodową (.glb).

Użycie: blender --background --factory-startup --python tools/models/generate_plants.py
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import MODELS, Part, blob, empty, export, frond, natural, plant, skirt, start  # noqa: E402


@plant("tree", 3, big=0.55, small={"leaves": 0.3, "bark": 0.05}, lean=0.03)
def tree(p, rng):
    bend = rng.uniform(-0.25, 0.25)
    p.tube([(0, 0, -0.6, 0.42, 0.42), (0, 0, 0.4, 0.27, 0.27), (bend, 0, 2.0, 0.2, 0.2),
            (0.0, bend, 3.6, 0.12, 0.12)], sides=7, steps=1, mat="bark", around=1)
    blob(p, (0, bend, 4.6 + rng.uniform(-0.2, 0.4)), rng.uniform(1.45, 1.85), "leaves", rng)
    for k in range(4):
        a, out = 2 * pi * k / 4 + rng.uniform(-0.6, 0.6), rng.uniform(0.85, 1.5)
        blob(p, (out * cos(a), out * sin(a), rng.uniform(3.1, 4.3)), rng.uniform(0.8, 1.4), "leaves", rng, rng.uniform(0.7, 0.95))


@plant("pine", 3, big=0.35, small={"leaves": 0.1, "bark": 0.04}, lean=0.015, shade=0.55)
def pine(p, rng):
    p.tube([(0, 0, -0.6, 0.32, 0.32), (0, 0, 1.6, 0.2, 0.2)], sides=7, steps=1, mat="bark", around=1)
    for z, r, h in ((1.1, 1.75, 2.3), (2.4, 1.4, 2.1), (3.7, 1.02, 1.9), (4.9, 0.62, 1.7)):
        skirt(p, z + rng.uniform(-0.15, 0.15), r * rng.uniform(0.88, 1.12), h, rng)


@plant("bush", 2, big=0.2, small={"leaves": 0.2})
def bush(p, rng):
    for x, y, r in ((0, 0, 0.7), (0.55, 0.15, 0.5), (-0.45, 0.3, 0.52), (0.05, -0.5, 0.45)):
        r *= rng.uniform(0.75, 1.2)
        blob(p, (x + rng.uniform(-0.15, 0.15), y + rng.uniform(-0.15, 0.15), r * 0.55), r, "leaves", rng)


@plant("boulder", 3, big=0.25, small={"rock": 0.2}, shade=0.35)
def boulder(p, rng):
    blob(p, (0, 0, 0.35), 1.0, "rock", rng, rng.uniform(0.65, 0.9))


@plant("palm", 3, big=0.3, small={"leaves": 0.1, "bark": 0.03}, thin=True)
def palm(p, rng):
    top, tall = rng.uniform(0.5, 1.7), rng.uniform(5.2, 6.2)
    p.tube([(0, 0, -0.6, 0.3, 0.3), (0.1 * top, 0, 1.0, 0.2, 0.2), (0.44 * top, 0, 3.4, 0.15, 0.15),
            (top, 0, tall, 0.13, 0.13)], sides=7, steps=3, mat="bark", around=1)
    for k in range(9):
        a = 2 * pi * k / 9 + rng.uniform(-0.22, 0.22)
        droop, long = rng.uniform(1.2, 2.9), rng.uniform(2.4, 3.2)
        edge = []
        for side in (-1, 1):  # liść to dwie połówki opadające od środkowego nerwu
            for t in (0.0, 0.25, 0.5, 0.75, 1.0) if side < 0 else (1.0, 0.75, 0.5, 0.25, 0.0):
                reach = long * t
                wide = 0.48 * sin(pi * min(t * 0.92 + 0.08, 1.0)) * side
                edge.append(Vector((top + cos(a) * reach - sin(a) * wide, sin(a) * reach + cos(a) * wide,
                                    tall + 0.05 + 0.9 * sin(pi * t * 0.55) - droop * t * t - abs(wide) * 0.45)))
        base = len(p.verts)
        p.verts += edge
        n = len(edge)
        for i in range(4):
            quad = [base + i, base + i + 1, base + n - 2 - i, base + n - 1 - i]
            p.face(quad, [(0.1, i / 4), (0.1, (i + 1) / 4), (0.9, (i + 1) / 4), (0.9, i / 4)], "leaves")
    for k in range(3):
        a = 2 * pi * k / 3 + rng.uniform(-0.4, 0.4)
        p.ball((top + 0.2 * cos(a), 0.2 * sin(a), tall - rng.uniform(0.15, 0.35)), rng.uniform(0.14, 0.19), "fruit")


@plant("flowers", 2, big=0.12, small={"leaves": 0.16})
def flowers(p, rng):
    for x, y, r in ((0, 0, 0.6), (0.5, 0.2, 0.42)):
        blob(p, (x, y, r * 0.55), r * rng.uniform(0.85, 1.15), "leaves", rng)
    for k in range(9):
        a, d = 2.4 * k + rng.uniform(-0.4, 0.4), 0.15 + 0.065 * k
        x, y, z, r = d * cos(a), d * sin(a) + 0.1, 0.9 - d * 0.6, rng.uniform(0.11, 0.2)
        p.tube([(x, y, z - 0.04, 0.02, 0.02), (x, y, z + 0.05, r, r), (x, y, z + 0.09, 0.02, 0.02)], sides=5, steps=1, mat="flower", around=1)


@plant("blossom", 2, big=0.4, small={"leaves": 0.18, "bark": 0.03}, lean=0.03)
def blossom(p, rng):
    p.tube([(0, 0, -0.5, 0.3, 0.3), (0.1, 0, 1.3, 0.2, 0.2)], sides=7, steps=2, mat="bark", around=1)
    for k in range(5):
        a, out = 2 * pi * k / 5 + rng.uniform(-0.45, 0.45), rng.uniform(0.9, 1.6)
        tip = (0.1 + out * cos(a), out * sin(a), rng.uniform(2.4, 3.3))
        p.tube([(0.1, 0, 1.2, 0.13, 0.13), (0.1 + 0.5 * out * cos(a), 0.5 * out * sin(a), 1.9, 0.09, 0.09), (*tip, 0.05, 0.05)],
               sides=5, steps=2, mat="bark", around=1)
        size = rng.uniform(0.65, 0.95)
        blob(p, (tip[0], tip[1], tip[2] + 0.2), size, "leaves", rng, 0.6)
        for j in range(8):
            b, r = 2.4 * j + rng.uniform(-0.3, 0.3), 0.9 * size * (0.35 + 0.65 * (j / 8))
            x, y, z = tip[0] + r * cos(b), tip[1] + r * sin(b), tip[2] + 0.2 + 0.62 * size - 0.45 * size * (r / size) ** 2
            q = rng.uniform(0.12, 0.2)
            p.tube([(x, y, z - 0.04, 0.02, 0.02), (x, y, z + 0.05, q, q), (x, y, z + 0.1, 0.02, 0.02)], sides=5, steps=1, mat="flower")


@plant("fern", 2, big=0.15, small={"leaves": 0.07, "bark": 0.03}, lean=0.06, thin=True)
def fern(p, rng):
    p.tube([(0, 0, -0.4, 0.2, 0.2), (0, 0, 1.5, 0.15, 0.15)], sides=7, steps=1, mat="bark", around=1)
    for k in range(11):
        frond(p, (0, 0, 1.45), 2 * pi * k / 11 + rng.uniform(-0.2, 0.2), rng.uniform(1.4, 2.4), rng.uniform(0.2, 0.32), rng.uniform(0.8, 1.9))


@plant("tuft", 2, shade=0.5)
def tuft(p, rng):
    for k in range(7):
        a, d = 2.4 * k + rng.uniform(-0.5, 0.5), 0.05 * k
        x, y, h, out = d * cos(a), d * sin(a), rng.uniform(0.2, 0.46), rng.uniform(0.08, 0.26)
        base = len(p.verts)
        p.verts += [Vector((x - 0.035 * sin(a), y + 0.035 * cos(a), -0.03)), Vector((x + 0.035 * sin(a), y - 0.035 * cos(a), -0.03)),
                    Vector((x + out * cos(a), y + out * sin(a), h))]
        p.face([base, base + 1, base + 2], [(0.4, 0), (0.6, 0), (0.5, 1)], "leaves")


rng = random.Random(4)
start(["flower"])
coral = Part("Coral", empty("Root"))
for k in range(6):
    a = 2 * pi * k / 6
    lean = 0.25 + 0.12 * (k % 3)
    top = 0.9 + 0.25 * (k % 2)
    coral.tube([(0, 0, -0.2, 0.14, 0.14), (lean * 0.6 * cos(a), lean * 0.6 * sin(a), top * 0.5, 0.1, 0.1),
                (lean * 1.8 * cos(a), lean * 1.8 * sin(a), top, 0.07, 0.07)], sides=6, steps=2, mat="flower")
    coral.cone((lean * cos(a), lean * sin(a), top * 0.6), (lean * 2.2 * cos(a + 0.6), lean * 2.2 * sin(a + 0.6), top * 0.85), 0.06, "flower")
natural(coral, "coral", big=0.2, small={"flower": 0.08})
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
natural(basalt, "basalt", big=0.1, small={"rock": 0.1}, shade=0.3)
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
