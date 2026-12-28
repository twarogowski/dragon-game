"""Buduje domy, łodzie i sprzęty obu wiosek; pełna lista jest w BUILDERS na końcu pliku.

Użycie: blender --background --factory-startup --python tools/models/generate_village.py
"""

import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["wood", "thatch", "dark", "snow", "cloth", "paint", "stone", "bone", "plank", "leaf", "water", "iron", "flame", "rune", "fish", "turf"]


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


def make(name, build, slots=SLOTS, small=None):
    start(slots)
    part = Part(name.capitalize(), empty("Root"))
    build(part)
    natural(part, name, big=0.16, small=small, shade=0.3)  # krzywe belki i ściany, jak robione ręcznie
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
    box(p, (-2.2, -4.7, 0.3), (2.2, 4.7, 2.0), "plank")
    for y in (-4.72, 4.72):  # szczyty
        a = len(p.verts)
        p.verts += [Vector(v) for v in ((-2.2, y, 2.0), (2.2, y, 2.0), (0, y, 4.7))]
        p.face([a, a + 1, a + 2] if y < 0 else [a + 2, a + 1, a], [(0, 0), (1, 0), (0.5, 1)], "wood")
    box(p, (-0.6, 4.7, 0.3), (0.6, 4.82, 2.2), "dark")
    for s in (-1, 1):
        box(p, (0.62 * s - 0.09, 4.7, 0.3), (0.62 * s + 0.09, 4.92, 2.4), "paint")
        for y in (-3.4, -1.1, 1.1, 3.4):
            p.tube([(2.3 * s, y, 0.2, 0.13, 0.13), (2.3 * s, y, 2.2, 0.11, 0.11)], sides=6, steps=1, mat="wood", around=1)
    roof(p, 3.0, 10.8, 1.75, 4.9, "plank", bulge=0.45)
    roof(p, 2.75, 10.5, 2.25, 5.12, "snow", bulge=0.45, thick=0.2)
    dragon_head(p, 5.2, 4.9, 1)
    dragon_head(p, -5.2, 4.9, -1)


def longship(p):
    """Langskip z pasiastym żaglem i tarczami na burtach."""
    hull(p, 7.5, 1.5, 1.3, 2.0, "plank", steps=20)
    dragon_head(p, 7.2, 2.9, 1)
    p.tube([(0, -7.2, 2.9, 0.14, 0.14), (0, -7.7, 3.9, 0.1, 0.1), (0, -7.1, 4.5, 0.03, 0.03)], sides=7, steps=4, mat="paint", around=1)
    box(p, (-1.25, -4.5, 0.75), (1.25, 4.5, 0.85), "plank")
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


def posts(p, spots, height, r=0.12, mat="wood"):
    for x, y in spots:
        p.tube([(x, y, -0.4, r, r), (x, y, height, r * 0.85, r * 0.85)], sides=6, steps=1, mat=mat, around=1)


def leaf(p, at, way, length, wide, droop, mat="leaf"):
    """Duży liść: romb zgięty wzdłuż nerwu."""
    x, y, z = at
    c, s = cos(way), sin(way)
    a = len(p.verts)
    for t, w, dz in ((0, 0, 0), (0.45, wide, 0.25), (0.45, 0, 0.32), (0.45, -wide, 0.25), (1, 0, 0.25 - droop)):
        p.verts.append(Vector((x + c * length * t - s * w, y + s * length * t + c * w, z + dz * length)))
    for f in ([a, a + 2, a + 1], [a, a + 3, a + 2], [a + 1, a + 2, a + 4], [a + 2, a + 3, a + 4]):
        uv = [(0, 0), (1, 0), (0.5, 1)]
        p.face(f, uv, mat)
        p.face(f[::-1], uv[::-1], mat)


def canoehouse(p):
    """Szopa na czółna: sam wysoki dach do ziemi, otwarta z obu stron, w środku łódź."""
    posts(p, [(s * 1.9, y) for s in (-1, 1) for y in (-4, -1.4, 1.4, 4)], 1.9)
    roof(p, 3.0, 10.0, 0.9, 5.0, "thatch", bulge=0.7)
    hull(p, 3.6, 0.55, 0.65, 0.7, "plank")
    for y in (-1.5, 1.5):
        box(p, (-0.7, y - 0.12, -0.2), (0.7, y + 0.12, 0.12), "wood")


def heiau(p):
    """Świątynna platforma z kamienia: trzy stopnie, wieża i małe totemy."""
    for k, (w, h) in enumerate(((5.0, 0.7), (4.0, 1.4), (2.9, 2.0))):
        box(p, (-w, -w * 0.8, -0.8 if k == 0 else h - 0.75), (w, w * 0.8, h), "stone")
    for k in range(4):
        box(p, (-0.9, 4.0 - 0.8 * k - 0.4, -0.3), (0.9, 4.0 - 0.8 * k + 0.4, 0.35 + 0.42 * k), "stone")
    posts(p, [(s * 0.9, y) for s in (-1, 1) for y in (-1.8, -0.2)], 5.2, 0.1)
    for z in (3.2, 4.2, 5.1):
        for a, b in (((-0.95, -1.8), (0.95, -1.8)), ((-0.95, -0.2), (0.95, -0.2)), ((-0.9, -1.8), (-0.9, -0.2)), ((0.9, -1.8), (0.9, -0.2))):
            p.tube([(*a, z, 0.06, 0.06), (*b, z, 0.06, 0.06)], sides=5, steps=1, mat="wood")
    a = len(p.verts)
    p.verts += [Vector(v) for v in ((-0.9, -0.12, 3.2), (0.9, -0.12, 3.2), (0.9, -0.12, 5.1), (-0.9, -0.12, 5.1))]
    p.face([a + 3, a + 2, a + 1, a], [(0, 1), (1, 1), (1, 0), (0, 0)], "cloth")
    for x in (-4.3, 4.3):
        for y in (-3.2, 3.2):
            p.tube([(x, y, 0.6, 0.26, 0.26), (x, y, 1.5, 0.32, 0.32), (x, y, 2.0, 0.24, 0.24)], sides=7, steps=2, mat="wood", around=1)
            for s in (-1, 1):
                p.ball((x + 0.12 * s, y + 0.28, 1.62), 0.08, "bone")
            p.cone((x, y, 1.9), (x, y, 2.6), 0.18, "paint")


def imu(p):
    """Piec ziemny: dół z kamieniami przykryty liśćmi."""
    for k in range(12):
        a = 2 * pi * k / 12
        p.ball((1.15 * cos(a), 1.15 * sin(a), 0.08), 0.22, "stone")
    p.tube([(0, 0, -0.1, 1.05, 1.05), (0, 0, 0.18, 0.8, 0.8), (0, 0, 0.3, 0.1, 0.1)], sides=10, steps=1, mat="dark")
    for k in range(10):
        leaf(p, (0.1 * cos(k), 0.1 * sin(k), 0.28), 2 * pi * k / 10, 1.0, 0.22, 0.42)


def drums(p):
    """Święte bębny pahu i mata z tkaniny tapa."""
    box(p, (-1.9, -1.2, -0.1), (1.9, 1.2, 0.06), "cloth")
    for x, y, h, r in ((-1.0, 0.1, 1.25, 0.34), (0.1, -0.2, 0.95, 0.42), (1.15, 0.15, 0.75, 0.36)):
        p.tube([(x, y, 0.05, r * 0.95, r * 0.95), (x, y, h * 0.45, r * 0.72, r * 0.72), (x, y, h, r, r)],
               sides=12, steps=3, mat="wood", around=1)
        p.tube([(x, y, h, r * 1.04, r * 1.04), (x, y, h + 0.05, r * 0.98, r * 0.98)], sides=12, steps=1, mat="bone")
        for k in range(8):
            a = 2 * pi * k / 8
            p.cone((x + r * cos(a), y + r * sin(a), h), (x + r * 0.85 * cos(a + 0.35), y + r * 0.85 * sin(a + 0.35), h * 0.5), 0.03, "paint")


def garden(p):
    """Poletko taro: woda w kamiennej ramie i wielkie liście."""
    box(p, (-2.6, -1.9, -0.5), (2.6, 1.9, 0.06), "water")
    for s in (-1, 1):
        box(p, (-2.8, 1.8 * s - 0.2, -0.5), (2.8, 1.8 * s + 0.2, 0.28), "stone")
        box(p, (2.6 * s - 0.2, -1.8, -0.5), (2.6 * s + 0.2, 1.8, 0.28), "stone")
    for i in range(5):
        for j in range(3):
            x, y = -2.0 + i, -1.15 + j * 1.15
            for k in range(3):
                leaf(p, (x, y, 0.35 + 0.1 * k), 2.1 * k + i + j, 0.62, 0.24, 0.35)
            p.tube([(x, y, 0, 0.03, 0.03), (x, y, 0.6, 0.02, 0.02)], sides=4, steps=1, mat="leaf")


def surfboards(p):
    """Stojak z deskami do pływania na falach."""
    posts(p, [(-1.5, 0), (1.5, 0)], 1.5, 0.08)
    p.tube([(-1.6, 0, 1.4, 0.05, 0.05), (1.6, 0, 1.4, 0.05, 0.05)], sides=5, steps=1, mat="wood")
    for k, mat in enumerate(("paint", "bone", "cloth", "plank")):
        x = -1.1 + 0.73 * k
        p.tube([(x, 0.62, -0.05, 0.12, 0.03), (x, 0.42, 0.7, 0.27, 0.045), (x, 0.12, 1.7, 0.26, 0.045), (x, -0.1, 2.5, 0.03, 0.03)],
               sides=10, steps=4, mat=mat, around=1)


def tikitorch(p):
    p.tube([(0, 0, -0.4, 0.055, 0.055), (0, 0, 2.1, 0.045, 0.045)], sides=6, steps=1, mat="wood", around=1)
    p.tube([(0, 0, 1.95, 0.07, 0.07), (0, 0, 2.35, 0.17, 0.17), (0, 0, 2.38, 0.1, 0.1)], sides=8, steps=1, mat="thatch", around=1)
    p.tube([(0, 0, 2.3, 0.11, 0.11), (0.02, 0, 2.5, 0.13, 0.13), (0, 0.02, 2.95, 0.01, 0.01)], sides=7, steps=3, mat="flame")


def forge(p):
    """Kuźnia: wiata, palenisko z kominem, kowadło, miecze i tarcze."""
    box(p, (-2.4, -2.0, -0.6), (2.4, 2.0, 0.12), "stone")
    posts(p, [(sx * 2.1, sy * 1.7) for sx in (-1, 1) for sy in (-1, 1)], 2.4, 0.14)
    roof(p, 2.9, 5.0, 2.1, 3.9, "plank", bulge=0.1)
    roof(p, 2.7, 4.8, 2.35, 4.08, "snow", bulge=0.1, thick=0.14)
    box(p, (-1.9, -1.6, 0.1), (-0.5, -0.3, 1.0), "stone")
    box(p, (-1.55, -1.3, 1.0), (-0.85, -0.65, 5.0), "stone")
    box(p, (-1.75, -0.45, 0.75), (-0.65, -0.25, 1.05), "flame")
    p.tube([(0.7, 0.2, 0.1, 0.3, 0.3), (0.7, 0.2, 0.7, 0.27, 0.27)], sides=9, steps=1, mat="wood", around=1)
    box(p, (0.35, 0.05, 0.7), (1.05, 0.35, 0.95), "iron")
    p.cone((1.0, 0.2, 0.87), (1.5, 0.2, 0.9), 0.12, "iron")
    for k in range(4):
        x = 0.4 + 0.42 * k
        p.tube([(x, -1.75, 0.5, 0.045, 0.012), (x, -1.75, 1.6, 0.045, 0.012), (x, -1.75, 1.75, 0.004, 0.004)], sides=6, steps=1, mat="iron")
        box(p, (x - 0.13, -1.79, 0.46), (x + 0.13, -1.71, 0.52), "wood")


def runestone(p):
    """Kamień runiczny ze świecącymi znakami."""
    p.tube([(0, 0, -0.5, 0.95, 0.34), (0, 0, 0.6, 1.0, 0.36), (0.05, 0, 1.9, 0.82, 0.32), (0.1, 0, 2.7, 0.35, 0.2), (0.1, 0, 2.85, 0.05, 0.05)],
           sides=9, steps=3, mat="stone", around=2)
    marks = [[(0, 0), (0, 0.4)], [(0, 0.4), (0.16, 0.25)], [(0, 0.2), (0.16, 0.05)]], [[(0, 0), (0, 0.4)], [(0, 0.4), (0.15, 0.28)], [(0.15, 0.28), (0, 0.18)], [(0, 0.18), (0.16, 0)]], \
            [[(0.08, 0), (0.08, 0.4)], [(-0.06, 0.28), (0.08, 0.4)], [(0.22, 0.28), (0.08, 0.4)]], [[(0, 0), (0, 0.4)], [(0.18, 0), (0.18, 0.4)], [(0, 0.28), (0.18, 0.12)]]
    for k in range(9):
        ox, oz = -0.55 + 0.42 * (k % 3), 0.45 + 0.58 * (k // 3)
        for (x0, z0), (x1, z1) in marks[k % 4]:
            face = 0.38 - 0.02 * (k // 3)
            p.tube([(ox + x0, face, oz + z0, 0.025, 0.025), (ox + x1, face, oz + z1, 0.025, 0.025)], sides=4, steps=1, mat="rune")


def fishrack(p):
    """Suszarnia ryb."""
    for y in (-1.7, 1.7):
        for s in (-1, 1):
            p.tube([(0.9 * s, y, -0.3, 0.07, 0.07), (-0.12 * s, y, 2.5, 0.05, 0.05)], sides=5, steps=1, mat="wood", around=1)
    for x, z in ((0, 2.3), (-0.38, 1.45), (0.38, 1.45)):
        p.tube([(x, -2.0, z, 0.045, 0.045), (x, 2.0, z, 0.045, 0.045)], sides=5, steps=1, mat="wood", around=1)
        for k in range(8):
            y = -1.5 + 0.43 * k
            p.tube([(x, y, z - 0.04, 0.02, 0.03), (x, y, z - 0.25, 0.035, 0.1), (x, y, z - 0.5, 0.02, 0.03), (x, y, z - 0.6, 0.01, 0.1)],
                   sides=6, steps=2, mat="fish")


def palisade(p):
    for k in range(7):
        x = -1.8 + 0.6 * k
        h = 2.6 + 0.25 * ((k * 5) % 3)
        p.tube([(x, 0, -1.2, 0.29, 0.29), (x, 0, h, 0.26, 0.26), (x, 0, h + 0.55, 0.02, 0.02)], sides=7, steps=1, mat="wood", around=1)
        p.tube([(x, 0, h - 0.02, 0.29, 0.29), (x, 0, h + 0.2, 0.19, 0.19)], sides=7, steps=1, mat="snow")
    p.tube([(-2.1, -0.28, 1.6, 0.09, 0.09), (2.1, -0.28, 1.6, 0.09, 0.09)], sides=5, steps=1, mat="wood")


def watchtower(p):
    posts(p, [(sx * 1.2, sy * 1.2) for sx in (-1, 1) for sy in (-1, 1)], 7.0, 0.15)
    for z in (1.6, 3.4):
        for s in (-1, 1):
            p.tube([(-1.2, 1.2 * s, z, 0.06, 0.06), (1.2, 1.2 * s, z + 1.7, 0.06, 0.06)], sides=5, steps=1, mat="wood")
            p.tube([(1.2 * s, -1.2, z + 1.7, 0.06, 0.06), (1.2 * s, 1.2, z, 0.06, 0.06)], sides=5, steps=1, mat="wood")
    box(p, (-1.6, -1.6, 4.7), (1.6, 1.6, 4.9), "plank")
    for s in (-1, 1):
        box(p, (-1.6, 1.5 * s - 0.06, 4.9), (1.6, 1.5 * s + 0.06, 5.7), "plank")
        box(p, (1.5 * s - 0.06, -1.6, 4.9), (1.5 * s + 0.06, 1.6, 5.7), "plank")
    roof(p, 2.0, 3.8, 6.8, 8.6, "plank", bulge=0.15)
    roof(p, 1.85, 3.6, 7.0, 8.75, "snow", bulge=0.15, thick=0.14)
    p.tube([(0, 1.9, 8.6, 0.04, 0.04), (0, 1.9, 10.4, 0.03, 0.03)], sides=5, steps=1, mat="wood")
    a = len(p.verts)
    p.verts += [Vector(v) for v in ((0, 1.9, 10.3), (0, 1.9, 9.4), (0, 3.4, 9.6))]
    for f in ([a, a + 1, a + 2], [a + 2, a + 1, a]):
        p.face(f, [(0, 1), (0, 0), (1, 0.4)], "cloth")


def feast(p):
    """Stół biesiadny z beczkami miodu, dzbanami i pieczenią."""
    box(p, (-0.55, -2.2, 0.72), (0.55, 2.2, 0.84), "plank")
    for y in (-1.8, 1.8):
        box(p, (-0.45, y - 0.1, -0.2), (0.45, y + 0.1, 0.72), "wood")
    for s in (-1, 1):
        box(p, (s * 1.05 - 0.2, -2.1, 0.36), (s * 1.05 + 0.2, 2.1, 0.45), "plank")
        for y in (-1.7, 1.7):
            box(p, (s * 1.05 - 0.15, y - 0.08, -0.2), (s * 1.05 + 0.15, y + 0.08, 0.36), "wood")
        for k in range(4):
            y = -1.6 + 1.05 * k
            p.tube([(0.35 * s, y, 0.84, 0.07, 0.07), (0.35 * s, y, 1.04, 0.08, 0.08)], sides=7, steps=1, mat="wood")
            p.tube([(0.35 * s, y, 1.02, 0.075, 0.075), (0.35 * s, y, 1.09, 0.05, 0.05)], sides=7, steps=1, mat="bone")
    p.ball((0, 0, 1.0), 0.24, "paint")
    p.tube([(0, 0.15, 1.02, 0.05, 0.05), (0, 0.5, 1.1, 0.03, 0.03), (0, 0.55, 1.12, 0.06, 0.06), (0, 0.6, 1.12, 0.02, 0.02)], sides=6, steps=1, mat="bone")
    for x, y in ((-1.7, 2.9), (-0.8, 3.1), (-1.25, 3.0)):
        z = 0.95 if x == -1.25 else 0
        p.tube([(x, y, z, 0.36, 0.36), (x, y, z + 0.48, 0.45, 0.45), (x, y, z + 0.95, 0.36, 0.36)], sides=11, steps=3, mat="plank", around=1)
        for h in (0.2, 0.75):
            p.tube([(x, y, z + h, 0.445, 0.445), (x, y, z + h + 0.07, 0.445, 0.445)], sides=11, steps=1, mat="iron")


def sledge(p):
    for s in (-1, 1):
        p.tube([(0.45 * s, -1.2, 0.06, 0.05, 0.05), (0.45 * s, 0.9, 0.06, 0.05, 0.05), (0.45 * s, 1.5, 0.5, 0.05, 0.05)], sides=5, steps=4, mat="wood")
        for y in (-0.9, 0.6):
            box(p, (0.45 * s - 0.04, y - 0.04, 0.05), (0.45 * s + 0.04, y + 0.04, 0.42), "wood")
    box(p, (-0.55, -1.2, 0.42), (0.55, 0.9, 0.5), "plank")
    p.ball((0, -0.6, 0.72), 0.36, "cloth")
    box(p, (-0.35, 0.0, 0.5), (0.35, 0.7, 0.95), "plank")


def turfhouse(p):
    """Dom z darni: grube, trawiaste ściany, trawa i śnieg na dachu, drewniany front."""
    for s in (-1, 1):
        box(p, (s * 2.6 - 0.75, -4.2, -0.8), (s * 2.6 + 0.75, 4.0, 1.7), "turf")
    box(p, (-2.6, -4.6, -0.8), (2.6, -3.4, 2.4), "turf")
    roof(p, 3.2, 8.4, 1.5, 4.0, "turf", bulge=0.35, thick=0.4)
    a = len(p.verts)  # tylny szczyt
    p.verts += [Vector(v) for v in ((-3.1, -4.0, 1.65), (3.1, -4.0, 1.65), (1.6, -4.0, 3.3), (0, -4.0, 4.2), (-1.6, -4.0, 3.3))]
    p.face([a, a + 1, a + 2, a + 3, a + 4], [(0, 0), (2, 0), (1.5, 0.6), (1, 1), (0.5, 0.6)], "turf")
    a = len(p.verts)
    p.verts += [Vector(v) for v in ((-2.0, 3.8, 0), (2.0, 3.8, 0), (2.0, 3.8, 2.3), (0, 3.8, 4.0), (-2.0, 3.8, 2.3))]
    p.face([a + 4, a + 3, a + 2, a + 1, a], [(0, 1), (0.5, 1.6), (1, 1), (1, 0), (0, 0)], "plank")
    box(p, (-0.5, 3.8, 0), (0.5, 3.9, 1.85), "dark")
    for s in (-1, 1):
        box(p, (0.58 * s - 0.08, 3.8, 0), (0.58 * s + 0.08, 4.0, 2.05), "paint")
        box(p, (1.35 * s - 0.22, 3.8, 1.1), (1.35 * s + 0.22, 3.88, 1.5), "flame")
        p.tube([(0.15 * s, 4.1, 4.3, 0.07, 0.07), (-0.5 * s, 4.15, 5.2, 0.05, 0.05)], sides=5, steps=1, mat="wood")
    for k in range(25):  # kępki trawy na dachu
        t = 0.15 + 0.75 * ((k * 7) % 13) / 13
        side = -1 if k % 2 else 1
        x, y = side * 3.2 * (1 - t), -3.8 + 0.3 * k
        z = 1.5 + 2.5 * t + 0.35 * sin(pi * t) + 0.42
        for d in (-0.14, 0, 0.14):
            a = len(p.verts)
            p.verts += [Vector((x + d, y - 0.06, z - 0.1)), Vector((x + d, y + 0.06, z - 0.1)), Vector((x + 2.4 * d, y, z + 0.42))]
            p.face([a, a + 1, a + 2], [(0, 0), (1, 0), (0.5, 1)], "leaf")
            p.face([a + 2, a + 1, a], [(0.5, 1), (1, 0), (0, 0)], "leaf")
    p.tube([(0, -1.2, 4.0, 0.28, 0.28), (0, -1.2, 5.0, 0.22, 0.22)], sides=7, steps=1, mat="stone", around=1)


def chiefhouse(p):
    """Dom wodza: duży, z werandą, tkaninami i maską nad wejściem."""
    box(p, (-3.6, -4.6, -0.9), (3.6, 4.6, 0.7), "stone")
    box(p, (-1.0, 4.5, -0.6), (1.0, 5.6, 0.32), "stone")
    posts(p, [(s * 3.1, y) for s in (-1, 1) for y in (-4.1, -1.4, 1.4, 4.1)], 3.0, 0.17)
    box(p, (-2.7, -4.0, 0.7), (2.7, -3.9, 3.0), "thatch")
    for s in (-1, 1):
        box(p, (2.7 * s - 0.06, -4.0, 0.7), (2.7 * s + 0.06, 2.2, 2.6), "thatch")
        box(p, (1.75 * s - 0.9, 2.15, 0.7), (1.75 * s + 0.9, 2.25, 2.9), "cloth")
        for k in range(4):
            box(p, (3.05 * s - 0.03, -3.4 + 1.5 * k, 1.6), (3.05 * s + 0.03, -2.6 + 1.5 * k, 2.5), "cloth")
    roof(p, 4.3, 10.6, 2.5, 7.2, "thatch", bulge=0.55, thick=0.26)
    p.ball((0, 5.0, 5.0), 0.55, "wood")
    for s in (-1, 1):
        p.ball((0.22 * s, 5.45, 5.15), 0.13, "bone")
        p.cone((0.3 * s, 5.0, 5.4), (0.75 * s, 5.0, 6.2), 0.14, "paint")
        p.tube([(0.5 * s, 5.3, 6.9, 0.09, 0.09), (-0.9 * s, 5.5, 8.3, 0.06, 0.06)], sides=5, steps=1, mat="wood")


def roundhouse(p):
    """Mała chatka z dachem do samej ziemi."""
    p.tube([(0, 0, -0.5, 2.1, 2.1), (0, 0, 0.25, 2.1, 2.1), (0, 0, 0.3, 0.1, 0.1)], sides=12, steps=1, mat="stone", around=2)
    p.tube([(0, -0.2, 0.3, 2.35, 2.35), (0, -0.2, 1.4, 1.85, 1.85), (0, -0.2, 2.7, 1.1, 1.1), (0, -0.2, 3.9, 0.12, 0.12)],
           sides=14, steps=3, mat="thatch", around=3)
    box(p, (-0.55, 1.2, 0.3), (0.55, 2.2, 1.7), "wood")
    box(p, (-0.42, 2.15, 0.3), (0.42, 2.24, 1.55), "dark")
    p.tube([(0, -0.2, 3.75, 0.2, 0.2), (0, -0.2, 4.1, 0.26, 0.26), (0, -0.2, 4.6, 0.03, 0.03)], sides=8, steps=2, mat="paint")


BUILDERS = [hut, chiefhouse, roundhouse, turfhouse, canoehouse, heiau, tiki, canoe, imu, drums, garden, surfboards, tikitorch,
            longhouse, longship, forge, runestone, fishrack, palisade, watchtower, feast, sledge, bonfire]
if __name__ == "__main__":
    for build in BUILDERS:
        make(build.__name__, build)
