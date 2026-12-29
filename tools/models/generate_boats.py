"""Buduje wiosłówkę, żaglówkę i pomost.

Użycie: blender --background --factory-startup --python tools/models/generate_boats.py [-- nazwa ...]

Dziób patrzy w +Y, a poziom wody to Z = 0. Części OarL, OarR, Sail, Jib i Flag porusza gra.
Część Lid zakrywa wnętrze kadłuba i nie wpuszcza do niego narysowanych fal.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["plank", "timber", "wood", "rope", "iron", "gold", "cloth", "canvas", "paint", "lid"]


def box(p, x0, x1, y0, y1, z0, z1, mat):
    c = [Vector((x, y, z)) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    for ids in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        q, base = [c[i] for i in ids], len(p.verts)
        p.verts += q
        wide, tall = (q[1] - q[0]).length / 2, (q[2] - q[1]).length / 2
        p.face([base, base + 1, base + 2, base + 3], [(0, 0), (wide, 0), (wide, tall), (0, tall)], mat)


def quad(p, q, mat, uv=None, both=False):
    for turn in ((1, -1) if both else (1,)):
        base, points = len(p.verts), q[::turn]
        p.verts += [Vector(v) for v in points]
        p.face([base + i for i in range(len(q))], (uv or [(0, 0), (1, 0), (1, 1), (0, 1)])[::turn], mat)


class Hull:
    """Kadłub z przekrojów: szerokość, stępka i burta w kolejnych miejscach od rufy do dziobu."""

    def __init__(self, stations, thick=0.07):
        self.stations, self.thick = stations, thick

    def ring(self, i, inset):
        y, half, keel, top = self.stations[i]
        half, keel = max(half - inset, 0.012), keel + inset * 1.4
        # Od lewej burty przez stępkę do prawej, z zaokrąglonym dnem.
        shape = ((-1, 1), (-0.97, 0.62), (-0.8, 0.26), (-0.42, 0.06), (0, 0), (0.42, 0.06), (0.8, 0.26), (0.97, 0.62), (1, 1))
        return [Vector((x * half, y, keel + (top - keel) * z)) for x, z in shape]

    def build(self, p, strake="paint"):
        for inset, outside in ((0.0, True), (self.thick, False)):
            rings = [self.ring(i, inset) for i in range(len(self.stations))]
            for i in range(len(rings) - 1):
                for k in range(8):
                    a, b, c, d = rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]
                    y0, y1 = self.stations[i][0] / 2, self.stations[i + 1][0] / 2
                    uv = [(k / 3, y0), ((k + 1) / 3, y0), ((k + 1) / 3, y1), (k / 3, y1)]
                    uv = [(v, u) for u, v in uv]
                    mat = strake if outside and k in (0, 7) else "plank"
                    base = len(p.verts)
                    p.verts += [d, c, b, a] if outside else [a, b, c, d]
                    p.face([base, base + 1, base + 2, base + 3], uv[::-1] if outside else uv, mat)
            back = rings[0]  # pawęż
            base = len(p.verts)
            p.verts += back if outside else back[::-1]
            flat = [(v.x / 2, v.z / 2) for v in back]
            p.face(list(range(base, base + 9)), flat if outside else flat[::-1], "plank")
        for s in (-1, 1):  # listwa na burcie
            p.tube([(s * (h - self.thick / 2), y, t + 0.02, 0.07, 0.05) for y, h, k, t in self.stations], sides=6, steps=2, mat="timber")
        y, h, k, t = self.stations[0]
        p.tube([(-h, y, t + 0.02, 0.06, 0.06), (h, y, t + 0.02, 0.06, 0.06)], sides=6, steps=1, mat="timber")
        y, h, k, t = self.stations[-1]
        p.tube([(0, self.stations[-2][0], self.stations[-2][2], 0.05, 0.05), (0, y + 0.03, (k + t) / 2, 0.06, 0.06), (0, y + 0.08, t + 0.14, 0.05, 0.05)], sides=6, steps=2, mat="timber")

    def width(self, y):
        for a, b in zip(self.stations, self.stations[1:]):
            if a[0] <= y <= b[0]:
                t = (y - a[0]) / (b[0] - a[0])
                return a[1] + (b[1] - a[1]) * t - self.thick
        return 0

    def lid(self, root, lower=0.05):
        p = Part("Lid", root)
        left = [Vector((-h + 0.03, y, t - lower)) for y, h, k, t in self.stations]
        right = [Vector((h - 0.03, y, t - lower)) for y, h, k, t in self.stations]
        for i in range(len(left) - 1):
            quad(p, [left[i], right[i], right[i + 1], left[i + 1]], "lid", both=True)
        p.build()


def rowboat():
    root = empty("Rowboat")
    p = Part("Hull", root)
    hull = Hull([(-2.3, 0.62, -0.12, 0.62), (-1.6, 0.78, -0.24, 0.54), (-0.7, 0.88, -0.3, 0.5), (0.3, 0.86, -0.3, 0.5),
                 (1.2, 0.68, -0.26, 0.56), (1.9, 0.4, -0.16, 0.66), (2.4, 0.05, 0.12, 0.8)])
    hull.build(p)
    for y, z in ((-1.55, 0.26), (0.0, 0.24), (1.25, 0.28)):  # ławki
        w = hull.width(y) - 0.02
        box(p, -w, w, y - 0.16, y + 0.16, z, z + 0.05, "timber")
    box(p, -0.45, 0.45, -1.9, 1.5, -0.14, -0.1, "plank")
    for s in (-1, 1):  # dulki
        p.tube([(s * 0.86, 0.42, 0.5, 0.05, 0.05), (s * 0.86, 0.42, 0.64, 0.04, 0.04)], sides=6, steps=1, mat="iron")
    p.tube([(0.12 * cos(a / 2), 1.75 + 0.12 * sin(a / 2), 0.3 + a * 0.004, 0.025, 0.025) for a in range(0, 38)], sides=4, steps=1, mat="rope")
    natural(p, 5, small={"plank": 0.006}, shade=0.35)
    p.build()
    for s, name in ((-1, "OarL"), (1, "OarR")):
        oar = Part(name, root, (s * 0.86, 0.42, 0.66))
        oar.tube([(-s * 0.62, 0, 0.0, 0.028, 0.028), (s * 1.6, 0, 0.0, 0.026, 0.026)], sides=6, steps=1, mat="timber")
        oar.tube([(s * 1.5, 0, 0, 0.03, 0.02), (s * 1.75, 0, 0, 0.03, 0.09), (s * 2.2, 0, 0, 0.025, 0.11), (s * 2.26, 0, 0, 0.01, 0.06)], sides=6, steps=2, mat="timber")
        natural(oar, 3, shade=0.2)
        oar.build()
    hull.lid(root)


def sheet(p, corners, belly, mat, across=6, up=7):
    """Żagiel: siatka między czterema rogami, wydęta w bok."""
    a, b, c, d = (Vector(v) for v in corners)
    grid = []
    for j in range(up + 1):
        t = j / up
        left, right = a.lerp(d, t), b.lerp(c, t)
        row = []
        for i in range(across + 1):
            s = i / across
            v = left.lerp(right, s)
            v.x += belly * sin(pi * min(s * 1.15, 1) ** 0.8) * sin(pi * (0.12 + 0.8 * t))
            row.append((v, (s * 2, t * 3)))
        grid.append(row)
    for j in range(up):
        for i in range(across):
            q = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
            band = "cloth" if j % 2 == 0 else "canvas"  # pasy w kolorze wyspy
            quad(p, [v for v, _ in q], band if mat == "stripes" else mat, [u for _, u in q], both=True)


def sailboat():
    root = empty("Sailboat")
    p = Part("Hull", root)
    hull = Hull([(-3.6, 0.85, -0.1, 0.95), (-2.6, 1.12, -0.34, 0.82), (-1.3, 1.26, -0.46, 0.74), (0.2, 1.24, -0.48, 0.74),
                 (1.6, 1.0, -0.42, 0.84), (2.8, 0.58, -0.24, 1.0), (3.7, 0.05, 0.2, 1.25)], 0.09)
    hull.build(p)
    for y, z in ((-2.7, 0.4), (-1.2, 0.38), (0.35, 0.38)):
        w = hull.width(y) - 0.02
        box(p, -w, w, y - 0.2, y + 0.2, z, z + 0.06, "timber")
    box(p, -0.7, 0.7, -3.1, 2.2, -0.18, -0.13, "plank")
    for i in range(5):  # pokład dziobowy
        y = 1.75 + i * 0.32
        w = max(hull.width(y + 0.3), 0.05)
        box(p, -w, w, y, y + 0.3, 0.74 + i * 0.05, 0.79 + i * 0.05, "plank")
    p.tube([(0, 1.0, -0.2, 0.12, 0.12), (0, 1.0, 3.5, 0.1, 0.1), (0, 1.0, 7.4, 0.06, 0.06)], sides=8, steps=2, mat="timber")
    p.ball((0, 1.0, 7.45), 0.1, "gold")
    p.tube([(0, 3.4, 1.15, 0.07, 0.07), (0, 5.0, 1.55, 0.04, 0.04)], sides=6, steps=1, mat="timber")  # bukszpryt
    for a, b in (((0, 1.0, 7.1), (0, 4.9, 1.55)), ((0, 1.0, 7.1), (1.12, -0.3, 0.8)), ((0, 1.0, 7.1), (-1.12, -0.3, 0.8))):
        p.tube([(*a, 0.018, 0.018), (*b, 0.018, 0.018)], sides=4, steps=1, mat="rope")
    p.tube([(0, -3.65, -0.4, 0.04, 0.16), (0, -3.72, 0.4, 0.04, 0.14), (0, -3.66, 1.05, 0.04, 0.05)], sides=6, steps=2, mat="timber")  # ster
    p.tube([(0, -3.66, 1.05, 0.035, 0.035), (0, -2.75, 1.12, 0.03, 0.03)], sides=6, steps=1, mat="timber")
    for x, y in ((0.5, 1.4), (-0.45, 1.45)):  # zwoje lin i beczułka
        p.tube([(x + 0.17 * cos(k / 2), y + 0.17 * sin(k / 2), -0.08 + k * 0.006, 0.03, 0.03) for k in range(38)], sides=4, steps=1, mat="rope")
    p.tube([(-0.72, -2.0, -0.12, 0.2, 0.2), (-0.72, -2.0, 0.12, 0.25, 0.25), (-0.72, -2.0, 0.36, 0.2, 0.2)], sides=9, steps=2, mat="timber")
    natural(p, 8, small={"plank": 0.008}, shade=0.35)
    p.build()
    sail = Part("Sail", root, (0, 1.0, 0))  # obraca się wokół masztu
    sail.tube([(0, 0, 1.55, 0.05, 0.05), (0, -3.7, 1.7, 0.04, 0.04)], sides=6, steps=1, mat="timber")
    sail.tube([(0, 0.0, 5.2, 0.045, 0.045), (0, -2.1, 7.0, 0.03, 0.03)], sides=6, steps=1, mat="timber")
    sheet(sail, [(0, -0.12, 1.65), (0, -3.6, 1.78), (0, -2.05, 6.9), (0, -0.12, 5.2)], 0.55, "stripes")
    sail.build()
    jib = Part("Jib", root, (0, 4.8, 1.6))
    sheet(jib, [(0, 0, 0), (0, -3.4, 0.05), (0, -3.72, 5.0), (0, -3.68, 5.1)], 0.4, "canvas", 4, 6)
    jib.build()
    flag = Part("Flag", root, (0, 1.0, 7.3))
    quad(flag, [(0, 0, -0.25), (0, -1.0, -0.02), (0, -1.0, 0.02), (0, 0, 0.25)], "cloth", both=True)
    flag.build()
    hull.lid(root, 0.1)


def dock():
    """Pomost: początek na plaży w Y = 0, koniec w morzu w Y = 16. Deski leżą na wysokości 1 m."""
    root = empty("Dock")
    p, rng = Part("Dock", root), random.Random(4)
    y = -5.0
    while y < 16:
        w, tilt = rng.uniform(0.34, 0.44), rng.uniform(-0.02, 0.02)
        z = 1.0 + min(y + 0.6, 0) * 0.3  # od lądu łagodny podjazd
        half = 1.5 + rng.uniform(-0.1, 0.12)
        box(p, -half, half, y, y + w, z - 0.09 + tilt, z + tilt, "plank")
        y += w + 0.035
    for s in (-1, 1):
        p.tube([(s * 1.15, -5, -0.5, 0.09, 0.09), (s * 1.15, -0.6, 0.84, 0.09, 0.09), (s * 1.15, 16, 0.84, 0.09, 0.09)], sides=6, steps=1, mat="timber")
        for k in range(6):
            at, top = 0.6 + k * 3.0, 1.75 if k in (1, 3, 5) else 1.05
            lean = rng.uniform(-0.06, 0.06)
            p.tube([(s * 1.55 + lean, at, -5.0, 0.17, 0.17), (s * 1.55, at, top, 0.14, 0.14)], sides=7, steps=1, mat="wood")
            if top > 1.5:
                p.tube([(s * 1.55 + 0.19 * cos(j * 0.9), at + 0.19 * sin(j * 0.9), 1.3 + j * 0.011, 0.03, 0.03) for j in range(22)], sides=4, steps=1, mat="rope")
    p.tube([(1.55, 15.6, 1.7, 0.07, 0.07), (1.55, 15.6, 3.6, 0.06, 0.06), (1.2, 15.6, 3.75, 0.05, 0.05)], sides=6, steps=2, mat="timber")
    natural(p, 6, small={"plank": 0.01}, shade=0.3)
    p.build()
    lamp = Part("Lamp", root, (1.15, 15.6, 3.4))
    lamp.tube([(0, 0, -0.22, 0.12, 0.12), (0, 0, 0.12, 0.14, 0.14)], sides=8, steps=1, mat="gold")
    lamp.tube([(0, 0, 0.12, 0.2, 0.2), (0, 0, 0.32, 0.03, 0.03)], sides=8, steps=1, mat="iron")
    lamp.build()


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for build in (rowboat, sailboat, dock):
        if not wanted or build.__name__ in wanted:
            start(SLOTS)
            build()
            export(MODELS / f"{build.__name__}.glb")
