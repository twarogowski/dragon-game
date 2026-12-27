"""Buduje wielki znicz: assets/models/torch.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_torch.py
"""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402

start(["stone", "metal", "coal"])
torch = Part("Torch", empty("Root"))
torch.tube([(0, 0, -1.5, 2.1, 2.1), (0, 0, 0.25, 2.0, 2.0), (0, 0, 0.3, 1.5, 1.5),
            (0, 0, 0.7, 1.4, 1.4)], sides=8, steps=1, around=2)
torch.tube([(0, 0, 0.6, 0.95, 0.95), (0, 0, 1.8, 0.62, 0.62), (0, 0, 2.9, 0.8, 0.8)],
           sides=8, steps=3, around=2)
torch.tube([(0, 0, 2.75, 0.7, 0.7), (0, 0, 3.0, 1.25, 1.25), (0, 0, 3.5, 1.75, 1.75),
            (0, 0, 3.75, 1.85, 1.85), (0, 0, 3.7, 1.6, 1.6), (0, 0, 3.45, 1.3, 1.3)],
           sides=16, steps=2, mat="metal", around=1)
torch.tube([(0, 0, 3.35, 1.45, 1.45), (0, 0, 3.6, 1.3, 1.3), (0, 0, 3.78, 0.4, 0.4)],
           sides=10, steps=2, mat="coal", around=1)
for k in range(6):  # pazury wokół misy
    a = 2 * pi * k / 6
    torch.cone((1.5 * cos(a), 1.5 * sin(a), 3.2), (1.95 * cos(a), 1.95 * sin(a), 4.9), 0.17,
               "metal", bend=(0.5 * cos(a), 0.5 * sin(a), 0))
torch.build()
export(Path(__file__).resolve().parents[2] / "assets" / "models" / "torch.glb")
