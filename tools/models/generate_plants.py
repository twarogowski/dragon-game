"""Buduje rośliny i skałę: assets/models/{tree,pine,bush,boulder}.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_plants.py
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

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
