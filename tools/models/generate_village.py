"""Buduje wioski: hut, tiki, canoe, longhouse, longship, bonfire (.glb).

Użycie: blender --background --factory-startup --python tools/models/generate_village.py
"""

import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["wood", "thatch", "dark", "snow", "cloth", "paint", "stone", "bone"]


def box(part, low, high, mat):
    """Prostopadłościan od narożnika low do high."""
    base = len(part.verts)
    x0, y0, z0 = low
    x1, y1, z1 = high
    part.verts += [Vector(v) for v in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                                       (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
    for ids in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        a, b, _, d = (part.verts[base + i] for i in ids)
        w, h = (b - a).length / 2, (d - a).length / 2
        part.face([base + i for i in ids], [(0, 0), (w, 0), (w, h), (0, h)], mat)


def roof(part, half, length, low, top, mat, bulge=0.0, thick=0.18, steps=5):
    """Dach dwuspadowy wzdłuż osi Y; bulge wygina go jak odwróconą łódź."""
    for side in (-1, 1):
        for lift in (0.0, thick):
            base = len(part.verts)
            for i in range(steps + 1):
                t = i / steps
                x = side * half * (1 - t)
                z = low + (top - low) * t + bulge * sin(pi * t) + lift
                for k in range(7):
                    y = length * (k / 6 - 0.5)
                    part.verts.append(Vector((x, y * (1 + 0.1 * t), z + 0.5 * bulge * (2 * k / 6 - 1) ** 2)))
            for i in range(steps):
                for k in range(6):
                    a = base + i * 7 + k
                    ids = [a, a + 1, a + 8, a + 7]
                    if (side < 0) == (lift > 0):
                        ids.reverse()
                    part.face(ids, [(k / 3, i / 3), ((k + 1) / 3, i / 3), ((k + 1) / 3, (i + 1) / 3), (k / 3, (i + 1) / 3)], mat)


def make(name, build):
    start(SLOTS)
    part = Part(name.capitalize(), empty("Root"))
    build(part)
    part.build()
    export(MODELS / f"{name}.glb")


def hut(p):
    """Chata wyspiarzy: podest, słupy, ściany z bambusa i wysoki dach ze strzechy."""
    box(p, (-2.4, -3.0, -0.8), (2.4, 3.0, 0.35), "stone")
    for x in (-2.0, 2.0):
        for y in (-2.6, 0, 2.6):
            p.tube([(x, y, 0.3, 0.13, 0.13), (x, y, 2.5, 0.11, 0.11)], sides=7, steps=1, mat="wood", around=1)
    for y in (-2.55, ):
        box(p, (-2.0, y - 0.05, 0.35), (2.0, y + 0.05, 2.3), "thatch")
    for x in (-2.0, 2.0):
        box(p, (x - 0.05, -2.6, 0.35), (x + 0.05, 1.2, 1.7), "thatch")
    roof(p, 3.1, 7.4, 1.95, 5.2, "thatch", bulge=0.35)
    for y in (-3.9, 3.9):
        for s in (-1, 1):
            p.tube([(0.35 * s, y, 5.0, 0.07, 0.07), (-0.55 * s, y * 1.02, 6.1, 0.05, 0.05)], sides=5, steps=1, mat="wood")


def tiki(p):
    """Drewniany totem z wyrzeźbioną twarzą."""
    p.tube([(0, 0, -0.5, 0.5, 0.5), (0, 0, 0.6, 0.52, 0.5), (0, 0, 1.6, 0.62, 0.58), (0, 0, 2.7, 0.56, 0.54),
            (0, 0, 3.1, 0.7, 0.66), (0, 0, 3.4, 0.5, 0.5)], sides=10, steps=2, mat="wood", around=1)
    for s in (-1, 1):
        p.ball((0.25 * s, 0.5, 2.45), 0.17, "bone")
        p.ball((0.25 * s, 0.62, 2.43), 0.08, "dark")
        p.tube([(0.06 * s, 0.56, 2.72, 0.05, 0.06), (0.5 * s, 0.42, 2.88, 0.05, 0.06)], sides=6, steps=1, mat="paint")
        p.cone((0.45 * s, 0, 3.3), (0.75 * s, 0, 4.1), 0.16, "paint")
    p.cone((0, 0.5, 2.3), (0, 0.85, 1.95), 0.15, "paint")
    p.cone((0, 0, 3.3), (0, 0, 4.4), 0.2, "paint")
    box(p, (-0.4, 0.45, 1.35), (0.4, 0.68, 1.75), "dark")
    for k in range(5):
        box(p, (-0.37 + k * 0.155, 0.66, 1.4), (-0.26 + k * 0.155, 0.73, 1.7), "bone")


def hull(p, length, wide, deep, rise, mat, steps=14):
    """Kadłub łodzi: przekroje U zwężające się ku dziobowi i rufie."""
    base, sides = len(p.verts), 8
    for i in range(steps + 1):
        t = 2 * i / steps - 1
        w = wide * max(1 - abs(t) ** 2.4, 0.03)
        up = rise * abs(t) ** 3
        for k in range(sides + 1):
            a = pi * k / sides
            p.verts.append(Vector((-w * cos(a), length * t, up - deep * sin(a) * (1 - 0.35 * t * t) + deep)))
    row = sides + 1
    for i in range(steps):
        for k in range(sides):
            a = base + i * row + k
            uv = [(k / 4, i / 3), ((k + 1) / 4, i / 3), ((k + 1) / 4, (i + 1) / 3), (k / 4, (i + 1) / 3)]
            p.face([a, a + 1, a + row + 1, a + row], uv, mat)
            p.face([a + row, a + row + 1, a + 1, a], uv, mat)


def canoe(p):
    """Czółno z bocznym pływakiem i trójkątnym żaglem."""
    hull(p, 3.4, 0.48, 0.6, 0.6, "wood")
    p.tube([(2.0, -2.2, 0.35, 0.04, 0.04), (2.0, 0, 0.15, 0.16, 0.14), (2.0, 2.2, 0.35, 0.04, 0.04)],
           sides=7, steps=4, mat="wood", around=1)
    for y in (-1.1, 1.1):
        p.tube([(-0.4, y, 0.62, 0.05, 0.05), (1.2, y, 0.8, 0.05, 0.05), (2.0, y, 0.25, 0.05, 0.05)],
               sides=5, steps=3, mat="wood", around=1)
    p.tube([(0, 0.5, 0.2, 0.06, 0.06), (0, 0.2, 4.4, 0.045, 0.045)], sides=6, steps=1, mat="wood", around=1)
    a = len(p.verts)
    p.verts += [Vector(v) for v in ((0.03, 0.45, 0.9), (0.4, -2.1, 3.7), (0.03, 0.2, 4.4))]
    uv = [(0, 0), (1, 0.6), (0, 1)]
    p.face([a, a + 1, a + 2], uv, "cloth")
    p.face([a + 2, a + 1, a], uv[::-1], "cloth")


def dragon_head(p, y, z, way):
    """Smocza głowa na dziobie lub szczycie dachu."""
    p.tube([(0, y, z, 0.17, 0.17), (0, y + 0.35 * way, z + 0.8, 0.14, 0.15), (0, y + 0.3 * way, z + 1.4, 0.13, 0.14),
            (0, y + 0.7 * way, z + 1.6, 0.13, 0.12), (0, y + 1.15 * way, z + 1.5, 0.05, 0.05)],
           sides=8, steps=4, mat="paint", around=1)
    for s in (-1, 1):
        p.cone((0.08 * s, y + 0.4 * way, z + 1.62), (0.18 * s, y + 0.05 * way, z + 2.0), 0.05, "bone")
        p.ball((0.11 * s, y + 0.65 * way, z + 1.68), 0.045, "bone")


def longhouse(p):
    """Długi dom wikingów z wygiętym dachem pod śniegiem."""
    box(p, (-2.5, -5.0, -0.8), (2.5, 5.0, 0.3), "stone")
    box(p, (-2.2, -4.7, 0.3), (2.2, 4.7, 2.0), "wood")
    for y in (-4.72, 4.72):  # szczyty
        a = len(p.verts)
        p.verts += [Vector(v) for v in ((-2.2, y, 2.0), (2.2, y, 2.0), (0, y, 4.7))]
        p.face([a, a + 1, a + 2] if y < 0 else [a + 2, a + 1, a], [(0, 0), (1, 0), (0.5, 1)], "wood")
    box(p, (-0.6, 4.7, 0.3), (0.6, 4.82, 2.2), "dark")
    for s in (-1, 1):
        box(p, (0.62 * s - 0.09, 4.7, 0.3), (0.62 * s + 0.09, 4.92, 2.4), "paint")
        for y in (-3.4, -1.1, 1.1, 3.4):
            p.tube([(2.3 * s, y, 0.2, 0.13, 0.13), (2.3 * s, y, 2.2, 0.11, 0.11)], sides=6, steps=1, mat="wood", around=1)
    roof(p, 3.0, 10.8, 1.75, 4.9, "thatch", bulge=0.45)
    roof(p, 2.75, 10.5, 2.25, 5.12, "snow", bulge=0.45, thick=0.2)
    dragon_head(p, 5.2, 4.9, 1)
    dragon_head(p, -5.2, 4.9, -1)


def longship(p):
    """Langskip z pasiastym żaglem i tarczami na burtach."""
    hull(p, 7.5, 1.5, 1.3, 2.0, "wood", steps=20)
    dragon_head(p, 7.2, 2.9, 1)
    p.tube([(0, -7.2, 2.9, 0.14, 0.14), (0, -7.7, 3.9, 0.1, 0.1), (0, -7.1, 4.5, 0.03, 0.03)], sides=7, steps=4, mat="paint", around=1)
    box(p, (-1.25, -4.5, 0.75), (1.25, 4.5, 0.85), "wood")
    p.tube([(0, 0, 0.5, 0.15, 0.15), (0, 0, 8.2, 0.1, 0.1)], sides=7, steps=1, mat="wood", around=1)
    p.tube([(-2.9, 0.1, 7.6, 0.08, 0.08), (2.9, 0.1, 7.6, 0.08, 0.08)], sides=6, steps=1, mat="wood", around=1)
    for k in range(6):  # pasy żagla
        x0, x1 = -2.7 + k * 0.9, -1.8 + k * 0.9
        a = len(p.verts)
        for i in range(6):
            t = i / 5
            for x in (x0, x1):
                p.verts.append(Vector((x, 0.15 + 1.1 * sin(pi * t) * (1 - 0.1 * abs(x)), 7.5 - 4.9 * t)))
        for i in range(5):
            ids = [a + 2 * i, a + 2 * i + 1, a + 2 * i + 3, a + 2 * i + 2]
            for f in (ids, ids[::-1]):
                p.face(f, [(0, 0), (1, 0), (1, 1), (0, 1)], "cloth" if k % 2 else "bone")
    for s in (-1, 1):
        for k in range(7):
            y = -3.9 + k * 1.3
            x = s * 1.5 * (1 - abs(y / 7.5) ** 2.4)
            p.tube([(x, y, 1.35, 0.4, 0.4), (x + 0.07 * s, y, 1.35, 0.38, 0.38), (x + 0.14 * s, y, 1.35, 0.08, 0.08)],
                   sides=12, steps=1, mat="paint" if k % 2 else "cloth", around=1)


def bonfire(p):
    for k in range(9):
        a = 2 * pi * k / 9
        p.ball((0.95 * cos(a), 0.95 * sin(a), 0.1), 0.24, "stone")
    for k in range(6):
        a = 2 * pi * k / 6
        p.tube([(0.75 * cos(a), 0.75 * sin(a), 0.05, 0.1, 0.1), (-0.05 * cos(a), -0.05 * sin(a), 0.95, 0.07, 0.07)],
               sides=6, steps=1, mat="wood", around=1)


for name, build in (("hut", hut), ("tiki", tiki), ("canoe", canoe), ("longhouse", longhouse),
                    ("longship", longship), ("bonfire", bonfire)):
    make(name, build)
