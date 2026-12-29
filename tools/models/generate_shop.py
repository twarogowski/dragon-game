"""Buduje stragan, wieżę czarodzieja i rzeczy do noszenia dla jeźdźca i smoka.

Użycie: blender --background --factory-startup --python tools/models/generate_shop.py

Czapki mają środek w środku głowy jeźdźca, amulet w środku tułowia, a siodło i zbroja
w środku smoka, więc gra dokłada je bez przesuwania. Nazwy materiałów maluje klasa Prop.
"""

import sys
from math import cos, pi, sin
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["wood", "plank", "cloth", "paint", "thatch", "iron", "bone", "rune", "stone", "dark", "leaf"]


def make(name, build, wobble=False):
    start(SLOTS)
    part = Part("".join(word.capitalize() for word in name.split("_")), empty("Root"))
    build(part)
    if wobble:
        natural(part, name, big=0.08, shade=0.3)
    part.build()
    export(MODELS / f"{name}.glb")


def slab(p, x, y, z, w, d, h, mat):
    """Deska: środek dolnej ściany w (x, y, z), szerokość w, głębokość d, wysokość h."""
    base = len(p.verts)
    for up in (0, h):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            p.verts.append(Vector((x + sx * w / 2, y + sy * d / 2, z + up)))
    for ids in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        p.face([base + i for i in ids], [(0, 0), (w / 2, 0), (w / 2, max(h, d) / 2), (0, max(h, d) / 2)], mat)


def stall(p):
    """Stragan: lada przed sprzedawcą (+Y), cztery słupy i dach z tkaniny w paski."""
    slab(p, 0, 1.0, 0, 2.6, 0.1, 0.85, "plank")
    slab(p, 0, 1.0, 0.85, 2.9, 0.7, 0.08, "wood")
    for s in (-1, 1):
        slab(p, 1.25 * s, 0.75, 0, 0.1, 0.5, 0.85, "plank")
        for y, top in ((1.2, 2.25), (-0.8, 2.75)):
            p.tube([(1.4 * s, y, 0, 0.06, 0.06), (1.4 * s, y, top, 0.05, 0.05)], sides=7, steps=1, mat="wood", around=1)
    for k in range(7):  # daszek z pasów, na przemian kolor i jasny
        x = -1.5 + 0.5 * k
        for a, b in (((-1.0, 2.82), (0.2, 2.6)), ((0.2, 2.6), (1.5, 2.2)), ((1.5, 2.2), (1.56, 1.95))):
            base = len(p.verts)
            for lift in (0, 0.035):
                for xx, (yy, zz) in ((x - 0.25, a), (x + 0.25, a), (x + 0.25, b), (x - 0.25, b)):
                    p.verts.append(Vector((xx, yy, zz + lift)))
            mat = "cloth" if k % 2 == 0 else "bone"
            uv = [(0, 0), (0.3, 0), (0.3, 0.6), (0, 0.6)]
            p.face([base + 4, base + 5, base + 6, base + 7], uv, mat)
            p.face([base + 3, base + 2, base + 1, base], uv, mat)
    for k, (x, mat) in enumerate(((-1.1, "rune"), (-0.85, "leaf"), (-0.6, "paint"), (0.85, "rune"), (1.1, "paint"))):
        z = 0.93  # buteleczki
        p.tube([(x, 0.95 + 0.08 * (k % 2), z, 0.07, 0.07), (x, 0.95 + 0.08 * (k % 2), z + 0.13, 0.075, 0.075),
                (x, 0.95 + 0.08 * (k % 2), z + 0.2, 0.025, 0.025), (x, 0.95 + 0.08 * (k % 2), z + 0.27, 0.03, 0.03)],
               sides=8, steps=2, mat=mat, around=1)
    for x, y in ((0.35, 0.95), (0.42, 1.08), (0.3, 1.1)):  # zwoje
        p.tube([(x - 0.2, y, 0.97, 0.045, 0.045), (x + 0.2, y, 0.97, 0.045, 0.045)], sides=8, steps=1, mat="bone", around=1)
    slab(p, -1.9, 0.7, 0, 0.6, 0.6, 0.55, "plank")
    slab(p, 1.95, 0.3, 0, 0.55, 0.55, 0.5, "plank")


def wizardtower(p):
    """Wąska kamienna wieża z krzywym fioletowym dachem i świecącymi oknami."""
    p.tube([(0, 0, -0.8, 2.5, 2.5), (0, 0, 0.3, 2.2, 2.2), (0, 0, 3.5, 1.7, 1.7), (0, 0, 6.2, 1.75, 1.75),
            (0, 0, 6.4, 2.15, 2.15), (0, 0, 7.6, 2.1, 2.1)], sides=14, steps=2, mat="stone", around=4)
    p.tube([(0, 0, 7.5, 2.75, 2.75), (0, 0, 7.8, 2.35, 2.35), (0.1, 0, 9.4, 1.25, 1.25), (0.35, 0.1, 11.0, 0.5, 0.5),
            (0.9, 0.2, 12.0, 0.05, 0.05)], sides=14, steps=3, mat="cloth", around=4)
    p.ball((0.95, 0.2, 12.15), 0.24, "rune")
    slab(p, 0, 2.05, 0, 1.3, 0.3, 2.2, "wood")
    slab(p, 0, 2.13, 0, 1.0, 0.25, 2.0, "plank")
    for a, z, r in ((0.9, 3.4, 1.72), (-0.8, 4.8, 1.74), (0.3, 6.9, 2.13), (2.4, 5.4, 1.75), (-2.2, 3.0, 1.78), (3.1, 7.0, 2.13)):
        p.ball((r * sin(a), r * cos(a), z), 0.3, "rune")
    for k in range(8):
        a = k * pi / 4
        p.tube([(1.7 * sin(a), 1.7 * cos(a), 5.8, 0.09, 0.09), (2.1 * sin(a), 2.1 * cos(a), 6.5, 0.09, 0.09)],
               sides=6, steps=1, mat="wood", around=1)


def hat_wizard(p):
    p.tube([(0, 0, 0.25, 0.33, 0.33), (0, 0, 0.27, 0.32, 0.32), (0, 0, 0.29, 0.18, 0.185), (0, 0, 0.42, 0.145, 0.15),
            (0.02, -0.04, 0.62, 0.085, 0.085), (0.05, -0.15, 0.8, 0.035, 0.035), (0.07, -0.25, 0.84, 0.004, 0.004)],
           sides=16, steps=3, mat="cloth", around=1)
    p.tube([(0, 0, 0.29, 0.186, 0.191), (0, 0, 0.32, 0.182, 0.187), (0, 0, 0.35, 0.172, 0.177)], sides=16, steps=1, mat="bone", around=1)
    p.ball((0, 0.19, 0.33), 0.035, "rune")


def hat_straw(p):
    p.tube([(0, 0, 0.23, 0.42, 0.42), (0, 0, 0.27, 0.36, 0.36), (0, 0, 0.3, 0.19, 0.195), (0, 0, 0.4, 0.165, 0.17),
            (0, 0, 0.46, 0.02, 0.02)], sides=18, steps=2, mat="thatch", around=2)
    p.tube([(0, 0, 0.3, 0.2, 0.205), (0, 0, 0.35, 0.187, 0.192)], sides=18, steps=1, mat="paint", around=1)
    for k in range(5):
        a = 2 * pi * k / 5
        p.ball((0.19 + 0.01, 0.05 * cos(a), 0.33 + 0.05 * sin(a)), 0.035, "bone")
    p.ball((0.215, 0, 0.33), 0.03, "leaf")


def hat_helmet(p):
    p.tube([(0, 0, 0.225, 0.18, 0.186), (0, 0, 0.3, 0.176, 0.182), (0, 0, 0.4, 0.12, 0.125), (0, 0, 0.46, 0.015, 0.015)],
           sides=16, steps=3, mat="iron", around=1)
    p.tube([(0, 0, 0.215, 0.187, 0.193), (0, 0, 0.245, 0.193, 0.199), (0, 0, 0.275, 0.187, 0.193)], sides=16, steps=1, mat="paint", around=1)
    for s in (-1, 1):
        p.cone((0.155 * s, 0, 0.32), (0.36 * s, 0.03, 0.6), 0.05, "bone", bend=(0.08 * s, 0, -0.05))


def hat_elf(p):
    """Diadem elfów: obręcz ze srebrnych liści z kamieniem na czole."""
    loop = [(0.17 * sin(2 * pi * k / 20), 0.177 * cos(2 * pi * k / 20), 0.262 + 0.012 * cos(2 * pi * k / 20), 0.009, 0.012) for k in range(21)]
    p.tube(loop, sides=6, steps=1, mat="iron", around=1)
    for k in range(9):
        a = 0.36 * (k - 4)
        x, y, tall = sin(a), cos(a), 0.15 - 0.022 * abs(k - 4)
        p.tube([(0.17 * x, 0.18 * y, 0.255, 0.012, 0.005), (0.183 * x, 0.193 * y, 0.262 + tall * 0.45, 0.026, 0.006), (0.176 * x, 0.186 * y, 0.262 + tall, 0.002, 0.002)],
               sides=6, steps=2, mat="iron", around=1)
    p.ball((0, 0.197, 0.29), 0.03, "paint")
    p.ball((0, 0.218, 0.292), 0.014, "rune")


def hat_dwarf(p):
    """Hełm krasnoluda: okuta kopuła z grzebieniem i osłoną nosa."""
    p.tube([(0, 0, 0.225, 0.182, 0.188), (0, 0, 0.31, 0.176, 0.182), (0, 0, 0.4, 0.115, 0.12), (0, 0, 0.44, 0.012, 0.012)],
           sides=16, steps=3, mat="iron", around=1)
    p.tube([(0, 0, 0.213, 0.189, 0.195), (0, 0, 0.245, 0.197, 0.203), (0, 0, 0.278, 0.189, 0.195)], sides=16, steps=1, mat="thatch", around=1)
    p.tube([(0, 0.192, 0.26, 0.016, 0.016), (0, 0.165, 0.36, 0.02, 0.02), (0, 0.06, 0.45, 0.022, 0.022), (0, -0.08, 0.44, 0.022, 0.022), (0, -0.185, 0.29, 0.016, 0.016)],
           sides=6, steps=2, mat="thatch", around=1)
    p.tube([(0, 0.196, 0.25, 0.02, 0.008), (0, 0.205, 0.19, 0.016, 0.008)], sides=6, steps=1, mat="iron")
    for s in (-1, 1):
        p.ball((0.186 * s, 0.03, 0.245), 0.028, "paint")


def hat_pirate(p):
    """Kapelusz kapitana: rondo wywinięte w trzy rogi, złoty brzeg i czaszka."""
    p.tube([(0, 0, 0.25, 0.185, 0.19), (0, 0, 0.36, 0.165, 0.17), (0, 0, 0.42, 0.02, 0.02)], sides=12, steps=1, mat="cloth", around=1)
    rim = []
    for k in range(19):
        a = 2 * pi * k / 18
        fold = 0.5 - 0.5 * cos(3 * a)  # 0 przy rogach, 1 przy wywiniętych bokach
        r = 0.4 - 0.15 * fold
        rim.append((r * sin(a), r * cos(a), 0.27 + 0.16 * fold))
    base = len(p.verts)
    for x, y, z in rim[:-1]:
        inner = Vector((x, y, 0)).normalized() * 0.18
        p.verts += [Vector((inner.x, inner.y, 0.26)), Vector((x, y, z))]
    for k in range(18):
        a, b = base + k * 2, base + (k + 1) % 18 * 2
        for ids in ([a, a + 1, b + 1, b], [b, b + 1, a + 1, a]):
            p.face(ids, [(0, 0), (0, 0.2), (0.2, 0.2), (0.2, 0)], "cloth")
    p.tube([(*v, 0.013, 0.013) for v in rim], sides=4, steps=1, mat="thatch", around=1)
    p.ball((0, 0.2, 0.34), 0.045, "bone")


def hat_bandana(p):
    """Chusta zawiązana z tyłu głowy."""
    p.tube([(0, 0, 0.215, 0.18, 0.186), (0, 0, 0.29, 0.178, 0.184), (0, 0, 0.375, 0.12, 0.125), (0, 0, 0.405, 0.015, 0.015)], sides=12, steps=1, mat="cloth", around=1)
    p.ball((0, -0.19, 0.24), 0.035, "cloth")
    for s in (-1, 1):
        p.tube([(0.01 * s, -0.2, 0.24, 0.03, 0.01), (0.05 * s, -0.25, 0.14, 0.035, 0.008), (0.07 * s, -0.24, 0.05, 0.01, 0.005)], sides=4, steps=1, mat="cloth", around=1)


def amulet(p):
    cord = []
    for k in range(17):
        a = 2 * pi * k / 16
        drop = 0.16 * max(cos(a), 0) ** 2
        cord.append((0.13 * sin(a), 0.01 + 0.135 * cos(a), 0.545 - drop, 0.012, 0.012))
    p.tube(cord, sides=5, steps=1, mat="iron", around=1)
    p.ball((0, 0.165, 0.36), 0.045, "paint")
    p.ball((0, 0.2, 0.36), 0.022, "rune")


def dragon_saddle(p):
    p.tube([(0, 0.42, 1.52, 0.815, 0.835), (0, 0.8, 1.59, 0.79, 0.81), (0, 1.22, 1.69, 0.68, 0.72)], sides=20, steps=4, mat="cloth", around=3)
    for y, z, r in ((0.44, 1.525, 0.83), (1.2, 1.685, 0.7)):
        p.tube([(0, y - 0.05, z, r, r + 0.02), (0, y + 0.05, z, r, r + 0.02)], sides=20, steps=1, mat="paint", around=3)
    p.tube([(0, 0.5, 2.42, 0.3, 0.1), (0, 0.7, 2.38, 0.27, 0.07), (0, 1.0, 2.36, 0.22, 0.06), (0, 1.2, 2.44, 0.14, 0.09)],
           sides=12, steps=3, mat="wood", around=1)
    p.cone((0, 1.2, 2.45), (0, 1.26, 2.66), 0.06, "bone")
    for s in (-1, 1):
        p.tube([(0.72 * s, 0.35, 1.5, 0.15, 0.1), (0.86 * s, 0.38, 1.2, 0.17, 0.14), (0.8 * s, 0.38, 0.95, 0.13, 0.1)],
               sides=10, steps=2, mat="wood", around=1)


def dragon_armor(p):
    plates = [(-1.3, 1.45, 0.54), (-0.95, 1.45, 0.62), (-0.6, 1.45, 0.67), (-0.25, 1.46, 0.71), (0.1, 1.48, 0.76)]
    for y, z, r in plates:  # zachodzące na siebie płyty na grzbiecie
        p.tube([(0, y, z, r + 0.02, r + 0.03), (0, y + 0.18, z + 0.01, r + 0.055, r + 0.065), (0, y + 0.32, z + 0.02, r + 0.075, r + 0.085)],
               sides=18, steps=1, mat="iron", around=3)
        p.tube([(0, y + 0.29, z + 0.02, r + 0.085, r + 0.095), (0, y + 0.34, z + 0.02, r + 0.085, r + 0.095)], sides=18, steps=1, mat="paint", around=3)
    for y, z, r in ((1.62, 1.88, 0.52), (1.98, 2.12, 0.42), (2.32, 2.41, 0.36), (2.62, 2.65, 0.33)):
        p.tube([(0, y, z, r + 0.02, r + 0.04), (0, y + 0.2, z + 0.16, r, r + 0.02)], sides=16, steps=1, mat="iron", around=2)


def dragon_helmet(p):
    p.tube([(0, -0.2, 0.02, 0.28, 0.29), (0, 0.05, 0.09, 0.395, 0.36), (0, 0.3, 0.12, 0.4, 0.34)], sides=16, steps=3, mat="iron", around=1)
    p.tube([(0, 0.27, 0.12, 0.41, 0.35), (0, 0.33, 0.12, 0.41, 0.35)], sides=16, steps=1, mat="paint", around=1)
    p.tube([(0, 0.8, 0.07, 0.262, 0.2), (0, 1.12, 0.04, 0.228, 0.168)], sides=14, steps=1, mat="iron", around=1)
    p.cone((0, 0.2, 0.42), (0, 0.42, 0.95), 0.09, "bone")
    p.ball((0, 0.33, 0.47), 0.06, "rune")


for name in ("stall", "wizardtower"):
    make(name, globals()[name], wobble=True)
for name in ("hat_wizard", "hat_straw", "hat_helmet", "hat_elf", "hat_dwarf", "hat_pirate", "hat_bandana", "amulet", "dragon_saddle", "dragon_armor", "dragon_helmet"):
    make(name, globals()[name])
