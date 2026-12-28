"""Buduje wejście i wyposażenie lochów; pełna lista jest w BUILDERS na końcu pliku.

Użycie: blender --background --factory-startup --python tools/models/generate_dungeon.py [-- nazwa ...]
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from generate_folk_village import ALL_SLOTS, slab  # noqa: E402
from generate_village import box, make, roof  # noqa: E402


def skull(p, at, r, eyes="dark"):
    """Czaszka zwrócona w stronę +Y."""
    x, y, z = at
    p.ball((x, y, z), r, "bone", squash=0.9)
    box(p, (x - 0.5 * r, y + 0.1 * r, z - 1.15 * r), (x + 0.5 * r, y + 0.85 * r, z - 0.5 * r), "bone")
    for s in (-1, 1):
        p.ball((x + 0.38 * r * s, y + 0.82 * r, z - 0.05 * r), 0.27 * r, eyes)
    p.cone((x, y + 0.95 * r, z - 0.28 * r), (x, y + 0.9 * r, z - 0.52 * r), 0.12 * r, "dark")


def bone(p, a, b, r):
    """Kość z główkami na obu końcach."""
    middle = [(q + w) / 2 for q, w in zip(a, b)]
    p.tube([(*a, r * 1.7, r * 1.7), (*[q + (w - q) * 0.15 for q, w in zip(a, b)], r, r), (*middle, r * 0.8, r * 0.8),
            (*[q + (w - q) * 0.85 for q, w in zip(a, b)], r, r), (*b, r * 1.7, r * 1.7)], sides=6, steps=1, mat="bone", around=1)


def cryptgate(p):
    """Wejście do krypty: mały grobowiec z kolumnami, czaszką i misami z niebieskim ogniem."""
    slab(p, (-3.6, -3.2, -1.2), (3.6, 3.4, 0.16), 0.05, "stone")
    slab(p, (-3.2, -3.0, 0.1), (3.2, 2.6, 0.32), 0.05, "stone")
    for s in (-1, 1):
        slab(p, (min(1.25 * s, 2.7 * s), -2.8, 0.25), (max(1.25 * s, 2.7 * s), 1.6, 3.5), 0.06, "stone")
        for z, r in ((0.3, 0.42), (3.05, 0.42)):
            slab(p, (2.05 * s - r, 2.05 - r, z), (2.05 * s + r, 2.05 + r, z + 0.32), 0.04, "stone")
        p.tube([(2.05 * s, 2.05, 0.6, 0.3, 0.3), (2.05 * s, 2.05, 1.6, 0.32, 0.32), (2.05 * s, 2.05, 3.1, 0.25, 0.25)], sides=12, steps=2, mat="stone", around=2)
        # misy z ogniem
        p.tube([(3.0 * s, 3.6, -0.5, 0.2, 0.2), (3.0 * s, 3.6, 0.8, 0.15, 0.15), (3.0 * s, 3.6, 1.05, 0.42, 0.42), (3.0 * s, 3.6, 1.2, 0.48, 0.48)], sides=10, steps=1, mat="stone", around=1)
        p.ball((3.0 * s, 3.6, 1.24), 0.36, "rune", squash=0.9)
        p.cone((3.0 * s, 3.6, 1.35), (3.0 * s + 0.05, 3.6, 2.0), 0.24, "rune")
    box(p, (-1.3, -2.8, 0.25), (1.3, -2.4, 3.5), "stone")
    box(p, (-1.3, -2.4, 0.3), (1.3, 0.9, 0.36), "dark")  # ciemność w środku
    box(p, (-1.28, 0.55, 0.3), (1.28, 0.6, 3.0), "dark")
    slab(p, (-3.1, -3.0, 3.36), (3.1, 2.75, 3.75), 0.0, "stone")
    roof(p, 3.3, 6.0, 3.7, 5.1, "stone", thick=0.25, steps=2)
    for y in (2.45, -2.9):  # trójkątny szczyt
        base = len(p.verts)
        box(p, (-2.9, y, 3.7), (2.9, y + 0.3, 5.05), "stone")
        for v in p.verts[base + 4 : base + 8]:
            v.x *= 0.04
    skull(p, (0, 2.75, 4.2), 0.42, "rune")
    for s in (-1, 1):  # skrzyżowane kości i pęknięte płyty
        bone(p, (-0.95 * s, 2.86, 3.45), (0.95 * s, 2.86, 3.85), 0.07)
        slab(p, (min(3.3 * s, 4.3 * s), 0.2, -0.6), (max(3.3 * s, 4.3 * s), 0.55, 1.15), 0.12, "stone")
    for k in range(4):  # bluszcz na ścianach
        x = (-2.72, 2.72, -2.6, 2.6)[k]
        for j in range(6):
            p.ball((x + 0.05 * (j % 2), 1.3 - 0.9 * (k // 2) - 0.12 * j, 3.3 - 0.42 * j), 0.24 - 0.02 * j, "leaf")


def cryptpillar(p):
    """Kamienny filar od podłogi do sklepienia."""
    slab(p, (-0.75, -0.75, -0.1), (0.75, 0.75, 0.5), 0.08, "stone")
    p.tube([(0, 0, 0.45, 0.55, 0.55), (0, 0, 0.75, 0.46, 0.46), (0, 0, 2.6, 0.48, 0.48), (0, 0, 4.5, 0.42, 0.42), (0, 0, 4.85, 0.6, 0.6)],
           sides=12, steps=2, mat="stone", around=3)
    for z in (1.5, 3.3):
        p.tube([(0, 0, z, 0.5, 0.5), (0, 0, z + 0.1, 0.54, 0.54), (0, 0, z + 0.2, 0.49, 0.49)], sides=12, steps=1, mat="stone", around=3)
    slab(p, (-0.62, -0.62, 4.8), (0.62, 0.62, 5.4), -0.18, "stone")
    slab(p, (-0.8, -0.8, 5.35), (0.8, 0.8, 6.6), 0.0, "stone")


def brokenpillar(p):
    """Złamany filar i leżący obok kawałek."""
    slab(p, (-0.75, -0.75, -0.1), (0.75, 0.75, 0.5), 0.08, "stone")
    p.tube([(0, 0, 0.45, 0.55, 0.55), (0, 0, 0.75, 0.46, 0.46), (0, 0, 1.5, 0.47, 0.47), (0.12, 0.05, 1.95, 0.3, 0.38), (0.2, 0.1, 2.15, 0.1, 0.12)],
           sides=10, steps=2, mat="stone", around=3)
    p.tube([(1.0, -0.9, 0.36, 0.3, 0.4), (1.5, -0.2, 0.38, 0.46, 0.44), (2.1, 0.6, 0.38, 0.44, 0.42), (2.3, 0.9, 0.36, 0.22, 0.2)], sides=10, steps=2, mat="stone", around=3)
    for x, y, r in ((0.9, 0.9, 0.2), (-0.95, 0.5, 0.16), (1.4, -1.2, 0.14)):
        p.ball((x, y, r * 0.6), r, "stone", squash=0.8)


def sarcophagus(p):
    """Kamienna trumna z uchyloną płytą i rzeźbionym rycerzem."""
    slab(p, (-0.95, -1.7, -0.1), (0.95, 1.7, 0.2), 0.04, "stone")
    slab(p, (-0.75, -1.5, 0.15), (0.75, 1.5, 0.95), -0.05, "stone")
    box(p, (-0.62, -1.36, 0.9), (0.62, 1.36, 1.02), "dark")
    base = len(p.verts)
    slab(p, (-0.86, -1.6, 1.0), (0.86, 1.6, 1.2), 0.08, "stone")
    p.tube([(0, -1.2, 1.24, 0.26, 0.12), (0, -0.2, 1.26, 0.3, 0.16), (0, 0.65, 1.28, 0.36, 0.18), (0, 0.85, 1.25, 0.14, 0.1)], sides=10, steps=2, mat="stone", around=1)
    p.ball((0, 1.1, 1.32), 0.2, "stone")
    p.tube([(0, -0.9, 1.4, 0.05, 0.03), (0, 0.45, 1.46, 0.05, 0.03)], sides=6, steps=1, mat="stone")
    p.tube([(-0.2, 0.3, 1.46, 0.04, 0.04), (0.2, 0.3, 1.46, 0.04, 0.04)], sides=6, steps=1, mat="stone")
    for v in p.verts[base:]:  # płyta jest przesunięta
        v.x, v.y = v.x * 0.985 - v.y * 0.17 + 0.16, v.y * 0.985 + v.x * 0.17


def bonepile(p):
    """Sterta kości z dwiema czaszkami."""
    rng = random.Random("bones")
    for k in range(15):
        a, far, z = rng.uniform(0, 2 * pi), rng.uniform(0, 0.5), 0.06 + 0.3 * rng.random() * (1 - k / 20)
        turn, long = rng.uniform(0, pi), rng.uniform(0.18, 0.34)
        x, y = far * cos(a), far * sin(a)
        bone(p, (x - long * cos(turn), y - long * sin(turn), z), (x + long * cos(turn), y + long * sin(turn), z + rng.uniform(-0.05, 0.1)), 0.03)
    skull(p, (0.1, 0.15, 0.42), 0.17)
    skull(p, (-0.45, 0.3, 0.16), 0.16)


def urns(p):
    """Gliniane urny, jedna przewrócona."""
    for x, y, tall in ((0, 0, 1.0), (0.62, 0.25, 0.72)):
        p.tube([(x, y, -0.02, 0.15 * tall, 0.15 * tall), (x, y, 0.3 * tall, 0.33 * tall, 0.33 * tall), (x, y, 0.62 * tall, 0.28 * tall, 0.28 * tall),
                (x, y, 0.82 * tall, 0.13 * tall, 0.13 * tall), (x, y, 0.95 * tall, 0.2 * tall, 0.2 * tall)], sides=12, steps=3, mat="paint", around=1)
        p.tube([(x, y, 0.9 * tall, 0.14 * tall, 0.14 * tall), (x, y, 0.965 * tall, 0.14 * tall, 0.14 * tall)], sides=10, steps=1, mat="dark")
    p.tube([(-0.35, 0.5, 0.2, 0.1, 0.1), (-0.55, 0.62, 0.21, 0.21, 0.21), (-0.75, 0.74, 0.2, 0.17, 0.17), (-0.88, 0.82, 0.18, 0.08, 0.08), (-0.96, 0.87, 0.18, 0.13, 0.13)],
           sides=10, steps=3, mat="paint", around=1)


def walltorch(p):
    """Żelazny uchwyt z pochodnią; ściana jest za plecami (y = 0), płomień dodaje gra."""
    box(p, (-0.09, -0.02, -0.25), (0.09, 0.05, 0.25), "iron")
    p.tube([(0, 0.0, -0.1, 0.03, 0.03), (0, 0.2, -0.16, 0.03, 0.03), (0, 0.32, -0.02, 0.03, 0.03)], sides=6, steps=3, mat="iron")
    p.tube([(0, 0.3, 0.02, 0.11, 0.11), (0, 0.33, 0.08, 0.11, 0.11)], sides=8, steps=1, mat="iron")
    p.tube([(0, 0.26, -0.25, 0.04, 0.04), (0, 0.33, 0.2, 0.06, 0.06), (0, 0.36, 0.42, 0.085, 0.085)], sides=7, steps=1, mat="wood", around=1)
    p.ball((0, 0.365, 0.44), 0.1, "flame")


def bonethrone(p):
    """Tron Kościanego Króla."""
    slab(p, (-2.4, -2.0, -0.1), (2.4, 2.2, 0.3), 0.1, "stone")
    slab(p, (-1.7, -1.6, 0.25), (1.7, 1.3, 0.6), 0.08, "stone")
    slab(p, (-0.95, -0.9, 0.55), (0.95, 0.7, 1.35), 0.04, "stone")
    slab(p, (-1.05, -1.2, 0.55), (1.05, -0.75, 3.9), 0.12, "stone")
    for s in (-1, 1):
        slab(p, (min(0.75 * s, 1.15 * s), -0.8, 1.2), (max(0.75 * s, 1.15 * s), 0.8, 1.85), 0.05, "stone")
        skull(p, (0.95 * s, 0.75, 2.05), 0.24, "rune")
        for k in range(4):  # wachlarz kości za oparciem
            a = 0.25 + 0.27 * k
            bone(p, (0.7 * s, -1.0, 2.6 + 0.2 * k), ((0.7 + 1.5 * sin(a)) * s, -1.05, 2.9 + 1.9 * cos(a)), 0.075)
    skull(p, (0, -0.72, 3.75), 0.42, "rune")


def blade(p, build):
    """Buduje miecz pionowo, a potem wkłada go w dłoń: układ przedramienia, ostrze do przodu."""
    import numpy as np
    from generate_rider import ELBOW, GRIP, place
    start_at = len(p.verts)
    build(GRIP[0], GRIP[2])
    elbow = place([(0, 0, -ELBOW)])[0]
    for v in p.verts[start_at:]:
        v.x, v.y, v.z = place(np.array([v[:]]))[0] - elbow


def sword(p):
    """Zwykły miecz na początek."""
    def build(x, z):
        p.tube([(x, -0.1, z, 0.014, 0.014), (x, 0.09, z, 0.015, 0.015)], sides=6, steps=1, mat="wood")
        p.ball((x, -0.12, z), 0.026, "gold")
        p.tube([(x, 0.095, z - 0.1, 0.012, 0.016), (x, 0.1, z, 0.017, 0.02), (x, 0.095, z + 0.1, 0.012, 0.016)], sides=6, steps=2, mat="gold")
        p.tube([(x, 0.1, z, 0.008, 0.032), (x, 0.5, z, 0.007, 0.03), (x, 0.74, z, 0.006, 0.024), (x, 0.86, z, 0.002, 0.003)], sides=8, steps=1, mat="iron", around=1)
    blade(p, build)


def knightsword(p):
    """Miecz rycerza: szeroka klinga ze zbroczem, wygięty jelec i czerwony kamień w głowicy."""
    def build(x, z):
        p.tube([(x, -0.12, z, 0.015, 0.015), (x, -0.02, z, 0.019, 0.019), (x, 0.09, z, 0.016, 0.016)], sides=7, steps=1, mat="paint", around=1)
        p.ball((x, -0.15, z), 0.036, "gold")
        p.ball((x + 0.022, -0.15, z), 0.02, "paint")
        p.ball((x - 0.022, -0.15, z), 0.02, "paint")
        p.tube([(x, 0.15, z - 0.17, 0.008, 0.01), (x, 0.11, z - 0.12, 0.014, 0.017), (x, 0.095, z, 0.022, 0.028), (x, 0.11, z + 0.12, 0.014, 0.017), (x, 0.15, z + 0.17, 0.008, 0.01)], sides=7, steps=2, mat="gold")
        p.tube([(x, 0.1, z, 0.01, 0.045), (x, 0.3, z, 0.008, 0.038), (x, 0.7, z, 0.007, 0.036), (x, 0.88, z, 0.005, 0.026), (x, 1.0, z, 0.002, 0.003)], sides=8, steps=1, mat="iron", around=1)
        for s in (-1, 1):
            p.tube([(x + 0.0075 * s, 0.13, z, 0.003, 0.009), (x + 0.006 * s, 0.7, z, 0.002, 0.005)], sides=5, steps=1, mat="dark")
    blade(p, build)


def runesword(p):
    """Runiczny miecz: ciemna klinga z zębami, w środku świeci błękitna runa."""
    def build(x, z):
        p.tube([(x, -0.13, z, 0.014, 0.014), (x, 0.09, z, 0.018, 0.018)], sides=7, steps=1, mat="dark", around=1)
        p.cone((x, -0.12, z), (x, -0.21, z), 0.028, "rune")
        for s in (-1, 1):
            p.tube([(x, 0.09, z, 0.02, 0.026), (x, 0.13, z + 0.1 * s, 0.015, 0.02), (x, 0.24, z + 0.17 * s, 0.003, 0.004)], sides=7, steps=2, mat="iron")
            for y in (0.36, 0.55):
                p.cone((x, y, z + 0.03 * s), (x, y + 0.1, z + 0.085 * s), 0.014, "iron")
        p.ball((x, 0.1, z), 0.034, "rune")
        p.tube([(x, 0.1, z, 0.009, 0.036), (x, 0.4, z, 0.008, 0.044), (x, 0.75, z, 0.008, 0.05), (x, 0.9, z, 0.005, 0.034), (x, 1.05, z, 0.002, 0.003)], sides=8, steps=1, mat="iron", around=1)
        for s in (-1, 1):
            p.tube([(x + 0.007 * s, 0.16, z, 0.004, 0.008), (x + 0.007 * s, 0.5, z, 0.004, 0.014), (x + 0.006 * s, 0.88, z, 0.002, 0.003)], sides=5, steps=1, mat="rune")
    blade(p, build)


def chest(p):
    """Skrzynia bez wieka, pełna monet; przodem do +Y."""
    slab(p, (-0.62, -0.4, 0.0), (0.62, 0.4, 0.56), -0.03, "plank")
    box(p, (-0.57, -0.35, 0.5), (0.57, 0.35, 0.565), "dark")
    for x in (-0.5, 0.5, 0.0):
        w = 0.05 if x else 0.09
        slab(p, (x - w, -0.44, -0.01), (x + w, 0.44, 0.565), -0.03, "iron")
    for z in (0.02, 0.46):
        slab(p, (-0.65, -0.43, z), (0.65, 0.43, z + 0.08), -0.004, "iron")
    rng = random.Random("coins")
    for k in range(26):  # monety
        x, y = rng.uniform(-0.46, 0.46), rng.uniform(-0.25, 0.25)
        z = 0.57 + 0.1 * (1 - (x / 0.55) ** 2) * (1 - (y / 0.35) ** 2)
        p.tube([(x, y, z, 0.055, 0.055), (x + rng.uniform(-0.01, 0.01), y + rng.uniform(-0.01, 0.01), z + 0.016, 0.055, 0.055)], sides=8, steps=1, mat="gold")


def chestlid(p):
    """Wieko skrzyni; zawias w punkcie zero, z tyłu."""
    for k in range(6):  # wypukłe deski
        a, b = pi * k / 6, pi * (k + 1) / 6
        base = len(p.verts)
        box(p, (-0.64, 0, 0), (0.64, 0.1, 0.1), "plank")
        ring = [(0.43 - 0.43 * cos(q), 0.02 + 0.3 * sin(q)) for q in (a, b)]
        inner = [(0.43 - 0.36 * cos(q), 0.02 + 0.23 * sin(q)) for q in (a, b)]
        for v in p.verts[base:]:
            pair = ring if v.z > 0.05 else inner
            v.y, v.z = pair[1 if v.y > 0.05 else 0]
    for x in (-0.5, 0.5, 0.0):
        p.tube([(x, 0.43 - 0.455 * cos(pi * k / 8), 0.02 + 0.325 * sin(pi * k / 8), 0.06, 0.014) for k in range(9)], sides=6, steps=1, mat="iron")
    slab(p, (-0.12, 0.84, -0.12), (0.12, 0.91, 0.14), 0.01, "gold")
    box(p, (-0.022, 0.9, -0.06), (0.022, 0.915, 0.05), "dark")


def leverbase(p):
    """Kamienny słupek dźwigni; ramię obraca się w punkcie (0, 0, 0.75)."""
    slab(p, (-0.42, -0.42, -0.05), (0.42, 0.42, 0.16), 0.05, "stone")
    slab(p, (-0.28, -0.32, 0.12), (0.28, 0.32, 0.86), 0.05, "stone")
    box(p, (-0.05, -0.29, 0.6), (0.05, 0.29, 0.9), "dark")
    for s in (-1, 1):
        p.tube([(0.2 * s, 0, 0.75, 0.1, 0.1), (0.3 * s, 0, 0.75, 0.1, 0.1)], sides=10, steps=1, mat="iron")


def leverarm(p):
    """Ramię dźwigni z kulą na końcu, pionowo od zera."""
    p.tube([(0, 0, -0.05, 0.032, 0.032), (0, 0, 0.72, 0.026, 0.026)], sides=7, steps=1, mat="iron", around=1)
    p.ball((0, 0, 0.78), 0.095, "paint")


def rivet(p, at, r):
    """Płaski nit wystający w stronę +Y."""
    x, y, z = at
    p.tube([(x, y - r, z, r, r), (x, y + 0.6 * r, z, 0.6 * r, 0.6 * r)], sides=6, steps=1, mat="iron")


def portcullis(p):
    """Żelazna krata na całe przejście."""
    for k in range(9):
        x = -2.0 + 0.5 * k
        p.tube([(x, 0, 0.12, 0.05, 0.05), (x, 0, 3.85, 0.05, 0.05)], sides=6, steps=1, mat="iron", around=1)
        p.cone((x, 0, 0.13), (x, 0, -0.04), 0.07, "iron")
    for z in (0.5, 1.35, 2.2, 3.05):
        box(p, (-2.2, -0.045, z - 0.06), (2.2, 0.045, z + 0.06), "iron")
        for k in range(0, 9, 2):
            rivet(p, (-2.0 + 0.5 * k, 0.06, z), 0.05)


def vaultdoor(p):
    """Okute wrota strażnika z czaszką, która ma dziurkę od klucza."""
    slab(p, (-2.2, -0.16, 0.0), (-0.02, 0.16, 3.85), 0.0, "plank")
    slab(p, (0.02, -0.16, 0.0), (2.2, 0.16, 3.85), 0.0, "plank")
    for s in (-1, 1):
        for low, high in ((0.25, 1.35), (2.35, 3.55)):
            slab(p, (min(0.4 * s, 1.9 * s), 0.12, low), (max(0.4 * s, 1.9 * s), 0.24, high), 0.05, "plank")
        for z in (0.12, 1.85, 3.7):
            box(p, (min(0.04 * s, 2.18 * s), 0.14, z - 0.08), (max(0.04 * s, 2.18 * s), 0.21, z + 0.08), "iron")
            for k in range(4):
                rivet(p, ((0.55 + 0.45 * k) * s, 0.22, z), 0.055)
    p.tube([(0, 0.1, 1.85, 0.72, 0.72), (0, 0.26, 1.85, 0.66, 0.66)], sides=18, steps=1, mat="iron")
    skull(p, (0, 0.28, 1.98), 0.46, "rune")
    p.ball((0, 0.68, 1.66), 0.075, "dark")


def spikeplate(p):
    """Płyta z otworami, z których wysuwają się kolce."""
    slab(p, (-1.08, -1.08, -0.05), (1.08, 1.08, 0.05), 0.04, "paint")
    for i in range(4):
        for j in range(4):
            x, y = -0.75 + 0.5 * i, -0.75 + 0.5 * j
            p.tube([(x, y, 0.0, 0.12, 0.12), (x, y, 0.056, 0.12, 0.12)], sides=8, steps=1, mat="dark")


def spikes(p):
    """Same kolce; gra wysuwa je z płyty."""
    for i in range(4):
        for j in range(4):
            x, y = -0.75 + 0.5 * i, -0.75 + 0.5 * j
            p.tube([(x, y, -0.05, 0.075, 0.075), (x, y, 0.45, 0.055, 0.055), (x, y, 0.95, 0.003, 0.003)], sides=6, steps=1, mat="iron", around=1)


def brazier(p):
    """Misa na ogień na trzech nogach."""
    for k in range(3):
        a = 2 * pi * k / 3 + 0.5
        p.tube([(0.5 * cos(a), 0.5 * sin(a), 0, 0.045, 0.045), (0.2 * cos(a), 0.2 * sin(a), 0.5, 0.04, 0.04), (0.42 * cos(a), 0.42 * sin(a), 0.95, 0.04, 0.04)], sides=6, steps=3, mat="iron")
    p.tube([(0, 0, 0.68, 0.1, 0.1), (0, 0, 0.78, 0.38, 0.38), (0, 0, 0.98, 0.52, 0.52), (0, 0, 1.03, 0.55, 0.55)], sides=14, steps=2, mat="iron", around=1)
    p.tube([(0, 0, 0.98, 0.47, 0.47), (0, 0, 1.04, 0.44, 0.44)], sides=12, steps=1, mat="dark")
    for k in range(7):
        a = 2.4 * k
        p.ball((0.27 * cos(a) * (k > 0), 0.27 * sin(a) * (k > 0), 1.05), 0.13, "stone", squash=0.7)


def runestand(p):
    """Kamień w środku komnaty, nad którym unoszą się znaki."""
    slab(p, (-0.8, -0.8, -0.05), (0.8, 0.8, 0.22), 0.08, "stone")
    p.tube([(0, 0, 0.18, 0.46, 0.46), (0, 0, 0.6, 0.34, 0.34), (0, 0, 1.0, 0.4, 0.4), (0, 0, 1.2, 0.56, 0.56)], sides=8, steps=2, mat="stone", around=2)
    p.tube([(0, 0, 1.16, 0.4, 0.4), (0, 0, 1.24, 0.36, 0.36)], sides=8, steps=1, mat="rune")


def floorplate(p):
    """Płyta naciskowa w kamiennej ramie."""
    slab(p, (-0.95, -0.95, -0.05), (0.95, 0.95, 0.09), 0.05, "stone")
    for s in (-1, 1):
        box(p, (min(1.02 * s, 1.14 * s), -1.14, -0.05), (max(1.02 * s, 1.14 * s), 1.14, 0.035), "iron")
        box(p, (-1.02, min(1.02 * s, 1.14 * s), -0.05), (1.02, max(1.02 * s, 1.14 * s), 0.035), "iron")


def handtorch(p):
    """Pochodnia w układzie lewego przedramienia; płomień dodaje gra."""
    import numpy as np
    from generate_rider import ELBOW, GRIP, place
    x, _, z = GRIP
    start_at = len(p.verts)
    p.tube([(x, -0.16, z, 0.015, 0.015), (x, 0.1, z, 0.02, 0.02), (x, 0.3, z, 0.026, 0.026)], sides=7, steps=1, mat="wood", around=1)
    p.tube([(x, 0.26, z, 0.034, 0.034), (x, 0.33, z, 0.05, 0.05), (x, 0.4, z, 0.044, 0.044), (x, 0.42, z, 0.02, 0.02)], sides=8, steps=1, mat="cloth", around=1)
    p.tube([(x, 0.25, z, 0.036, 0.036), (x, 0.28, z, 0.036, 0.036)], sides=8, steps=1, mat="iron", around=1)
    elbow = place([(0, 0, -ELBOW)])[0]
    for v in p.verts[start_at:]:
        v.x, v.y, v.z = place(np.array([v[:]]))[0] - elbow
        v.x = -v.x
    p.faces = [list(reversed(f)) for f in p.faces]
    done, uvs = 0, []
    for f in p.faces:
        uvs += reversed(p.uvs[done : done + len(f)])
        done += len(f)
    p.uvs = uvs


def healheart(p):
    """Serce do podniesienia."""
    for s in (-1, 1):
        p.tube([(0.0, 0, -0.3, 0.02, 0.02), (0.1 * s, 0, -0.1, 0.12, 0.1), (0.15 * s, 0, 0.08, 0.17, 0.13), (0.14 * s, 0, 0.2, 0.09, 0.08), (0.13 * s, 0, 0.24, 0.02, 0.02)],
               sides=10, steps=3, mat="paint", around=1)


BUILDERS = [cryptgate, cryptpillar, brokenpillar, sarcophagus, bonepile, urns, walltorch, bonethrone, sword, knightsword, runesword, handtorch, healheart,
            chest, chestlid, leverbase, leverarm, portcullis, vaultdoor, spikeplate, spikes, brazier, runestand, floorplate]
SMALL = (walltorch, sword, knightsword, runesword, handtorch, healheart, chest, chestlid, leverbase, leverarm, portcullis, vaultdoor,
         spikeplate, spikes, brazier, runestand, floorplate)  # drobiazgów nie wykrzywiamy
if __name__ == "__main__":
    from mesh_parts import Part, empty, export, start
    from generate_village import MODELS
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ not in only:
            continue
        if build in SMALL:
            start(ALL_SLOTS)
            part = Part(build.__name__.capitalize(), empty("Root"))
            build(part)
            part.build()
            export(MODELS / f"{build.__name__}.glb")
        else:
            make(build.__name__, build, ALL_SLOTS, small={"stone": 0.03})
