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


def sword(p):
    """Miecz w układzie przedramienia: rękojeść w dłoni, ostrze do przodu."""
    import numpy as np
    from generate_rider import ELBOW, GRIP, place
    x, _, z = GRIP
    start_at = len(p.verts)
    p.tube([(x, -0.1, z, 0.014, 0.014), (x, 0.09, z, 0.015, 0.015)], sides=6, steps=1, mat="wood")
    p.ball((x, -0.12, z), 0.026, "gold")
    p.tube([(x, 0.095, z - 0.1, 0.012, 0.016), (x, 0.1, z, 0.017, 0.02), (x, 0.095, z + 0.1, 0.012, 0.016)], sides=6, steps=2, mat="gold")
    p.tube([(x, 0.1, z, 0.008, 0.032), (x, 0.5, z, 0.007, 0.03), (x, 0.74, z, 0.006, 0.024), (x, 0.86, z, 0.002, 0.003)], sides=8, steps=1, mat="iron", around=1)
    elbow = place([(0, 0, -ELBOW)])[0]
    for v in p.verts[start_at:]:
        v.x, v.y, v.z = place(np.array([v[:]]))[0] - elbow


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


BUILDERS = [cryptgate, cryptpillar, brokenpillar, sarcophagus, bonepile, urns, walltorch, bonethrone, sword, handtorch, healheart]
SMALL = (walltorch, sword, handtorch, healheart)  # drobiazgów nie wykrzywiamy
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
