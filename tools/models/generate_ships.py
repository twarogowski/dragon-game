"""Buduje duże statki: piracki, kupiecki, kuter, drakkar i katamaran.

Użycie: blender --background --factory-startup --python tools/models/generate_ships.py [-- nazwa ...]

Dziób patrzy w +Y, a poziom wody to Z = 0. Części Flag, OarsL i OarsR porusza gra.
Wysokości pokładów muszą się zgadzać z resources/ships/*.tres.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from generate_boats import Hull, box, quad, sheet  # noqa: E402
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["plank", "timber", "wood", "rope", "iron", "gold", "cloth", "canvas", "paint", "lid",
         "bone", "dark", "flame", "fish", "thatch"]

STEP = 0.5  # głębokość stopnia; schody mają być łagodne, bo wchodzi po nich gracz


def beam(p, a, b, r, mat="timber", end=None, sides=6):
    end = end or r
    p.tube([(*a, r, r), (*b, end, end)], sides=sides, steps=1, mat=mat)


def deck(p, hull, y0, y1, z, parts=5):
    """Pokład od burty do burty."""
    ys = [y0 + (y1 - y0) * i / parts for i in range(parts + 1)]
    for a, b in zip(ys, ys[1:]):
        wa, wb = hull.width(a) * 0.985, hull.width(b) * 0.985
        quad(p, [(-wa, a, z), (wa, a, z), (wb, b, z), (-wb, b, z)], "plank",
             [(a / 2, -wa / 2), (a / 2, wa / 2), (b / 2, wb / 2), (b / 2, -wb / 2)])


def wall(p, hull, y, z0, z1, mat="plank", face=1):
    """Ścianka w poprzek kadłuba, na przykład pod wyższym pokładem. face: 1 patrzy na dziób."""
    w = hull.width(y) * 0.985
    q = [(w, y, z0), (-w, y, z0), (-w, y, z1), (w, y, z1)]
    uv = [(0, 0), (w, 0), (w, (z1 - z0) / 2), (0, (z1 - z0) / 2)]
    quad(p, q if face > 0 else q[::-1], mat, uv if face > 0 else uv[::-1])


def stairs(p, x, y, z0, z1, way, count=5, half=0.55):
    """Schody w górę w stronę way (1: do dziobu, -1: do rufy), kończą się w miejscu y."""
    for i in range(count):
        z = z0 + (z1 - z0) * (i + 1) / count
        at = y - way * (count - i) * STEP
        box(p, x - half, x + half, min(at, at + way * (STEP + 0.03)), max(at, at + way * (STEP + 0.03)), z - 0.12, z, "timber")


def rail(p, hull, y0, y1, z, high=0.85, count=6):
    """Barierka wzdłuż obu burt."""
    for s in (-1, 1):
        points = []
        for i in range(count + 1):
            y = y0 + (y1 - y0) * i / count
            x = s * (hull.width(y) + 0.02)
            beam(p, (x, y, z), (x, y, z + high), 0.05, sides=5)
            points.append((x, y, z + high, 0.06, 0.06))
        p.tube(points, sides=5, steps=1, mat="timber")


class SquareSail:
    """Prostokątny żagiel w poprzek statku, wydęty do przodu."""

    def __init__(self, y, low, high, half_low, half_high, belly):
        self.y, self.low, self.high = y, low, high
        self.half = (half_low, half_high)
        self.belly = belly

    def at(self, s, t):
        """s: od -1 do 1 w poprzek, t: od 0 do 1 w górę."""
        half = self.half[0] + (self.half[1] - self.half[0]) * t
        bulge = self.belly * cos(s * pi / 2 * 0.9) * sin(pi * (0.08 + 0.84 * t))
        lift = 0.35 * (1 - s * s) * (1 - t) ** 3  # dolny brzeg jest podcięty
        return Vector((s * half, self.y + bulge, self.low + (self.high - self.low) * t + lift))

    def build(self, p, bands=("cloth",), across=8, up=6):
        for j in range(up):
            for i in range(across):
                cells = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                q = [self.at(a / across * 2 - 1, b / up) for a, b in cells]
                quad(p, q, bands[(i // 2) % len(bands)], [(a / 2, b / 2) for a, b in cells], both=True)
        beam(p, (-self.half[1] - 0.35, self.y, self.high + 0.05), (self.half[1] + 0.35, self.y, self.high + 0.05), 0.09)

    def skull(self, p, size):
        """Czaszka i piszczele po obu stronach żagla."""
        wide, tall = (self.half[0] + self.half[1]) / 2, self.high - self.low

        def put(x, z, front, up):
            v = self.at(x * size / wide, 0.52 + z * size / tall)
            v.y += up if front else -up
            return v

        for front in (True, False):
            skull(p, lambda x, z, up: put(x, z, front, up), front)


def skull(p, put, front, scale=1.0):
    """Płaska czaszka: put(x, z, wysunięcie) zamienia jej punkty na miejsca w modelu."""
    def fan(points, mat, up):
        n = len(points)
        ids = points if not front else points[::-1]
        middle = (sum(x for x, _ in points) / n, sum(z for _, z in points) / n)
        for k in range(n):
            a, b = ids[k], ids[(k + 1) % n]
            base = len(p.verts)
            p.verts += [put(*middle, up), put(*a, up), put(*b, up)]
            p.face([base, base + 1, base + 2], [(0.5, 0.5), (0, 0), (1, 0)], mat)

    def disc(x, z, rx, rz, mat, up, n=9):
        fan([(x + rx * cos(2 * pi * k / n), z + rz * sin(2 * pi * k / n)) for k in range(n)], mat, up)

    for s in (-1, 1):  # piszczele
        for t in (0, 0.5):  # dwa odcinki, żeby kość układała się na wydętym płótnie
            a, b = Vector((-0.95 * s, -0.95)), Vector((0.95 * s, -0.1))
            c, d = a.lerp(b, t), a.lerp(b, t + 0.5)
            side = Vector((-(b - a).y, (b - a).x)).normalized() * 0.09
            strip = [c - side, d - side, d + side, c + side]
            fan([(v.x, v.y) for v in (strip if s > 0 else strip)], "bone", 0.07)
        for x, z in ((-0.95 * s, -0.95), (0.95 * s, -0.1)):
            disc(x, z, 0.16, 0.16, "bone", 0.075, 6)
    disc(0, 0.22, 0.62, 0.56, "bone", 0.1, 12)
    fan([(-0.34, -0.55), (0.34, -0.55), (0.4, -0.2), (-0.4, -0.2)], "bone", 0.1)
    for s in (-1, 1):
        disc(0.25 * s, 0.14, 0.17, 0.19, "dark", 0.13, 8)
        fan([(0.1 * s - 0.018, -0.52), (0.1 * s + 0.018, -0.52), (0.1 * s + 0.018, -0.3), (0.1 * s - 0.018, -0.3)], "dark", 0.13)
    fan([(-0.07, -0.18), (0.07, -0.18), (0, -0.02)], "dark", 0.13)


def shrouds(p, hull, y, top, z, spread=1.1):
    """Drabinki z lin od burt do masztu."""
    for s in (-1, 1):
        feet = [Vector((s * (hull.width(y + d) + 0.05), y + d, z)) for d in (-spread, 0, spread)]
        head = Vector((s * 0.12, y, top))
        for foot in feet:
            beam(p, foot, head, 0.022, "rope", sides=3)
        for k in range(1, 7):
            t = k / 8
            beam(p, feet[0].lerp(head, t), feet[2].lerp(head, t), 0.016, "rope", sides=3)


def mast(p, y, z0, top, r=0.2, nest=None):
    p.tube([(0, y, z0, r, r), (0, y, (z0 + top) / 2, r * 0.85, r * 0.85), (0, y, top, r * 0.45, r * 0.45)], sides=8, steps=2, mat="timber")
    p.ball((0, y, top + 0.08), r * 0.7, "gold")
    if nest:  # bocianie gniazdo
        p.tube([(0, y, nest, 0.45, 0.45), (0, y, nest + 0.15, 0.62, 0.62), (0, y, nest + 0.75, 0.7, 0.7)], sides=9, steps=1, mat="plank")


def barrel(p, x, y, z, r=0.34, high=0.85):
    p.tube([(x, y, z, r * 0.8, r * 0.8), (x, y, z + high / 2, r, r), (x, y, z + high, r * 0.8, r * 0.8)], sides=8, steps=2, mat="timber")
    p.tube([(x, y, z + high * 0.24, r * 0.98, r * 0.98), (x, y, z + high * 0.32, r * 1.01, r * 1.01)], sides=8, steps=1, mat="iron")


def knob(p, x, y, z, r, mat, out=0):
    """Tania kulka: osiem ścian. out przesuwa czubek w bok, dla guzów na tarczach."""
    base = len(p.verts)
    p.verts += [Vector((x + r * cos(k * pi / 2), y + r * sin(k * pi / 2), z)) for k in range(4)]
    p.verts += [Vector((x + out, y, z + r)), Vector((x, y, z - r))]
    for k in range(4):
        n = (k + 1) % 4
        p.face([base + k, base + n, base + 4], [(0, 0), (0.1, 0), (0, 0.1)], mat)
        p.face([base + n, base + k, base + 5], [(0, 0), (0.1, 0), (0, 0.1)], mat)


def crate(p, x, y, z, s=0.8, mat="plank"):
    box(p, x - s / 2, x + s / 2, y - s / 2, y + s / 2, z, z + s * 0.85, mat)
    box(p, x - s * 0.54, x + s * 0.54, y - s * 0.54, y + s * 0.54, z + s * 0.34, z + s * 0.46, "timber")


def wheel(p, y, z):
    """Koło sterowe na słupku."""
    box(p, -0.12, 0.12, y - 0.15, y + 0.1, z, z + 0.95, "timber")
    ring = [(0.5 * cos(a * pi / 6), y - 0.24, z + 1.05 + 0.5 * sin(a * pi / 6), 0.045, 0.045) for a in range(13)]
    p.tube(ring, sides=5, steps=1, mat="timber")
    for k in range(4):
        a = k * pi / 4
        beam(p, (-0.66 * cos(a), y - 0.24, z + 1.05 - 0.66 * sin(a)), (0.66 * cos(a), y - 0.24, z + 1.05 + 0.66 * sin(a)), 0.03, sides=4)


def lantern(p, x, y, z, size=1.0):
    beam(p, (x, y, z), (x, y, z + 0.5 * size), 0.05, "iron", sides=5)
    p.tube([(x, y, z + 0.5 * size, 0.16 * size, 0.16 * size), (x, y, z + 0.95 * size, 0.22 * size, 0.22 * size)], sides=6, steps=1, mat="flame")
    p.tube([(x, y, z + 0.95 * size, 0.27 * size, 0.27 * size), (x, y, z + 1.2 * size, 0.04, 0.04)], sides=6, steps=1, mat="gold")


def pennant(root, y, z, long=2.2, high=1.0, mat="cloth", bones=False):
    """Flaga powiewa do tyłu; gra obraca ją wokół masztu."""
    flag = Part("Flag", root, (0, y, z))
    grid = [[Vector((0.12 * sin(i * 1.7), -long * i / 5, high * (j - 0.5))) for j in range(2)] for i in range(6)]
    for i in range(5):
        uv = [(i / 3, 0), ((i + 1) / 3, 0), ((i + 1) / 3, 0.5), (i / 3, 0.5)]
        quad(flag, [grid[i][0], grid[i + 1][0], grid[i + 1][1], grid[i][1]], mat, uv, both=True)
    if bones:
        size = high * 0.42
        for front in (True, False):
            side = 1 if front else -1
            skull(flag, lambda x, w, up: Vector((side * (0.1 + up * 0.5), -long * 0.45 + x * size, w * size)), not front)
    flag.build()


class Solid:
    """Prosta bryła, po której się chodzi. Gra bierze z niej tylko kolizję i jej nie rysuje."""

    def __init__(self, root):
        self.p = Part("Solid", root)

    def sides(self, hull, shift=0.0):
        for a, b in zip(hull.stations, hull.stations[1:]):
            for s in (-1, 1):
                quad(self.p, [(shift + s * a[1], a[0], -0.8), (shift + s * b[1], b[0], -0.8), (shift + s * b[1], b[0], b[3]), (shift + s * a[1], a[0], a[3])], "lid")
        y, h, k, t = hull.stations[0]
        quad(self.p, [(shift - h, y, -0.8), (shift + h, y, -0.8), (shift + h, y, t), (shift - h, y, t)], "lid")

    def deck(self, hull, y0, y1, z):
        deck(self.p, hull, y0, y1, z, 3)

    def wall(self, hull, y, z0, z1):
        w = hull.width(y)
        quad(self.p, [(-w, y, z0), (w, y, z0), (w, y, z1), (-w, y, z1)], "lid")

    def ramp(self, x, y, z0, z1, way, count=5, half=0.6):
        low = y - way * count * STEP
        quad(self.p, [(x - half, low, z0), (x + half, low, z0), (x + half, y, z1), (x - half, y, z1)], "lid")

    def box(self, x0, x1, y0, y1, z0, z1):
        box(self.p, x0, x1, y0, y1, z0, z1, "lid")

    def mast(self, y, z, r=0.25):
        self.box(-r, r, y - r, y + r, z, z + 4.5)


def finish(p, hull=None, root=None, seed=3):
    natural(p, seed, small={"plank": 0.012}, shade=0.4)
    p.build()
    if hull:
        hull.lid(root, 0.15)


def pirateship():
    root = empty("Pirateship")
    p = Part("Hull", root)
    hull = Hull([(-11.6, 2.1, 0.7, 5.2), (-10.4, 2.75, -0.5, 4.75), (-7.6, 3.2, -1.2, 4.3), (-5.4, 3.4, -1.4, 3.5), (-1.5, 3.5, -1.5, 3.0),
                 (3.0, 3.3, -1.5, 3.05), (6.4, 2.7, -1.3, 3.6), (9.2, 1.6, -0.8, 4.2), (11.6, 0.1, 0.6, 4.9)], 0.16)
    hull.build(p)
    deck(p, hull, -5.4, 6.4, 2.0)
    deck(p, hull, -11.4, -5.4, 3.6, 4)
    deck(p, hull, 6.4, 11.2, 2.8, 4)
    wall(p, hull, -5.4, 2.0, 3.6)
    wall(p, hull, 6.4, 2.0, 2.8, face=-1)
    for s in (-1, 1):
        stairs(p, s * 2.2, -5.4, 2.0, 3.6, -1)
        stairs(p, s * 1.7, 6.4, 2.0, 2.8, 1, 3)
        for y in (-1.7, 0.7, 3.1):  # armaty
            x = s * (hull.width(y) - 0.9)
            box(p, min(x, x + s * 0.7), max(x, x + s * 0.7), y - 0.32, y + 0.32, 2.0, 2.36, "timber")
            p.tube([(x - s * 0.1, y, 2.62, 0.2, 0.2), (x + s * 0.8, y, 2.64, 0.17, 0.17), (x + s * 1.75, y, 2.68, 0.13, 0.13), (x + s * 1.95, y, 2.69, 0.17, 0.17)], sides=8, steps=1, mat="iron")
            quad(p, [(s * 3.62, y - s * 0.4, 2.35), (s * 3.62, y + s * 0.4, 2.35), (s * 3.62, y + s * 0.4, 3.0), (s * 3.62, y - s * 0.4, 3.0)], "dark")
    box(p, -0.55, 0.55, -5.36, -5.3, 2.0, 3.45, "dark")  # drzwi kajuty
    for s in (-1, 1):  # okna na rufie
        for x in (0.55, 1.4):
            box(p, s * x - 0.3, s * x + 0.3, -11.72, -11.55, 3.1, 3.8, "flame")
            box(p, s * x - 0.36, s * x + 0.36, -11.7, -11.55, 3.0, 3.1, "gold")
    p.tube([(-2.1, -11.62, 4.15, 0.1, 0.1), (2.1, -11.62, 4.15, 0.1, 0.1)], sides=6, steps=1, mat="gold")
    for s in (-1, 1):  # złote listwy na burtach
        p.tube([(s * (h + 0.02), y, t - 0.55, 0.07, 0.07) for y, h, k, t in hull.stations[:-1]], sides=5, steps=2, mat="gold")
    rail(p, hull, -11.2, -5.6, 4.4, 0.35, 4)
    wheel(p, -8.6, 3.6)
    for x in (-1.6, 0, 1.6):
        lantern(p, x, -11.4, 5.2 if x else 5.3, 1.0 if x else 1.3)
    mast(p, -7.4, 3.4, 12.5, 0.2)
    mast(p, 0.4, 1.8, 17.0, 0.27, 13.0)
    mast(p, 6.0, 1.8, 14.5, 0.22)
    main = SquareSail(0.75, 5.4, 11.2, 4.2, 3.6, 1.35)
    main.build(p)
    main.skull(p, 1.9)
    SquareSail(0.7, 13.9, 16.1, 2.9, 2.2, 0.6).build(p, across=6, up=4)
    SquareSail(6.3, 5.6, 10.0, 3.3, 2.9, 1.0).build(p, across=6, up=5)
    SquareSail(6.25, 10.7, 13.4, 2.6, 2.0, 0.7).build(p, across=6, up=4)
    beam(p, (0, -7.4, 5.6), (0, -12.6, 6.2), 0.09)
    sheet(p, [(0, -7.6, 5.7), (0, -12.4, 6.25), (0, -10.4, 11.2), (0, -7.6, 9.6)], 0.6, "cloth", 5, 5)
    beam(p, (0, 10.4, 4.1), (0, 15.6, 6.4), 0.16, end=0.08)
    sheet(p, [(0, 14.9, 6.2), (0, 7.4, 4.9), (0, 6.35, 12.0), (0, 6.4, 12.1)], 0.6, "cloth", 4, 5)
    for a, b in (((0, 15.4, 6.3), (0, 6.0, 14.2)), ((0, 6.0, 14.2), (0, 0.4, 16.6)), ((0, 0.4, 16.6), (0, -7.4, 12.2)), ((0, -7.4, 12.2), (0, -11.4, 5.6))):
        beam(p, a, b, 0.025, "rope", sides=3)
    shrouds(p, hull, 0.0, 12.6, 3.0)
    shrouds(p, hull, 5.4, 10.4, 3.4, 0.8)
    # Rzeźba na dziobie: czaszka z rogami.
    p.ball((0, 11.95, 4.35), 0.42, "bone", 0.85)
    for s in (-1, 1):
        p.cone((s * 0.25, 11.9, 4.6), (s * 0.75, 12.3, 5.2), 0.12, "bone", (s * 0.2, 0, -0.1))
        p.ball((s * 0.16, 12.28, 4.42), 0.1, "dark")
    for x, y in ((-0.95, -4.9), (2.3, 4.55), (-2.4, 4.4)):
        barrel(p, x, y, 2.0)
    box(p, -0.9, 0.9, 1.9, 3.5, 2.0, 2.14, "timber")  # luk ładowni
    finish(p, seed=11)
    walk = Solid(root)
    walk.sides(hull)
    walk.deck(hull, -5.4, 6.4, 2.0)
    walk.deck(hull, -11.4, -5.4, 3.6)
    walk.deck(hull, 6.4, 11.2, 2.8)
    walk.wall(hull, -5.4, 2.0, 3.6)
    walk.wall(hull, 6.4, 2.0, 2.8)
    for s in (-1, 1):
        walk.ramp(s * 2.2, -5.4, 2.0, 3.6, -1)
        walk.ramp(s * 1.7, 6.4, 2.0, 2.8, 1, 3)
        for y in (-1.7, 0.7, 3.1):
            x = s * (hull.width(y) - 0.55)
            walk.box(x - 0.5, x + 0.5, y - 0.3, y + 0.3, 2.0, 2.8)
    for y, z in ((-7.4, 3.6), (0.4, 2.0), (6.0, 2.0)):
        walk.mast(y, z)
    walk.box(-0.4, 0.4, -9.0, -8.4, 3.6, 4.7)
    walk.p.build()
    pennant(root, 0.4, 16.6, 2.6, 1.4, "cloth", True)


def merchantship():
    root = empty("Merchantship")
    p = Part("Hull", root)
    hull = Hull([(-12.4, 2.5, 0.8, 4.9), (-11.0, 3.2, -0.6, 4.6), (-7.0, 3.8, -1.5, 4.0), (-4.6, 4.0, -1.6, 3.1), (0, 4.05, -1.7, 2.9),
                 (5.0, 3.8, -1.6, 3.0), (8.6, 2.9, -1.3, 3.5), (11.2, 1.5, -0.6, 4.0), (12.9, 0.1, 0.7, 4.5)], 0.16)
    hull.build(p)
    deck(p, hull, -5.0, 12.4, 1.9, 8)
    deck(p, hull, -12.2, -5.0, 3.4, 4)
    wall(p, hull, -5.0, 1.9, 3.4)
    for s in (-1, 1):
        stairs(p, s * 2.9, -5.0, 1.9, 3.4, -1)
        for y in (-3.0, 0.5, 4.0):  # okrągłe okienka
            p.tube([(s * 4.0, y, 1.1, 0.26, 0.26), (s * 4.14, y, 1.1, 0.26, 0.26)], sides=8, steps=1, mat="gold")
        p.tube([(s * (h + 0.02), y, t - 0.5, 0.09, 0.09) for y, h, k, t in hull.stations[:-1]], sides=5, steps=2, mat="gold")
    for x in (-1.5, -0.5, 0.5, 1.5):
        box(p, x - 0.32, x + 0.32, -12.52, -12.35, 2.9, 3.7, "flame")
    rail(p, hull, -12.0, -5.2, 4.2, 0.4, 5)
    wheel(p, -9.4, 3.4)
    lantern(p, 0, -12.2, 4.9, 1.3)
    mast(p, 0.8, 1.7, 15.6, 0.28, 11.8)
    mast(p, 7.6, 1.7, 12.6, 0.22)
    SquareSail(1.15, 5.0, 10.6, 4.6, 4.0, 1.5).build(p, ("canvas", "cloth"))
    SquareSail(1.1, 12.4, 14.8, 3.1, 2.4, 0.7).build(p, ("cloth", "canvas"), 8, 4)
    SquareSail(7.9, 4.9, 9.4, 3.5, 3.0, 1.1).build(p, ("canvas", "cloth"), 8, 5)
    beam(p, (0, 11.6, 3.8), (0, 16.4, 5.4), 0.16, end=0.08)
    sheet(p, [(0, 15.8, 5.2), (0, 9.0, 4.2), (0, 7.95, 11.0), (0, 8.0, 11.1)], 0.6, "canvas", 4, 5)
    for a, b in (((0, 16.2, 5.3), (0, 7.6, 12.3)), ((0, 7.6, 12.3), (0, 0.8, 15.2)), ((0, 0.8, 15.2), (0, -11.8, 4.8))):
        beam(p, a, b, 0.025, "rope", sides=3)
    shrouds(p, hull, 0.4, 11.4, 2.9)
    shrouds(p, hull, 7.0, 9.2, 3.2, 0.8)
    # Ładunek zostawia wolne przejścia przy obu burtach i miejsce na stragan za masztem.
    rng = random.Random(7)
    for x, y, z in ((-0.6, 3.0, 1.9), (0.5, 3.1, 1.9), (0.0, 4.1, 1.9), (-0.1, 3.3, 2.65)):
        crate(p, x, y, z, rng.uniform(0.85, 1.0))
    for x, y in ((-2.9, 6.6), (-2.6, 7.4), (2.8, 6.8), (2.4, 7.7)):
        barrel(p, x, y, 1.9)
    for x, y in ((-0.7, 9.4), (0.3, 9.9), (0.2, 9.0)):  # worki
        p.tube([(x, y, 1.9, 0.36, 0.36), (x, y, 2.2, 0.42, 0.42), (x, y, 2.52, 0.12, 0.12), (x, y, 2.66, 0.2, 0.2)], sides=7, steps=2, mat="canvas")
    p.ball((0, 13.2, 4.3), 0.38, "gold")
    finish(p, seed=12)
    walk = Solid(root)
    walk.sides(hull)
    walk.deck(hull, -5.0, 12.4, 1.9)
    walk.deck(hull, -12.2, -5.0, 3.4)
    walk.wall(hull, -5.0, 1.9, 3.4)
    for s in (-1, 1):
        walk.ramp(s * 2.9, -5.0, 1.9, 3.4, -1)
        walk.box(min(s * 2.2, s * 3.1), max(s * 2.2, s * 3.1), 6.3, 8.0, 1.9, 2.75)
    walk.mast(0.8, 1.9)
    walk.mast(7.6, 1.9)
    walk.box(-1.1, 1.0, 2.5, 4.6, 1.9, 3.3)
    walk.box(-1.1, 0.7, 8.7, 10.3, 1.9, 2.5)
    walk.box(-0.4, 0.4, -9.8, -9.2, 3.4, 4.5)
    walk.p.build()
    pennant(root, 0.8, 15.2, 2.8, 0.9)


def fishingship():
    root = empty("Fishingship")
    p = Part("Hull", root)
    hull = Hull([(-6.3, 1.6, 0.1, 2.0), (-5.0, 1.95, -0.7, 1.85), (-2.0, 2.15, -1.0, 1.7), (1.5, 2.05, -1.0, 1.8),
                 (4.2, 1.4, -0.7, 2.2), (5.6, 0.7, -0.2, 2.6), (6.5, 0.08, 0.5, 2.9)], 0.12)
    hull.build(p)
    deck(p, hull, -6.2, 6.2, 1.1, 8)
    # Budka sternika
    box(p, -1.0, 1.0, 1.3, 3.1, 1.1, 3.0, "plank")
    box(p, -1.2, 1.2, 1.1, 3.3, 3.0, 3.14, "timber")
    for s in (-1, 1):
        box(p, min(s * 0.98, s * 1.04), max(s * 0.98, s * 1.04), 1.8, 2.6, 2.05, 2.65, "flame")
        box(p, s * 0.45 - 0.3, s * 0.45 + 0.3, 3.06, 3.13, 2.05, 2.65, "flame")
    box(p, -0.4, 0.4, 1.26, 1.32, 1.1, 2.75, "dark")
    mast(p, 0.6, 1.0, 9.2, 0.16)
    beam(p, (0, 0.5, 3.6), (0, -5.2, 4.0), 0.08)
    beam(p, (0, 0.5, 7.0), (0, -3.6, 8.7), 0.06)
    sheet(p, [(0, 0.35, 3.75), (0, -5.0, 4.1), (0, -3.5, 8.55), (0, 0.35, 6.9)], 0.75, "stripes")
    sheet(p, [(0, 6.4, 3.0), (0, 1.3, 3.6), (0, 0.75, 8.3), (0, 0.8, 8.4)], 0.5, "canvas", 4, 5)
    beam(p, (0, 6.4, 2.95), (0, 0.6, 8.9), 0.022, "rope", sides=3)
    shrouds(p, hull, 0.4, 8.0, 1.75, 0.7)
    # Sieć rozwieszona na wysięgniku przy lewej burcie
    beam(p, (-1.2, -1.2, 1.1), (-1.5, -1.2, 4.2), 0.07)
    beam(p, (-1.2, -4.4, 1.1), (-1.5, -4.4, 4.2), 0.07)
    beam(p, (-1.5, -0.9, 4.15), (-1.5, -4.7, 4.15), 0.06)
    for k in range(9):
        y = -1.2 - k * 0.4
        p.tube([(-1.5, y, 4.1, 0.016, 0.016), (-2.0, y - 0.05, 2.9, 0.016, 0.016), (-2.35, y, 1.4 - 0.25 * sin(k), 0.016, 0.016)], sides=3, steps=2, mat="rope")
    for x, z in ((-1.78, 3.5), (-2.0, 2.9), (-2.2, 2.2), (-2.33, 1.55)):
        beam(p, (x, -1.2, z), (x, -4.4, z), 0.016, "rope", sides=3)
    for k in range(5):  # korki
        knob(p, -2.36, -1.3 - k * 0.75, 1.3 - 0.2 * sin(k * 2), 0.13, "paint")
    rng = random.Random(9)
    for x, y in ((1.15, -1.6), (1.2, -2.7), (0.25, -5.2)):  # skrzynki z rybami
        box(p, x - 0.45, x + 0.45, y - 0.36, y + 0.36, 1.1, 1.45, "plank")
        for k in range(4):
            u, v = x + rng.uniform(-0.12, 0.12), y - 0.24 + k * 0.16
            p.tube([(u - 0.34, v, 1.5, 0.02, 0.07), (u - 0.1, v, 1.52, 0.05, 0.09), (u + 0.2, v, 1.5, 0.03, 0.04), (u + 0.32, v, 1.5, 0.012, 0.09)], sides=5, steps=1, mat="fish")
    barrel(p, 1.25, -4.2, 1.1, 0.3, 0.75)
    lantern(p, 0, 6.0, 2.6, 0.7)
    finish(p, seed=13)
    walk = Solid(root)
    walk.sides(hull)
    walk.deck(hull, -6.2, 6.2, 1.1)
    walk.box(-1.0, 1.0, 1.3, 3.1, 1.1, 3.1)
    walk.box(0.7, 1.65, -4.5, -1.2, 1.1, 1.6)
    walk.box(-0.2, 0.7, -5.6, -4.8, 1.1, 1.5)
    walk.mast(0.6, 1.1, 0.18)
    walk.p.build()
    pennant(root, 0.6, 8.9, 1.3, 0.5)


def drakkar():
    root = empty("Drakkar")
    p = Part("Hull", root)
    hull = Hull([(-9.0, 0.1, 1.0, 3.0), (-7.8, 0.85, 0.1, 1.95), (-5.0, 1.75, -0.45, 1.3), (0, 2.1, -0.6, 1.1),
                 (5.0, 1.75, -0.45, 1.3), (7.8, 0.85, 0.1, 1.95), (9.0, 0.1, 1.0, 3.0)], 0.1)
    hull.build(p, "timber")
    deck(p, hull, -7.4, 7.4, 0.5, 8)
    for i in range(6):  # ławki wioślarzy
        y = -4.4 + i * 1.7
        if abs(y - 0.4) > 0.6:
            w = hull.width(y) - 0.05
            for s in (-1, 1):
                box(p, min(s * 0.6, s * w), max(s * 0.6, s * w), y - 0.16, y + 0.16, 0.86, 0.93, "timber")
    # Szyja i głowa smoka na dziobie, a zakręcony ogon na rufie
    p.tube([(0, 8.7, 2.3, 0.2, 0.26), (0, 9.4, 3.2, 0.19, 0.25), (0, 9.45, 4.1, 0.2, 0.24), (0, 9.8, 4.6, 0.25, 0.27), (0, 10.5, 4.6, 0.19, 0.18), (0, 11.0, 4.5, 0.12, 0.1)], sides=8, steps=3, mat="timber")
    p.tube([(0, 9.95, 4.3, 0.14, 0.08), (0, 10.75, 4.15, 0.1, 0.05)], sides=6, steps=2, mat="timber")
    for s in (-1, 1):
        p.ball((s * 0.21, 10.1, 4.74), 0.09, "gold")
        p.cone((s * 0.14, 9.75, 4.8), (s * 0.3, 9.2, 5.35), 0.09, "bone", (0, -0.1, 0.12))
    for k in range(6):  # grzebień
        z = 2.7 + k * 0.33
        p.cone((0, 9.0 + min(k, 3) * 0.06, z), (0, 8.62 + min(k, 3) * 0.08, z + 0.28), 0.1, "gold")
    p.tube([(0, -8.7, 2.3, 0.18, 0.22), (0, -9.4, 3.4, 0.16, 0.18), (0, -9.3, 4.4, 0.13, 0.13), (0, -8.7, 4.7, 0.1, 0.1), (0, -8.45, 4.2, 0.07, 0.07), (0, -8.8, 4.05, 0.04, 0.04)], sides=7, steps=3, mat="timber")
    for i in range(10):  # tarcze
        y = -5.4 + i * 1.2
        for s in (-1, 1):
            x, mat = s * (hull.width(y) + 0.17), ("cloth", "gold", "canvas", "paint")[i % 4]
            z = 1.05 + abs(y) * 0.035
            p.tube([(x, y, z, 0.46, 0.46), (x + s * 0.07, y, z, 0.42, 0.42)], sides=9, steps=1, mat=mat)
            knob(p, x + s * 0.08, y, z, 0.13, "iron")
    mast(p, 0.4, 0.3, 8.8, 0.18)
    SquareSail(0.7, 2.9, 7.9, 3.4, 3.1, 1.2).build(p, ("cloth", "canvas"), 10, 6)
    for a in ((0, 8.4, 2.5), (0, -8.4, 2.5), (1.95, -0.6, 1.1), (-1.95, -0.6, 1.1)):
        beam(p, a, (0, 0.4, 8.5), 0.022, "rope", sides=3)
    for x, y in ((0.0, -5.6), (0.5, -6.1), (-0.45, 5.6)):
        barrel(p, x, y, 0.5, 0.3, 0.7)
    finish(p, hull, root, 14)
    walk = Solid(root)
    walk.sides(hull)
    walk.deck(hull, -7.4, 7.4, 0.5)
    walk.mast(0.4, 0.5, 0.2)
    walk.p.build()
    for s, name in ((-1, "OarsL"), (1, "OarsR")):  # cały rząd wioseł na jednej osi
        oars = Part(name, root, (s * 1.95, 0, 1.02))
        for i in range(5):
            y = -4.0 + i * 1.7
            beam(oars, (-s * 0.9, y, 0.18), (s * 3.0, y, -0.62), 0.035, sides=5)
            oars.tube([(s * 2.8, y, -0.58, 0.035, 0.03), (s * 3.2, y, -0.67, 0.12, 0.025), (s * 3.8, y, -0.8, 0.1, 0.02)], sides=5, steps=1, mat="timber")
        natural(oars, 4, shade=0.2)
        oars.build()
    pennant(root, 0.4, 8.6, 1.4, 0.5)


def catamaran():
    root = empty("Catamaran")
    p = Part("Hull", root)
    for s in (-1, 1):
        first = len(p.verts)
        Hull([(-6.2, 0.06, 0.9, 1.75), (-5.0, 0.42, 0.0, 1.15), (-2.0, 0.6, -0.5, 0.95), (2.0, 0.6, -0.5, 0.95),
              (5.0, 0.42, 0.0, 1.2), (6.4, 0.06, 1.1, 2.1)], 0.08).build(p, "paint")
        for i in range(first, len(p.verts)):
            p.verts[i] = p.verts[i] + Vector((s * 2.3, 0, 0))
        for k in range(4):  # rzeźbiony dziób
            knob(p, s * 2.3, 6.45 + 0.1 * k, 2.15 + 0.2 * k, 0.2 - k * 0.03, "timber")
        for y in (-5.2, 5.4):  # wieniec z kwiatów i liści
            p.tube([(s * 2.3 + 0.5 * cos(k * pi / 5), y, 1.1 + 0.42 * sin(k * pi / 5), 0.07, 0.07) for k in range(11)], sides=5, steps=1, mat="cloth" if y > 0 else "gold")
    y = -3.6
    rng = random.Random(3)
    while y < 3.5:
        w = rng.uniform(0.32, 0.42)
        half = 2.75 + rng.uniform(-0.08, 0.08)
        box(p, -half, half, y, y + w, 1.12, 1.2, "plank")
        y += w + 0.03
    for y in (-3.2, 0, 3.2):
        beam(p, (-2.9, y, 1.03), (2.9, y, 1.03), 0.12)
        for s in (-1, 1):
            p.tube([(s * 2.3, y - 0.12 + 0.05 * k, 1.03, 0.19, 0.19) for k in range(0, 6, 5)], sides=7, steps=1, mat="rope")
    # Daszek z liści
    for s in (-1, 1):
        for y in (-3.3, -1.5):
            beam(p, (s * 1.2, y, 1.2), (s * 1.2, y, 2.7), 0.06)
        q = [(s * 1.6, -3.7, 2.55), (s * 1.6, -1.1, 2.55), (0, -1.1, 3.4), (0, -3.7, 3.4)]
        quad(p, q if s > 0 else q[::-1], "thatch", both=True)
    # Żagiel w kształcie szczypiec kraba
    mast(p, 0.9, 1.1, 6.6, 0.13)
    foot, left, right = Vector((0, 2.6, 1.5)), Vector((-0.2, -3.9, 6.4)), Vector((0.2, 1.6, 9.2))
    ribs = []
    for j in range(8):
        t = j / 7
        a = foot.lerp(left, t) + Vector((0, -0.5 * sin(pi * t), -0.7 * sin(pi * t)))
        b = foot.lerp(right, t) + Vector((0, 0.9 * sin(pi * t), 0))
        row = []
        for i in range(7):
            s = i / 6
            v = a.lerp(b, s)
            v.x += 0.75 * sin(pi * s) * sin(pi * min(t * 0.75, 1))
            v += (foot - v) * 0.2 * sin(pi * s) * t ** 4  # wycięty górny brzeg
            row.append(v)
        ribs.append(row)
    for j in range(7):
        for i in range(6):
            quad(p, [ribs[j][i], ribs[j][i + 1], ribs[j + 1][i + 1], ribs[j + 1][i]], "cloth" if j in (2, 5) else "canvas",
                 [(i / 3, j / 3), ((i + 1) / 3, j / 3), ((i + 1) / 3, (j + 1) / 3), (i / 3, (j + 1) / 3)], both=True)
    for k in (0, 6):
        p.tube([(*row[k], 0.06, 0.06) for row in ribs], sides=5, steps=1, mat="timber")
    for a in ((2.3, -4.6, 1.2), (-2.3, -4.6, 1.2)):
        beam(p, a, (0, 0.9, 6.5), 0.02, "rope", sides=3)
    # Bęben i kosze z owocami
    p.tube([(1.7, 2.2, 1.2, 0.34, 0.34), (1.7, 2.2, 1.6, 0.28, 0.28), (1.7, 2.2, 1.95, 0.38, 0.38)], sides=9, steps=2, mat="timber")
    p.tube([(1.7, 2.2, 1.95, 0.38, 0.38), (1.7, 2.2, 2.0, 0.37, 0.37)], sides=9, steps=1, mat="canvas")
    for x, y in ((-1.8, -2.3), (-1.9, 2.3)):
        p.tube([(x, y, 1.2, 0.26, 0.26), (x, y, 1.55, 0.38, 0.38)], sides=8, steps=1, mat="rope")
        for k in range(5):
            knob(p, x + 0.18 * cos(k * 1.26), y + 0.18 * sin(k * 1.26), 1.6, 0.15, "gold" if k % 2 else "paint")
    for s in (-1, 1):  # wiosła sterowe
        p.tube([(s * 2.3, -4.6, 1.8, 0.04, 0.04), (s * 2.35, -5.6, 0.3, 0.05, 0.05), (s * 2.38, -6.0, -0.4, 0.16, 0.03)], sides=6, steps=1, mat="timber")
    finish(p, seed=15)
    walk = Solid(root)
    for s in (-1, 1):
        walk.sides(Hull([(-6.2, 0.06, 0.9, 1.0), (-2.0, 0.6, -0.5, 0.95), (2.0, 0.6, -0.5, 0.95), (6.4, 0.06, 1.1, 1.0)]), s * 2.3)
    walk.box(-2.75, 2.75, -3.6, 3.6, 0.95, 1.2)
    walk.mast(0.9, 1.2, 0.16)
    walk.box(1.35, 2.05, 1.85, 2.55, 1.2, 1.95)
    walk.p.build()
    pennant(root, 0.9, 6.5, 1.2, 0.3, "cloth")


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for build in (pirateship, merchantship, fishingship, drakkar, catamaran):
        if not wanted or build.__name__ in wanted:
            start(SLOTS)
            build()
            export(MODELS / f"{build.__name__}.glb")
