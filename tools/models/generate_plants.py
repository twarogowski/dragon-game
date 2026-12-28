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
