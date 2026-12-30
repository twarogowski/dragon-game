"""Buduje balony, domy i sprzęty powietrznego miasta; pełna lista jest w BUILDERS na końcu pliku.

Użycie: blender --background --factory-startup --python tools/models/generate_sky.py [-- nazwa ...]

Platformy, schody i mosty składa gra (scripts/sky/). Przód domu to +Y Blendera, czyli -Z w Godocie.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from generate_village import SLOTS, box, hull, make, roof  # noqa: E402
from mesh_parts import Part, empty, export, start  # noqa: E402

ALL_SLOTS = [*SLOTS, "gold"]
MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
R = 13.0  # promień wielkiego balonu
# Zarys czaszy od wylotu do szczytu: wysokość i promień względem R.
SHELL = [(-1.42, 0.17), (-1.3, 0.24), (-1.05, 0.45), (-0.75, 0.68), (-0.4, 0.89), (0.0, 1.0), (0.32, 0.97),
         (0.6, 0.83), (0.8, 0.63), (0.93, 0.38), (0.985, 0.16), (1.0, 0.02)]


def pole(p, a, b, r=0.08, mat="wood", sides=6):
    p.tube([(*a, r, r), (*b, r * 0.9, r * 0.9)], sides=sides, steps=1, mat=mat, around=1)


def pane(p, x, y, z, w, h, out=(0, 1)):
    """Świecące okno w ramie; out to kierunek na zewnątrz ściany."""
    ox, oy = out
    sx, sy = abs(oy), abs(ox)
    for grow, deep, mat in ((0.12, 0.05, "wood"), (0.0, 0.08, "flame")):
        half = w / 2 + grow
        low = (x - half * sx - deep * abs(ox), y - half * sy - deep * abs(oy), z - grow)
        high = (x + half * sx + deep * abs(ox), y + half * sy + deep * abs(oy), z + h + grow)
        box(p, low, high, mat)
    bar = 0.03
    box(p, (x - bar * sx - 0.1 * abs(ox), y - bar * sy - 0.1 * abs(oy), z), (x + bar * sx + 0.1 * abs(ox), y + bar * sy + 0.1 * abs(oy), z + h), "wood")


def door(p, x, y, z, w=1.0, h=2.0):
    box(p, (x - w / 2 - 0.12, y - 0.06, z), (x + w / 2 + 0.12, y + 0.07, z + h + 0.12), "wood")
    box(p, (x - w / 2, y - 0.05, z), (x + w / 2, y + 0.12, z + h), "paint")
    p.ball((x + w * 0.32, y + 0.16, z + h * 0.48), 0.06, "gold")


def chimney(p, x, y, low, high):
    p.tube([(x, y, low, 0.17, 0.17), (x, y, high, 0.15, 0.15)], sides=8, steps=1, mat="iron", around=1)
    p.tube([(x, y, high + 0.12, 0.3, 0.3), (x, y, high + 0.32, 0.03, 0.03)], sides=8, steps=1, mat="iron", around=1)


def lamp(p, x, y, z):
    p.ball((x, y, z), 0.14, "flame")
    p.cone((x, y, z + 0.08), (x, y, z + 0.3), 0.17, "iron")


# --- balon ----------------------------------------------------------------------
def skyballoon():
    """Czasza z pasów płótna w sieci lin i osobny palnik pod wylotem. Środek modelu to środek czaszy."""
    start(["cloth", "bone", "wood", "iron", "flame", "gold"])
    root = empty("Root")
    shell, gores = Part("Shell", root), 16
    sides = gores * 3
    for z, r in SHELL:
        for k in range(sides):
            a = 2 * pi * k / sides
            puff = 1.0 if k % 3 == 0 else 1.035  # każdy pas lekko się wybrzusza
            shell.verts.append(Vector((R * r * puff * sin(a), R * r * puff * cos(a), R * z)))
    for i in range(len(SHELL) - 1):
        for k in range(sides):
            n, gore = (k + 1) % sides, k // 3
            mat = "gold" if i == 3 else ("cloth" if gore % 2 == 0 else "bone")
            ids = [i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k]
            uv = [(k * 0.8, i * 1.6), ((k + 1) * 0.8, i * 1.6), ((k + 1) * 0.8, (i + 1) * 1.6), (k * 0.8, (i + 1) * 1.6)]
            shell.face(ids[::-1], uv[::-1], mat)
            if i < 2:  # widać też wnętrze wylotu
                shell.face(ids, uv, mat)
    shell.shades = []
    for v in shell.verts:
        light = 0.72 + 0.28 * min(max((v.z / R + 1.2) / 1.7, 0), 1)
        shell.shades.append((light, light, light, 1.0))
    shell.build()
    net = Part("Net", root)
    for k in range(gores // 2):
        a = 2 * pi * k / (gores // 2)
        way = [(R * r * 1.012 * sin(a), R * r * 1.012 * cos(a), R * z, 0.09, 0.09) for z, r in SHELL[4:-1]]
        net.tube(way, sides=4, steps=1, mat="wood", around=1)
    for z, r in ((-0.4, 0.89), (0.32, 0.97)):
        loop = [(R * r * 1.045 * sin(2 * pi * k / 24), R * r * 1.045 * cos(2 * pi * k / 24), R * z, 0.13, 0.13) for k in range(25)]
        net.tube(loop, sides=4, steps=1, mat="wood", around=1)
    net.build()
    burner = Part("Burner", root)
    low = R * -1.62
    for r, z in ((2.3, low), (1.5, low - 0.8)):
        burner.tube([(r * sin(2 * pi * k / 12), r * cos(2 * pi * k / 12), z, 0.12, 0.12) for k in range(13)], sides=5, steps=1, mat="iron", around=1)
    for k in range(6):
        a = 2 * pi * k / 6
        x, y = sin(a), cos(a)
        pole(burner, (2.3 * x, 2.3 * y, low), (1.5 * x, 1.5 * y, low - 0.8), 0.07, "iron")
        pole(burner, (2.3 * x, 2.3 * y, low), (R * 0.19 * x, R * 0.19 * y, R * -1.38), 0.06)
    burner.tube([(0, 0, low - 1.5, 0.9, 0.9), (0, 0, low - 0.9, 1.25, 1.25), (0, 0, low - 0.5, 0.95, 0.95)], sides=12, steps=2, mat="iron", around=2)
    burner.build()
    export(MODELS / "skyballoon.glb")


# --- domy -----------------------------------------------------------------------
def skyboathouse(p):
    """Chata pod kadłubem odwróconej łodzi."""
    box(p, (-2.1, -2.4, 0), (2.1, 2.3, 2.5), "plank")
    for x in (-2.1, 2.1):
        for y in (-2.4, 0, 2.3):
            pole(p, (x, y, 0), (x, y, 2.6), 0.13)
    base = len(p.verts)
    hull(p, 3.7, 2.75, 2.5, 0.7, "plank")
    for v in p.verts[base:]:  # kadłub do góry dnem
        v.z = 4.95 - v.z
    for i in range(base, len(p.verts)):
        p.verts[i].x *= -1
    p.tube([(0, -3.75, 3.5, 0.1, 0.16), (0, -2.2, 4.48, 0.1, 0.16), (0, 0, 4.95, 0.1, 0.16), (0, 2.2, 4.48, 0.1, 0.16), (0, 3.75, 3.5, 0.1, 0.16)],
           sides=6, steps=3, mat="wood", around=1)  # stępka
    door(p, -0.7, 2.32, 0.05)
    pane(p, 1.05, 2.32, 1.0, 0.9, 0.9)
    for y in (-1.2, 1.0):
        pane(p, 2.12, y, 1.0, 0.9, 0.9, (1, 0))
        pane(p, -2.12, y, 1.0, 0.9, 0.9, (-1, 0))
    chimney(p, 1.2, -1.3, 3.4, 5.9)
    box(p, (0.5, 2.35, 0.6), (1.6, 2.7, 0.85), "wood")  # skrzynka z kwiatami
    for k in range(4):
        p.ball((0.65 + 0.27 * k, 2.52, 0.95), 0.15, ("leaf", "paint")[k % 2])
    lamp(p, -1.5, 2.6, 2.1)


def skytallhouse(p):
    """Wąski piętrowy dom z balkonem, krzywym dachem i chorągiewką."""
    box(p, (-1.7, -1.8, 0), (1.7, 1.7, 2.9), "plank")
    box(p, (-2.05, -2.1, 2.9), (2.05, 1.7, 5.7), "plank")
    for x in (-2.05, 2.05):
        for y in (-2.1, 1.7):
            pole(p, (x, y, 2.75), (x, y, 5.8), 0.12)
            pole(p, (x * 0.83, y * 0.88, 0), (x, y, 2.9), 0.12)
    box(p, (-2.2, -2.25, 2.78), (2.2, 2.95, 2.96), "wood")
    for k in range(8):
        pole(p, (-2.1 + 0.6 * k, 2.9, 2.95), (-2.1 + 0.6 * k, 2.9, 3.85), 0.045)
    for x in (-2.1, 2.1):
        pole(p, (x, 1.7, 3.85), (x, 2.9, 3.85), 0.05)
        pole(p, (x * 0.8, 1.7, 1.7), (x, 2.8, 2.8), 0.08)
    pole(p, (-2.15, 2.9, 3.85), (2.15, 2.9, 3.85), 0.06)
    roof(p, 2.65, 4.9, 5.55, 8.3, "cloth", bulge=-0.35)
    base = len(p.verts)  # szczyty pod dachem
    p.verts += [Vector(v) for v in ((-2.05, 1.7, 5.7), (2.05, 1.7, 5.7), (0, 1.7, 7.9), (-2.05, -2.1, 5.7), (2.05, -2.1, 5.7), (0, -2.1, 7.9))]
    p.face([base + 1, base, base + 2], [(1, 0), (0, 0), (0.5, 0.6)], "plank")
    p.face([base + 3, base + 4, base + 5], [(0, 0), (1, 0), (0.5, 0.6)], "plank")
    door(p, 0.5, 1.72, 0.05)
    pane(p, -0.8, 1.72, 1.1, 0.7, 0.9)
    door(p, -0.9, 1.72, 2.98, 0.9, 1.9)
    pane(p, 0.8, 1.72, 3.7, 1.0, 1.1)
    pane(p, 2.07, -0.3, 3.7, 1.0, 1.0, (1, 0))
    pane(p, -2.07, -0.3, 3.7, 1.0, 1.0, (-1, 0))
    pane(p, 0, 1.72, 6.1, 0.6, 0.6)
    chimney(p, -1.1, -1.2, 6.3, 8.6)
    pole(p, (0, 2.3, 8.3), (0, 2.3, 9.9), 0.05)
    flag(p, (0, 2.3, 9.8), 1.5, 0.7)
    lamp(p, 1.35, 2.05, 2.25)


def flag(p, at, long, tall, mat="cloth"):
    """Powiewająca chorągiewka, widoczna z obu stron."""
    base, (x, y, z) = len(p.verts), at
    for k in range(5):
        t = k / 4
        p.verts.append(Vector((x + long * t, y + 0.16 * sin(5 * t), z - 0.05 * t)))
        p.verts.append(Vector((x + long * t, y + 0.16 * sin(5 * t + 0.5), z - tall * (1 - 0.75 * t))))
    for k in range(4):
        a = base + 2 * k
        uv = [(k / 4, 1), (k / 4, 0), ((k + 1) / 4, 0), ((k + 1) / 4, 1)]
        p.face([a, a + 1, a + 3, a + 2], uv, mat)
        p.face([a + 2, a + 3, a + 1, a], uv[::-1], mat)


def skyhanging(p):
    """Domek podwieszony pod platformą; górę modelu przykrywają deski."""
    box(p, (-1.9, -1.9, -4.2), (1.9, 1.9, -1.6), "plank")
    box(p, (-2.2, -2.2, -4.4), (2.2, 2.9, -4.2), "wood")
    roof(p, 2.6, 5.0, -1.9, -0.7, "cloth", bulge=-0.1)
    for x in (-1.9, 1.9):
        for y in (-1.9, 1.9):
            pole(p, (x, y, -4.3), (x * 1.15, y * 1.15, 0.0), 0.11)
    for x, y in ((0, 1.0), (1.0, 0), (-1.0, 0), (0, -1.0)):
        pane(p, 1.92 * x, 1.92 * y, -3.3, 1.2, 1.0, (x, y))
    lamp(p, 0, 2.7, -4.6)
    p.tube([(0, 0, -4.4, 1.6, 1.6), (0, 0, -5.4, 0.7, 0.7), (0, 0, -5.9, 0.05, 0.05)], sides=8, steps=2, mat="wood", around=2)


def skymayor(p):
    """Dom burmistrza: szeroki parter, wieżyczka z zegarem i dwa śmigła na dachu."""
    box(p, (-3.8, -2.8, 0), (3.8, 2.6, 3.4), "plank")
    for x in (-3.8, -1.3, 1.3, 3.8):
        for y in (-2.8, 2.6):
            pole(p, (x, y, 0), (x, y, 3.5), 0.15)
    base = len(p.verts)
    roof(p, 3.6, 8.8, 3.3, 5.6, "cloth", bulge=0.25)
    for v in p.verts[base:]:  # kalenica w poprzek
        v.x, v.y = v.y, -v.x
    box(p, (-1.5, 0.4, 3.3), (1.5, 3.3, 8.2), "plank")
    for x in (-1.5, 1.5):
        for y in (0.4, 3.3):
            pole(p, (x, y, 3.2 if y < 1 else 0), (x, y, 8.3), 0.14)
    p.tube([(0, 1.85, 8.1, 2.5, 2.5), (0, 1.85, 8.4, 2.2, 2.2), (0, 1.85, 9.8, 0.9, 0.9), (0, 1.85, 11.2, 0.12, 0.12)], sides=8, steps=2, mat="cloth", around=4)
    p.ball((0, 1.85, 11.3), 0.25, "gold")
    p.tube([(0, 3.25, 6.9, 0.95, 0.95), (0, 3.42, 6.9, 0.95, 0.95)], sides=20, steps=1, mat="gold", around=1)
    p.tube([(0, 3.3, 6.9, 0.8, 0.8), (0, 3.46, 6.9, 0.8, 0.8)], sides=20, steps=1, mat="bone", around=1)
    pole(p, (0, 3.5, 6.9), (0, 3.5, 7.5), 0.05, "dark")
    pole(p, (0, 3.5, 6.9), (0.38, 3.5, 6.75), 0.05, "dark")
    door(p, 0, 3.32, 0.05, 1.5, 2.4)
    pane(p, 0, 3.32, 4.1, 1.2, 1.2)
    for x in (-2.6, 2.6):
        pane(p, x, 2.62, 1.1, 1.2, 1.3)
        pole(p, (x, 3.4, 5.2), (x, 3.4, 6.2), 0.08)
        for k in range(4):  # śmigło
            a = pi / 4 + k * pi / 2
            p.tube([(x, 3.45, 6.2, 0.05, 0.03), (x + 0.5 * cos(a), 3.48, 6.2 + 0.5 * sin(a), 0.16, 0.03), (x + 0.95 * cos(a), 3.45, 6.2 + 0.95 * sin(a), 0.08, 0.02)],
                   sides=6, steps=2, mat="gold")
    for y in (-1.2, 1.0):
        pane(p, 3.82, y, 1.1, 1.1, 1.2, (1, 0))
        pane(p, -3.82, y, 1.1, 1.1, 1.2, (-1, 0))
    for x in (-1.35, 1.35):
        lamp(p, x, 3.7, 2.5)
    chimney(p, 2.6, -1.6, 4.3, 6.7)


def skymill(p):
    """Wieża wiatrowa; śmigło to osobny model."""
    for k in range(4):
        a = pi / 4 + k * pi / 2
        pole(p, (1.9 * cos(a), 1.9 * sin(a), 0), (0.8 * cos(a), 0.8 * sin(a), 8.0), 0.16)
        b = a + pi / 2
        for low, high in ((0.3, 3.4), (3.4, 6.2)):
            u, v = 1.9 - 1.1 * low / 8, 1.9 - 1.1 * high / 8
            pole(p, (u * cos(a), u * sin(a), low), (v * cos(b), v * sin(b), high), 0.08)
        u = 1.9 - 1.1 * 3.4 / 8
        pole(p, (u * cos(a), u * sin(a), 3.4), (u * cos(b), u * sin(b), 3.4), 0.1)
    box(p, (-1.1, -1.2, 7.9), (1.1, 1.0, 9.4), "plank")
    roof(p, 1.5, 2.9, 9.3, 10.5, "cloth", bulge=0.1)
    pole(p, (0, 0.9, 8.7), (0, 1.7, 8.7), 0.16, "iron")


def skyblades(p):
    """Śmigło wieży, środek w osi obrotu."""
    p.ball((0, 0, 0), 0.3, "gold")
    for k in range(6):
        a = 2 * pi * k / 6
        x, z = cos(a), sin(a)
        pole(p, (0, 0, 0), (3.6 * x, 0, 3.6 * z), 0.06)
        base = len(p.verts)
        p.verts += [Vector(v) for v in ((0.8 * x, 0, 0.8 * z), (3.5 * x, 0, 3.5 * z), (3.5 * x - 1.1 * z, -0.35, 3.5 * z + 1.1 * x), (0.8 * x - 0.5 * z, -0.2, 0.8 * z + 0.5 * x))]
        uv = [(0, 0), (1, 0), (1, 0.4), (0, 0.4)]
        mat = "cloth" if k % 2 else "bone"
        p.face([base, base + 1, base + 2, base + 3], uv, mat)
        p.face([base + 3, base + 2, base + 1, base], uv[::-1], mat)


# --- sprzęty --------------------------------------------------------------------
def skyfountain(p):
    """Wielka kadź na deszczówkę z lejkiem i miedzianą rurą."""
    p.tube([(0, 0, 0, 1.7, 1.7), (0, 0, 0.45, 1.85, 1.85), (0, 0, 0.9, 1.75, 1.75)], sides=16, steps=1, mat="plank", around=6)
    for z in (0.2, 0.7):
        p.tube([(0, 0, z, 1.86, 1.86), (0, 0, z + 0.1, 1.86, 1.86)], sides=16, steps=1, mat="iron", around=4)
    p.tube([(0, 0, 0.8, 1.6, 1.6), (0, 0, 0.93, 1.6, 1.6)], sides=16, steps=1, mat="water", around=2)
    pole(p, (0, 0, 0.5), (0, 0, 2.9), 0.16, "gold", 8)
    p.tube([(0, 0, 2.6, 0.2, 0.2), (0, 0, 2.9, 0.7, 0.7), (0, 0, 3.3, 1.2, 1.2), (0, 0, 3.32, 1.1, 1.1), (0, 0, 2.95, 0.55, 0.55)], sides=14, steps=1, mat="gold", around=3)
    for k in range(3):
        a = 2 * pi * k / 3
        x, y = cos(a), sin(a)
        p.tube([(0, 0, 2.0, 0.07, 0.07), (0.6 * x, 0.6 * y, 2.15, 0.07, 0.07), (0.9 * x, 0.9 * y, 1.8, 0.07, 0.07)], sides=6, steps=2, mat="gold")
        p.tube([(0.9 * x, 0.9 * y, 1.8, 0.05, 0.05), (1.0 * x, 1.0 * y, 1.4, 0.06, 0.06), (1.02 * x, 1.02 * y, 0.9, 0.1, 0.1)], sides=6, steps=1, mat="water")


def skygarden(p):
    """Skrzynia z warzywami."""
    rng = random.Random("skygarden")
    box(p, (-1.3, -0.6, 0), (1.3, 0.6, 0.55), "plank")
    box(p, (-1.2, -0.5, 0.5), (1.2, 0.5, 0.6), "dark")
    for x in (-1.3, 1.3):
        pole(p, (x, -0.6, 0), (x, -0.6, 1.5), 0.05)
    for k in range(10):
        x, y, r = -1.0 + 0.5 * (k % 5), -0.25 + 0.5 * (k // 5), rng.uniform(0.17, 0.3)
        p.tube([(x, y, 0.55, r * 0.5, r * 0.5), (x, y, 0.6 + r * 0.6, r, r), (x, y, 0.6 + r * 1.4, r * 0.3, r * 0.3)], sides=6, steps=2, mat="leaf")
        if k % 3 == 0:
            p.cone((x + 0.1, y + 0.15, 0.6 + r), (x + 0.12, y + 0.2, 0.85 + r), 0.09, "paint")


def skycrates(p):
    """Skrzynie, beczka i zwinięta lina."""
    for x, y, z, s in ((-0.7, 0, 0, 1.0), (0.45, 0.1, 0, 0.8), (-0.6, 0.05, 1.0, 0.7)):
        box(p, (x - s / 2, y - s / 2, z), (x + s / 2, y + s / 2, z + s), "plank")
        for a in (-1, 1):
            box(p, (x - s / 2 - 0.03, y + a * s / 2 - 0.06, z), (x + s / 2 + 0.03, y + a * s / 2 + 0.06, z + 0.1), "wood")
            box(p, (x - s / 2 - 0.03, y + a * s / 2 - 0.06, z + s - 0.1), (x + s / 2 + 0.03, y + a * s / 2 + 0.06, z + s + 0.02), "wood")
    p.tube([(1.35, 0, 0, 0.32, 0.32), (1.35, 0, 0.45, 0.4, 0.4), (1.35, 0, 0.95, 0.32, 0.32)], sides=10, steps=2, mat="plank", around=3)
    for z in (0.18, 0.72):
        p.tube([(1.35, 0, z, 0.385, 0.385), (1.35, 0, z + 0.08, 0.385, 0.385)], sides=10, steps=1, mat="iron")
    for k in range(3):
        p.tube([(0.5 + 0.36 * sin(2 * pi * i / 10), 0.95 + 0.36 * cos(2 * pi * i / 10), 0.07 + 0.12 * k, 0.07, 0.07) for i in range(11)], sides=5, steps=1, mat="thatch")


def skycrane(p):
    """Żuraw z kołem i skrzynią na linie."""
    box(p, (-0.8, -0.8, 0), (0.8, 0.8, 0.3), "wood")
    pole(p, (0, 0, 0.2), (0, 0, 4.6), 0.2, sides=8)
    pole(p, (0, -1.4, 4.0), (0, 4.4, 5.4), 0.15)
    pole(p, (0, 0, 2.6), (0, 2.2, 4.8), 0.1)
    p.tube([(-0.35, 0, 1.3, 0.6, 0.6), (-0.2, 0, 1.3, 0.6, 0.6)], sides=12, steps=1, mat="plank", around=2)
    pole(p, (0, 4.3, 5.35), (0, 4.3, 2.1), 0.04)
    pole(p, (0, 4.3, 5.35), (0, -1.3, 4.15), 0.03)
    box(p, (-0.5, 3.8, 1.2), (0.5, 4.8, 2.1), "plank")
    box(p, (-0.4, -1.8, 3.4), (0.4, -1.1, 4.0), "stone")


def skytelescope(p):
    """Luneta na trójnogu."""
    for k in range(3):
        a = 2 * pi * k / 3 + 0.5
        pole(p, (0.6 * cos(a), 0.6 * sin(a), 0), (0, 0, 1.35), 0.05)
    p.tube([(0, -0.75, 1.15, 0.09, 0.09), (0, -0.1, 1.4, 0.11, 0.11), (0, 0.4, 1.6, 0.14, 0.14), (0, 1.0, 1.84, 0.17, 0.17)], sides=10, steps=1, mat="gold", around=1)
    p.tube([(0, 0.95, 1.82, 0.19, 0.19), (0, 1.06, 1.86, 0.19, 0.19)], sides=10, steps=1, mat="wood", around=1)


def skybench(p):
    box(p, (-1.1, -0.25, 0.42), (1.1, 0.25, 0.52), "plank")
    box(p, (-1.1, -0.32, 0.75), (1.1, -0.24, 1.1), "plank")
    for x in (-0.9, 0.9):
        box(p, (x - 0.06, -0.3, 0), (x + 0.06, 0.22, 0.43), "wood")
        box(p, (x - 0.05, -0.34, 0.4), (x + 0.05, -0.26, 1.1), "wood")


def skyflagpole(p):
    pole(p, (0, 0, 0), (0, 0, 5.6), 0.08)
    p.ball((0, 0, 5.65), 0.13, "gold")
    flag(p, (0, 0, 5.45), 2.2, 1.1)


# --- do noszenia: środek w środku głowy, jak w generate_shop.py -------------------
def goggles(p, y, z, lift=0.0):
    for s in (-1, 1):
        p.tube([(0.062 * s, y, z, 0.056, 0.05), (0.064 * s, y + 0.035, z + lift, 0.052, 0.046)], sides=10, steps=1, mat="gold", around=1)
        p.tube([(0.063 * s, y + 0.03, z + lift, 0.04, 0.035), (0.064 * s, y + 0.042, z + lift, 0.038, 0.033)], sides=10, steps=1, mat="water", around=1)
    p.tube([(-0.012, y + 0.02, z, 0.012, 0.012), (0.012, y + 0.02, z, 0.012, 0.012)], sides=5, steps=1, mat="gold")


def hat_captain(p):
    """Czapka kapitana: otok ze złotą taśmą, szerokie denko, daszek i odznaka."""
    p.tube([(0, 0, 0.2, 0.182, 0.19), (0, 0, 0.3, 0.184, 0.192), (0, 0, 0.36, 0.225, 0.232), (0, 0.0, 0.39, 0.222, 0.228), (0, 0, 0.415, 0.015, 0.015)],
           sides=16, steps=1, mat="paint", around=1)
    p.tube([(0, 0, 0.215, 0.187, 0.195), (0, 0, 0.26, 0.187, 0.195)], sides=16, steps=1, mat="gold", around=1)
    rim = len(p.verts)
    for k in range(9):  # daszek nad czołem
        a = -1.0 + 0.25 * k
        p.verts.append(Vector((0.184 * sin(a), 0.192 * cos(a), 0.22)))
        p.verts.append(Vector((0.21 * sin(a), 0.192 * cos(a) + 0.11 * cos(a * 1.4), 0.185)))
    for k in range(8):
        i = rim + 2 * k
        uv = [(0, 0), (0, 1), (1, 1), (1, 0)]
        p.face([i, i + 1, i + 3, i + 2], uv, "dark")
        p.face([i + 2, i + 3, i + 1, i], uv, "dark")
    p.ball((0, 0.2, 0.305), 0.035, "gold")


def hat_pilot(p):
    """Skórzana pilotka z klapkami na uszy i goglami na czole."""
    p.tube([(0, -0.012, 0.2, 0.17, 0.18), (0, -0.012, 0.28, 0.172, 0.184), (0, -0.01, 0.37, 0.13, 0.142), (0, -0.01, 0.415, 0.012, 0.012)],
           sides=16, steps=3, mat="wood", around=1)
    for s in (-1, 1):
        p.tube([(0.15 * s, -0.01, 0.24, 0.03, 0.09), (0.155 * s, 0.0, 0.14, 0.022, 0.075), (0.14 * s, 0.02, 0.05, 0.016, 0.035)], sides=8, steps=2, mat="wood", around=1)
    p.tube([(0.176 * sin(2 * pi * k / 16), -0.012 + 0.188 * cos(2 * pi * k / 16), 0.29, 0.012, 0.018) for k in range(17)], sides=5, steps=1, mat="dark")
    goggles(p, 0.158, 0.3, 0.012)


def gear(name, build):
    start(ALL_SLOTS)
    part = Part("".join(word.capitalize() for word in name.split("_")), empty("Root"))
    build(part)
    part.build()
    export(MODELS / f"{name}.glb")


BUILDERS = [skyballoon, skyboathouse, skytallhouse, skyhanging, skymayor, skymill, skyblades, skyfountain, skygarden,
            skycrates, skycrane, skytelescope, skybench, skyflagpole, hat_pilot, hat_captain]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ not in only:
            continue
        if build is skyballoon:
            skyballoon()
        elif build in (hat_pilot, hat_captain, skyblades):
            gear(build.__name__, build)
        else:
            make(build.__name__, build, ALL_SLOTS)
