"""Buduje latającą łódkę: kadłub na linach pod podłużnym balonem.

Użycie: blender --background --factory-startup --python tools/models/generate_skyboat.py

Dziób patrzy w +Y, a poziom wody to Z = 0. Części Propeller, Rudder, Cannon, Flame i Flag porusza gra.
"""

import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from generate_boats import SLOTS, Hull, box, quad  # noqa: E402
from mesh_parts import MODELS, Part, empty, export, natural, start  # noqa: E402

MIDDLE = 4.35  # wysokość środka balonu
# Zarys balonu od ogona do nosa: miejsce i promień.
SHELL = [(-4.0, 0.03), (-3.8, 0.3), (-3.2, 0.66), (-2.3, 1.0), (-1.1, 1.27), (0.2, 1.36), (1.5, 1.29),
         (2.6, 1.04), (3.4, 0.68), (3.85, 0.3), (4.0, 0.03)]
SIDES = 16


def girth(y):
    for (a, r), (b, s) in zip(SHELL, SHELL[1:]):
        if a <= y <= b:
            return r + (s - r) * (y - a) / (b - a)
    return 0


def rope(p, *points, r=0.022):
    p.tube([(*v, r, r) for v in points], sides=4, steps=1, mat="rope", around=1)


def balloon(root):
    p = Part("Balloon", root)
    for y, r in SHELL:
        for k in range(SIDES):
            a = 2 * pi * k / SIDES
            puff = 1.03 if k % 2 else 0.985  # pasy wybrzuszają się między szwami
            p.verts.append(Vector((r * puff * sin(a), y, MIDDLE + r * puff * cos(a))))
    for i in range(len(SHELL) - 1):
        for k in range(SIDES):
            n = (k + 1) % SIDES
            mat = "gold" if i in (2, 7) else ("cloth" if (k // 2) % 2 == 0 else "canvas")
            u0, u1, v0, v1 = k / 2, (k + 1) / 2, SHELL[i][0] / 1.6, SHELL[i + 1][0] / 1.6
            ids = [i * SIDES + k, (i + 1) * SIDES + k, (i + 1) * SIDES + n, i * SIDES + n]
            p.face(ids[::-1], [(u0, v0), (u0, v1), (u1, v1), (u1, v0)][::-1], mat)
    p.shades = []
    for v in p.verts:  # spód jest w cieniu
        light = 0.7 + 0.3 * min(max((v.z - MIDDLE) / 1.36 + 0.7, 0), 1)
        p.shades.append((light, light, light, 1.0))
    p.build()
    p = Part("Tackle", root)
    for y in (-1.5, 1.5):  # opaski, na których wiszą liny
        r = girth(y) * 1.03
        p.tube([(r * sin(2 * pi * k / 16), y, MIDDLE + r * cos(2 * pi * k / 16), 0.045, 0.045) for k in range(17)], sides=4, steps=1, mat="rope", around=1)
    for x, z in ((0, 1), (0.87, -0.5), (-0.87, -0.5)):  # stateczniki na ogonie
        out = Vector((x, 0, z))
        mid = Vector((0, 0, MIDDLE))
        fin = [mid + out * 0.75 + Vector((0, -2.7, 0)), mid + out * 1.55 + Vector((0, -3.6, 0)), mid + out * 1.5 + Vector((0, -4.35, 0)), mid + out * 0.25 + Vector((0, -3.85, 0))]
        quad(p, fin, "cloth", both=True)
        p.tube([(*fin[0], 0.03, 0.03), (*fin[1], 0.03, 0.03), (*fin[2], 0.03, 0.03)], sides=4, steps=1, mat="timber", around=1)
    p.tube([(0, 3.9, MIDDLE, 0.12, 0.12), (0, 4.15, MIDDLE, 0.02, 0.02)], sides=6, steps=1, mat="gold")
    p.build()


def skyboat():
    root = empty("Skyboat")
    p = Part("Hull", root)
    hull = Hull([(-2.4, 0.6, -0.02, 0.8), (-1.7, 0.82, -0.2, 0.68), (-0.7, 0.93, -0.28, 0.62), (0.4, 0.9, -0.28, 0.62),
                 (1.4, 0.7, -0.22, 0.7), (2.2, 0.4, -0.06, 0.85), (2.75, 0.05, 0.3, 1.05)])
    hull.build(p)
    for y in (-1.3, 0.55):  # ławki
        w = hull.width(y) - 0.02
        box(p, -w, w, y - 0.17, y + 0.17, 0.25, 0.3, "timber")
    box(p, -0.45, 0.45, -1.9, 1.4, -0.13, -0.09, "plank")
    for i in range(3):  # pokład dziobowy pod działkiem
        y = 1.35 + i * 0.3
        w = max(hull.width(y + 0.28), 0.05)
        box(p, -w, w, y, y + 0.28, 0.52, 0.57, "plank")
    box(p, -0.12, 0.12, 1.5, 1.8, 0.57, 0.82, "timber")
    for s in (-1, 1):
        for y, at in ((-1.75, -1.5), (1.45, 1.5), (-0.6, -1.5), (0.5, 1.5)):
            low = (s * (hull.width(y) + 0.04), y, 0.68)
            rope(p, low, (s * girth(at) * 0.86, at, MIDDLE - girth(at) * 0.56))
            p.tube([(*low[:2], 0.64, 0.05, 0.05), (*low[:2], 0.74, 0.05, 0.05)], sides=4, steps=1, mat="iron", around=1)
        for y in (-1.0, -0.1, 0.8):  # worki z piaskiem
            x = s * (hull.width(y) + 0.17)
            rope(p, (x - s * 0.1, y, 0.64), (x, y, 0.42), r=0.015)
            p.tube([(x, y, 0.42, 0.04, 0.04), (x, y, 0.28, 0.13, 0.13), (x, y, 0.1, 0.12, 0.12), (x, y, 0.06, 0.03, 0.03)], sides=6, steps=1, mat="canvas", around=1)
    # Palnik na czterech drążkach między siedzeniami.
    for x in (-1, 1):
        p.tube([(x * 0.86, -0.38, 0.64, 0.03, 0.03), (x * 0.24, -0.38, 2.0, 0.025, 0.025)], sides=4, steps=1, mat="iron", around=1)
    p.tube([(0, -0.38, 1.86, 0.12, 0.12), (0, -0.38, 1.98, 0.24, 0.24), (0, -0.38, 2.14, 0.2, 0.2)], sides=8, steps=1, mat="iron", around=1)
    p.tube([(0, -0.38, 2.9, 0.4, 0.4), (0, -0.38, 3.25, 0.34, 0.34)], sides=10, steps=1, mat="gold", around=1)
    p.tube([(0, -2.38, 0.42, 0.07, 0.07), (0, -2.72, 0.42, 0.06, 0.06)], sides=6, steps=1, mat="iron")  # wał śmigła
    p.tube([(0, -2.38, 0.85, 0.045, 0.045), (0, -3.15, 0.95, 0.04, 0.04)], sides=5, steps=1, mat="timber")
    p.tube([(0, 2.7, 0.85, 0.06, 0.06), (0, 3.15, 1.1, 0.03, 0.03)], sides=6, steps=1, mat="gold")
    natural(p, 11, small={"plank": 0.006}, shade=0.35)
    p.build()
    balloon(root)

    prop = Part("Propeller", root, (0, -2.7, 0.42))
    prop.tube([(0, 0.08, 0, 0.1, 0.1), (0, -0.16, 0, 0.03, 0.03)], sides=6, steps=1, mat="gold")
    for k in range(4):
        a = pi / 2 * k
        way, side = Vector((cos(a), 0, sin(a))), Vector((-sin(a), 0, cos(a)))
        twist = side * 0.13 + Vector((0, 0.07, 0))
        quad(prop, [way * 0.08 - twist * 0.4, way * 0.62 - twist, way * 0.68 + twist, way * 0.08 + twist * 0.4], "timber", both=True)
    prop.build()
    rudder = Part("Rudder", root, (0, -3.08, 0.95))
    quad(rudder, [(0, 0, -0.75), (0, -0.62, -0.85), (0, -0.7, 0.5), (0, 0, 0.35)], "cloth", both=True)
    rudder.tube([(0, 0, -0.8, 0.035, 0.035), (0, 0, 0.45, 0.035, 0.035)], sides=5, steps=1, mat="timber")
    rudder.build()
    cannon = Part("Cannon", root, (0, 1.65, 0.92))
    cannon.tube([(0, -0.42, 0, 0.13, 0.13), (0, 0.0, 0, 0.13, 0.13), (0, 0.7, 0, 0.09, 0.09), (0, 0.82, 0, 0.12, 0.12)], sides=10, steps=1, mat="iron")
    cannon.tube([(0, -0.42, 0, 0.05, 0.05), (0, -0.54, 0, 0.05, 0.05)], sides=6, steps=1, mat="gold")
    for y in (0.05, 0.4):
        cannon.tube([(0, y, 0, 0.145, 0.145), (0, y + 0.06, 0, 0.145, 0.145)], sides=10, steps=1, mat="gold")
    cannon.build()
    flame = Part("Flame", root, (0, -0.38, 2.12))
    flame.tube([(0, 0, 0, 0.09, 0.09), (0, 0, 0.22, 0.16, 0.16), (0, 0, 0.55, 0.09, 0.09), (0, 0, 0.85, 0.01, 0.01)], sides=7, steps=1, mat="flame")
    flame.build()
    flag = Part("Flag", root, (0, -2.45, MIDDLE + 1.7))
    quad(flag, [(0, 0, -0.2), (0, -0.8, -0.03), (0, -0.8, 0.03), (0, 0, 0.2)], "cloth", both=True)
    flag.build()
    hull.lid(root, 0.1)


if __name__ == "__main__":
    start([*SLOTS, "flame"])
    skyboat()
    export(MODELS / "skyboat.glb")
