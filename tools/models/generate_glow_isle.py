"""Buduje rośliny wyspy świecących grzybów: wielkie grzyby, małe grzybki i skupiska kryształów.

Użycie: blender --background --factory-startup --python tools/models/generate_glow_isle.py
Kapelusze i kryształy (flower) mają kolor z gry i świecą, patrz PlantMesh.GLOWING.
"""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import plant  # noqa: E402


def cap(p, x, y, z, r, tall, sides, lean=0.0):
    """Kapelusz: jasny spód z blaszkami i świecący wierzch."""
    p.tube([(x, y, z + 0.1 * r, 0.02, 0.02), (x, y, z - 0.02 * r, r * 0.55, r * 0.55), (x, y, z - 0.1 * r, r * 0.97, r * 0.97)], sides=sides, steps=1, mat="frost", around=3)
    p.tube([(x, y, z - 0.12 * r, r, r), (x, y, z + 0.06 * r, r * 1.02, r * 1.02), (x + lean * 0.4, y, z + tall * 0.6, r * 0.72, r * 0.72),
            (x + lean, y, z + tall, 0.03, 0.03)], sides=sides, steps=2, mat="flower", around=2)


@plant("glowcap", 3, big=0.35, small={"flower": 0.05, "frost": 0.03}, lean=0.05, shade=0.25)
def glowcap(p, rng):
    """Grzyb wielki jak drzewo; pod dużym kapeluszem rosną mniejsze."""
    tall, r = rng.uniform(4.0, 5.2), rng.uniform(1.9, 2.5)
    bend = rng.uniform(-0.3, 0.3)
    p.tube([(0, 0, -0.6, 0.62, 0.62), (0, 0, 0.3, 0.42, 0.42), (bend, 0, tall * 0.55, 0.27, 0.27), (0, 0, tall, 0.34, 0.34)], sides=8, steps=2, mat="frost", around=2)
    p.tube([(bend * 0.6, 0, tall * 0.72, 0.31, 0.31), (bend * 0.6, 0, tall * 0.68, 0.62, 0.62), (bend * 0.6, 0, tall * 0.66, 0.6, 0.6)], sides=9, steps=1, mat="frost", around=1)
    cap(p, 0, 0, tall, r, r * rng.uniform(0.6, 0.95), 12, rng.uniform(-0.3, 0.3))
    for k in range(6):  # jasne plamki na kapeluszu
        a, d = 2.4 * k + rng.uniform(0, 1), r * rng.uniform(0.62, 0.85)
        z = tall + r * 0.75 * (1 - (d / r) ** 2) * 0.75
        p.tube([(d * cos(a), d * sin(a), z - 0.1, 0.02, 0.02), (d * cos(a), d * sin(a), z + 0.05, 0.17, 0.17), (d * cos(a), d * sin(a), z + 0.13, 0.02, 0.02)], sides=6, steps=1, mat="frost", around=1)
    for k in range(rng.choice((1, 2))):
        a = 2.1 * k + rng.uniform(0, 6)
        x, y, h = 0.85 * cos(a), 0.85 * sin(a), rng.uniform(1.1, 1.9)
        p.tube([(x * 0.7, y * 0.7, -0.3, 0.17, 0.17), (x, y, h, 0.1, 0.1)], sides=6, steps=1, mat="frost", around=1)
        cap(p, x, y, h, 0.55, 0.42, 9)


@plant("glowling", 2, big=0.06, shade=0.2)
def glowling(p, rng):
    """Kępka małych świecących grzybków."""
    for k in range(5):
        a, d = 2.4 * k, 0.17 * k**0.6
        x, y, h, r = d * cos(a), d * sin(a), rng.uniform(0.18, 0.5), rng.uniform(0.09, 0.17)
        p.tube([(x, y, -0.06, 0.035, 0.035), (x, y, h, 0.022, 0.022)], sides=4, steps=1, mat="frost", around=1)
        p.tube([(x, y, h - 0.03, r, r), (x, y, h + r * 0.55, r * 0.7, r * 0.7), (x, y, h + r, 0.01, 0.01)], sides=7, steps=1, mat="flower", around=1)


@plant("gemcluster", 3, big=0.0, small={"flower": 0.03}, shade=0.5)
def gemcluster(p, rng):
    """Skupisko kryształów wyrastających ze skały."""
    p.tube([(0, 0, -0.5, 0.8, 0.75), (0, 0, 0.08, 0.68, 0.62), (0, 0, 0.26, 0.25, 0.25)], sides=8, steps=1, mat="rock", around=2)
    for k in range(6):
        a = 2.4 * k + rng.uniform(-0.3, 0.3)
        out = 0.0 if k == 0 else rng.uniform(0.35, 0.75)
        tall = rng.uniform(2.0, 2.7) if k == 0 else rng.uniform(0.7, 1.6)
        r = 0.13 * tall**0.6 + 0.06
        root, tip = (0.3 * out * cos(a), 0.3 * out * sin(a)), (out * cos(a) * (0.5 + tall * 0.4), out * sin(a) * (0.5 + tall * 0.4))
        near = [root[i] + (tip[i] - root[i]) * 0.8 for i in (0, 1)]
        p.tube([(*root, 0.0, r * 0.85, r * 0.85), (*near, tall * 0.8, r, r), (*tip, tall, 0.01, 0.01)], sides=6, steps=1, mat="flower", around=1)
