"""Buduje model smoka z ruchomych części i zapisuje assets/models/dragon.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_dragon.py

Smok patrzy w stronę +Y Blendera, czyli -Z w Godocie. Stopy są na wysokości 0.
Nazwy materiałów (scales, belly, membrane, horn, eye) podmienia w grze DragonSkin.
"""

import sys
from math import pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, catmull, empty, export, start  # noqa: E402

start(["scales", "belly", "membrane", "horn", "eye"])


def scallop(tips, hub, depth=0.22, steps=7):
    """Falista krawędź błony między końcami palców."""
    edge, hub = [], Vector(hub)
    for a, b in zip(tips, tips[1:]):
        a, b = Vector(a), Vector(b)
        for s in range(steps):
            t = s / steps
            p = a.lerp(b, t)
            p = p.lerp(hub, depth * sin(pi * t))
            edge.append((*p, sin(pi * t)))
    edge.append((*tips[-1], 0.0))
    return edge


# --- tułów z szyją -----------------------------------------------------------
root = empty("Dragon")

NECK_END = (0, 3.05, 2.95)
body = Part("Body", root)
spine = [
    (0, -2.0, 1.45, 0.30, 0.32), (0, -1.35, 1.45, 0.52, 0.54), (0, -0.5, 1.45, 0.66, 0.66),
    (0, 0.45, 1.52, 0.78, 0.80), (0, 1.2, 1.68, 0.64, 0.68), (0, 1.85, 2.02, 0.42, 0.44),
    (0, 2.4, 2.48, 0.32, 0.33), (0, 2.85, 2.84, 0.28, 0.29), (*NECK_END, 0.25, 0.26),
]
body.tube(spine, sides=18, steps=5, belly=True)
smooth = catmull(spine, 5)
for i in range(3, len(smooth) - 2, 3):
    x, y, z, _, up = smooth[i]
    if 0.35 < y < 1.5:
        continue  # tu siedzi jeździec
    size = 0.17 + 0.17 * sin(pi * i / len(smooth))
    body.cone((0, y, z + up * 0.88), (0, y - size * 0.9, z + up + size * 1.35), size * 0.42)
body_obj = body.build()

# --- głowa i szczęka ---------------------------------------------------------
head = Part("Head", root, NECK_END)
head.tube([
    (0, -0.22, 0.02, 0.24, 0.25), (0, 0.1, 0.1, 0.37, 0.33), (0, 0.42, 0.12, 0.36, 0.30),
    (0, 0.75, 0.06, 0.25, 0.19), (0, 1.1, 0.03, 0.21, 0.15), (0, 1.36, 0.02, 0.15, 0.11),
    (0, 1.44, 0.0, 0.04, 0.04),
], sides=16, steps=4, around=1)
for s in (-1, 1):
    head.cone((0.2 * s, -0.02, 0.34), (0.42 * s, -1.0, 0.86), 0.105, bend=(0.06 * s, 0, -0.14))
    head.cone((0.32 * s, 0.05, 0.06), (0.68 * s, -0.5, 0.1), 0.075, bend=(0.05 * s, 0.05, 0))
    head.cone((0.3 * s, 0.2, -0.1), (0.52 * s, -0.2, -0.26), 0.05)
    head.ball((0.285 * s, 0.47, 0.24), 0.105, "eye", 0.75)
    head.tube([(0.2 * s, 0.25, 0.37, 0.05, 0.05), (0.31 * s, 0.46, 0.37, 0.075, 0.05),
               (0.25 * s, 0.68, 0.24, 0.03, 0.03)], sides=8, steps=3, around=1)
    head.ball((0.09 * s, 1.27, 0.12), 0.05, "scales")
    for k in range(4):
        y = 0.72 + k * 0.17
        w = 0.2 - k * 0.022
        head.cone((w * s, y, -0.07), (w * s * 1.02, y + 0.02, -0.21), 0.032)
head_obj = head.build()

jaw = Part("Jaw", head_obj, (0, 0.2, -0.12))
jaw.tube([(0, -0.12, -0.02, 0.2, 0.1), (0, 0.25, -0.07, 0.23, 0.1), (0, 0.62, -0.07, 0.17, 0.075),
          (0, 0.98, -0.05, 0.12, 0.055), (0, 1.08, -0.04, 0.03, 0.025)],
         sides=12, steps=4, belly=True, around=1)
for s in (-1, 1):
    for k in range(3):
        jaw.cone((0.15 * s - 0.022 * k * s, 0.55 + k * 0.17, -0.02),
                 (0.15 * s - 0.022 * k * s, 0.55 + k * 0.17, 0.09), 0.026)
jaw.build()

# --- ogon: trzy człony -------------------------------------------------------
parent, at = root, (0, -1.85, 1.45)
sizes = [(0.34, 0.24, 1.35), (0.245, 0.15, 1.3), (0.155, 0.05, 1.35)]
for i, (r0, r1, length) in enumerate(sizes, 1):
    tail = Part(f"Tail{i}", parent, at)
    tail.tube([(0, 0.14, 0, r0 * 0.75, r0 * 0.75), (0, 0, 0, r0, r0),
               (0, -length / 2, 0, (r0 + r1) / 2, (r0 + r1) / 2),
               (0, -length, 0, r1, r1)], belly=True, steps=4)
    for k in range(3):
        y = -length * (k + 0.5) / 3
        r = r0 + (r1 - r0) * (k + 0.5) / 3
        tail.cone((0, y, r * 0.8), (0, y - 0.16, r + 0.2 - 0.03 * i), 0.07)
    if i == 3:  # grot na końcu ogona
        tail.tube([(0, -length + 0.1, 0, 0.05, 0.05), (0, -length - 0.12, 0, 0.3, 0.05),
                   (0, -length - 0.38, 0, 0.17, 0.045), (0, -length - 0.72, 0, 0.005, 0.005)],
                  sides=8, steps=4, mat="horn")
    parent, at = tail.build(), (0, -length, 0)

# --- skrzydła: ramię i dłoń --------------------------------------------------
WRIST = (1.95, 0.5, 0.32)
INNER_TIP = (1.75, -1.75, 0.0)  # wspólny punkt błony ramienia i dłoni
arm = Part("Wing", root, (0.5, 0.75, 2.08))
arm.tube([(-0.12, 0, -0.08, 0.17, 0.17), (0.75, -0.12, 0.2, 0.125, 0.125), (*WRIST, 0.09, 0.09)],
         sides=10, steps=5, around=1)
arm.membrane(WRIST, scallop([INNER_TIP, (0.9, -1.75, -0.1), (-0.05, -1.7, -0.25)], WRIST, 0.16)
             + [(-0.08, -0.9, -0.15, 0.4), (-0.05, -0.1, -0.05, 0.0), (0.75, -0.12, 0.2, 0.0)])
hand = Part("Hand", None, WRIST)
rel = tuple(a - b for a, b in zip(INNER_TIP, WRIST))
tips = [(2.75, -0.35, 0.1), (2.35, -1.55, 0.02), (1.3, -2.3, -0.1), rel]
hand.membrane((0, 0, 0), scallop(tips, (0, 0, 0), 0.2))
for i, tip in enumerate(tips):
    lift = Vector(tip) * 0.5 + Vector((0, 0.14 if i == 0 else 0.03, 0.07))
    r = 0.075 - i * 0.008
    hand.tube([(0, 0, 0, r, r), (*lift, r * 0.65, r * 0.65), (*tip, 0.012, 0.012)],
              sides=7, steps=5, around=1)
hand.cone((0, 0.04, 0.03), (0.1, 0.4, 0.14), 0.055)
for side, mirror in (("R", False), ("L", True)):
    hand.parent = arm.build(mirror, f"Wing{side}")
    hand.build(mirror, f"Hand{side}")

# --- łapy --------------------------------------------------------------------
for label, at, thick in (("LegFront", (0.52, 0.85, 1.35), 0.85), ("LegBack", (0.5, -1.0, 1.4), 1.0)):
    leg = Part(label, root, at)
    h = at[2]
    leg.tube([(-0.12, 0, 0.12, 0.2 * thick, 0.26 * thick), (0.1, -0.02, -0.2, 0.24 * thick, 0.3 * thick),
              (0.16, 0.12, -0.62, 0.15 * thick, 0.17 * thick), (0.16, -0.12, -h + 0.28, 0.1, 0.11),
              (0.16, -0.05, -h + 0.08, 0.13, 0.1)], sides=10, steps=4, around=1)
    leg.tube([(0.16, -0.18, -h + 0.09, 0.1, 0.07), (0.16, 0.1, -h + 0.1, 0.19, 0.095),
              (0.16, 0.34, -h + 0.07, 0.15, 0.06)], sides=10, steps=3, around=1)
    for dx in (-0.12, 0, 0.12):
        leg.cone((0.16 + dx, 0.3, -h + 0.08), (0.16 + dx * 1.25, 0.56, -h + 0.02), 0.05)
    for side, mirror in (("R", False), ("L", True)):
        leg.build(mirror, f"{label}{side}")

export(Path(__file__).resolve().parents[2] / "assets" / "models" / "dragon.glb")
