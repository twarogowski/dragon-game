"""Buduje ludzi, elfy, krasnoludy i podniebnych żeglarzy; pełna lista jest w KINDS.

Użycie: blender --background --factory-startup --python tools/models/generate_rider.py [-- nazwa ...]

Postać patrzy w stronę +Y Blendera (-Z w Godocie), ma 1,75 m i stopy na wysokości 0. Skóra i ubrania
to ciągłe warstwy na wspólnym szkielecie (skin.py). Ręce są zbudowane odchylone w bok o ARM_OUT,
żeby nie zlały się z tułowiem; RiderModel opuszcza je w grze.
Kolory i wzrost ustawia w grze RiderLook. Krasnolud ma do tego inne proporcje: robi je dwarf_warp().
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, export, start  # noqa: E402
from skin import Below, Mirror, Placed, Shape, Skin, Tube, smooth  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
KINDS = ("rider", "islander_man", "islander_woman", "islander_warrior", "viking", "wizard",
         "elf", "elf_woman", "dwarf", "dwarf_smith", "dwarf_woman", "sailor", "sailor_woman")
ONLY = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else KINDS
SLOTS = ["skin", "hair", "tunic", "trousers", "leather", "cape", "eye", "accent", "metal", "wood", "white"]
HIP, NECK, KNEE, ELBOW = 0.84, 1.44, 0.45, 0.27
SHOULDER = np.array((0.172, 0.0, 1.335))
ARM_OUT = 0.9  # to samo co ARM_OUT w rider_model.gd
GRIP = (-0.016, 0.0, -0.585)  # środek zaciśniętej dłoni, w układzie ręki

# --- układ ręki: x na zewnątrz, y do przodu, z w górę, początek w barku --------
def place(p):
    p = np.asarray(p, float)
    c, s = cos(ARM_OUT), sin(ARM_OUT)
    return np.stack([p[:, 0] * c - p[:, 2] * s, p[:, 1], p[:, 0] * s + p[:, 2] * c], 1) + SHOULDER


def back(p):
    p = p - SHOULDER
    c, s = cos(ARM_OUT), sin(ARM_OUT)
    return np.stack([p[:, 0] * c + p[:, 2] * s, p[:, 1], -p[:, 0] * s + p[:, 2] * c], 1)


def limb(points, steps=4):
    return Placed(Tube(points, steps), place, back)


def on_head(points):
    return [(x, y, z + NECK, *r) for x, y, z, *r in points]


ARM = limb([(0, 0, 0.02, 0.06, 0.066), (0, 0, -0.1, 0.05, 0.056), (0, 0, -ELBOW, 0.04, 0.043),
            (0, 0.004, -0.34, 0.041, 0.046), (0, 0, -0.5, 0.026, 0.031)])
LEG = Tube([(0.088, 0, HIP + 0.04, 0.088, 0.1), (0.092, 0.008, 0.68, 0.08, 0.088), (0.096, 0.006, KNEE, 0.054, 0.058),
            (0.099, -0.016, 0.33, 0.053, 0.062), (0.1, -0.012, 0.1, 0.036, 0.042)])


TRUNK = Shape().tube([(0, 0, 0.8, 0.15, 0.1), (0, 0, 1.03, 0.128, 0.095), (0, 0, 1.2, 0.155, 0.11), (0, 0, 1.31, 0.12, 0.09), (0, 0, 1.4, 0.06, 0.06)])


def dwarf_warp(p):
    """Z człowieka robi krasnoluda: krótkie nogi, szeroki tułów i duża głowa."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    body = 1 - smooth(1.36, 1.46, z)
    wide = np.minimum(x, SHOULDER[0]) * (1 + 0.24 * body) + np.maximum(x - SHOULDER[0], 0)  # ręce tylko się odsuwają
    deep = y * (1 + 0.27 * body * smooth(0.3, 0.17, x))
    big = 1 + 0.22 * smooth(1.4, 1.5, z) * (x < 0.32)
    tall = NECK + (z - NECK) * big
    low = np.where(z < HIP, np.minimum(z, 0.1) + np.maximum(z - 0.1, 0) * 0.72, tall - (HIP - 0.1) * 0.28)
    return np.stack([np.sign(p[:, 0]) * wide * big, deep * big, low], 1)


# --- wagi kości ----------------------------------------------------------------
def human(skin, cloth=0.0, legs=1.0, long_hair=False):
    """Zwraca funkcję wag. cloth: jak szeroko tkanina łączy obie nogi, legs: jak mocno idzie za nimi."""
    def weigh(p):
        w = skin.blank(p)
        x, z = p[:, 0], p[:, 2]
        head = smooth(1.12, 1.5, z) if long_hair else smooth(1.405, 1.5, z) * (np.abs(x) < 0.22)
        torso = smooth(0.8, 0.98, z)
        leg = smooth(0.92, 0.72, z) * legs
        shin = np.zeros(len(p)) if cloth else smooth(KNEE + 0.06, KNEE - 0.06, z)
        right = smooth(-0.04 - cloth, 0.04 + cloth, x)
        arms = np.zeros(len(p))
        for side, mine in (("R", x > 0), ("L", x <= 0)):
            local = back(np.stack([np.abs(x), p[:, 1], z], 1))
            reach = np.maximum(smooth(-0.045, 0.035, TRUNK(p) - ARM(np.stack([np.abs(x), p[:, 1], z], 1))), x**2 > 0.09)
            arm = smooth(-0.07, 0.1, -local[:, 2]) * mine * reach * (z > 0.8) * (not (cloth or long_hair))
            fore = smooth(ELBOW - 0.05, ELBOW + 0.05, -local[:, 2])
            w["Arm" + side], w["Forearm" + side] = arm * (1 - fore), arm * fore
            arms += arm
            share = leg * (right if side == "R" else 1 - right)
            w["Thigh" + side], w["Shin" + side] = share * (1 - shin), share * shin
        rest = 1 - arms
        for bone in ("ThighR", "ThighL", "ShinR", "ShinL"):
            w[bone] = w[bone] * rest
        w["Head"] = head * rest
        body = rest * (1 - head) * (1 - leg)
        w["Torso"], w["Hips"] = body * torso, body * (1 - torso)
        return skin.pack(w)
    return weigh


# --- ciało -----------------------------------------------------------------------
def torso_shape(woman=False, puff=0.0, dressed=False):
    """Tułów od bioder do szyi; puff pogrubia go do warstwy ubrania."""
    hip, waist, chest, wide = (0.158, 0.112, 0.138, 0.12) if woman else (0.142, 0.128, 0.158, 0.142)
    wide = 0.14 if dressed else wide  # ramiona muszą wypełnić rękawy
    q = puff
    body = Shape()
    body.tube([(0, 0, 0.8, hip * 0.8 + q, 0.095 + q), (0, -0.004, 0.88, hip + q, 0.112 + q),
               (0, 0.004, 1.03, waist + q, 0.092 + q), (0, 0.006, 1.2, chest + q, 0.108 + q),
               (0, -0.006, 1.31, wide + q, 0.088 + q), (0, -0.014, 1.38, 0.07 + q, 0.062 + q)])
    body.ball((wide, -0.005, 1.325), (0.062 + q, 0.062 + q, 0.056 + q), 0.07, both=True)
    if woman:
        body.ball((0.06, 0.085, 1.2), (0.052 + q, 0.04 + q, 0.05 + q), 0.05, both=True)
    else:
        body.ball((0.068, 0.07, 1.235), (0.07 + q, 0.045 + q, 0.05 + q), 0.05, both=True)
        body.ball((0.075, -0.075, 1.25), (0.07 + q, 0.04 + q, 0.08 + q), 0.05, both=True)
    return body


def add_head(body, woman=False, folk="human"):
    """Głowa i szyja: czaszka, szczęka, policzki, nos, oczodoły, usta i uszy."""
    def ball(at, radii, blend, **more):
        body.ball((at[0], at[1], at[2] + NECK), radii, blend, **more)

    slim = 0.9 if woman or folk == "elf" else 1.0
    body.tube(on_head([(0, -0.014, -0.1, 0.07 * slim, 0.062), (0, -0.016, -0.02, 0.05 * slim, 0.054),
                       (0, -0.004, 0.1, 0.05 * slim, 0.055)]), 0.05)
    ball((0, -0.012, 0.225), (0.118, 0.137, 0.125), 0.03)
    ball((0, 0.03, 0.135), (0.09 * slim, 0.098, 0.098), 0.06)
    ball((0, 0.094, 0.052), (0.036 * slim, 0.03, 0.026), 0.05)
    ball((0.056, 0.086, 0.128), (0.034, 0.032, 0.032), 0.04, both=True)
    ball((0.049, 0.137, 0.187), (0.033, 0.026, 0.024), 0.03, both=True, cut=True)
    body.tube(on_head([(0.018, 0.127, 0.222, 0.01, 0.011), (0.05, 0.121, 0.231, 0.011, 0.01), (0.086, 0.088, 0.218, 0.008, 0.008)]),
              0.022, both=True, steps=2)
    body.tube(on_head([(0, 0.124, 0.212, 0.011, 0.012), (0, 0.143, 0.172, 0.013, 0.014), (0, 0.158, 0.146, 0.018, 0.016)]), 0.022)
    ball((0.016, 0.144, 0.139), (0.012, 0.013, 0.01), 0.014, both=True)
    for z, y, r in ((0.103, 0.121, 0.009), (0.088, 0.119, 0.01)):  # wargi
        body.tube(on_head([(-0.034, y - 0.017, z + 0.002, 0.005, 0.005), (0, y + 0.004, z, r, r * 0.9),
                           (0.034, y - 0.017, z + 0.002, 0.005, 0.005)]), 0.008)
    ball((0.124, -0.008, 0.17), (0.014, 0.027, 0.037), 0.014, both=True, tilt=0.2)
    if folk == "elf":  # długie, spiczaste uszy
        body.tube(on_head([(0.116, 0.0, 0.165, 0.014, 0.034), (0.146, -0.018, 0.2, 0.012, 0.03),
                           (0.178, -0.055, 0.25, 0.008, 0.017), (0.2, -0.09, 0.292, 0.004, 0.004)]), 0.012, both=True)
    if folk == "dwarf":  # bulwiasty nos i pełne policzki
        ball((0, 0.158, 0.15), (0.027, 0.026, 0.024), 0.014)
        ball((0.062, 0.086, 0.125), (0.042, 0.04, 0.036), 0.03, both=True)


def add_hand(body, fist, puff=0.0):
    q = puff
    pieces = [([(0, 0, -0.46, 0.028 + q, 0.031 + q), (0, 0.002, -0.51, 0.021 + q, 0.031 + q),
                (0, 0.004, -0.565, 0.018 + q, 0.04 + q)], 0.03)]
    for k in range(4):
        y, r = -0.027 + 0.0195 * k, (0.0095, 0.0108, 0.0108, 0.01)[k] + q
        drop = (0.0, 0.01, 0.014, 0.008)[k]
        if fist:
            way = [(0.004, y, -0.56, r, r), (0.002, y, -0.608, r, r), (-0.032, y, -0.617, r, r), (-0.043, y, -0.585, r, r)]
        else:
            way = [(0, y, -0.565, r, r), (-0.005, y * 1.08, -0.605 - drop, r, r), (-0.02, y * 1.08, -0.64 - drop, r * 0.8, r * 0.8)]
        pieces.append((way, 0.007))
    r = 0.0125 + q
    pieces.append(([(-0.004, 0.024, -0.51, r, r), (-0.014, 0.05, -0.545, r, r),
                    (-0.026, 0.045 if fist else 0.056, -0.585, r * 0.8, r * 0.8)], 0.018))
    for way, blend in pieces:
        body.add(limb(way, 3), blend, both=True)


def add_foot(body, puff=0.0):
    q = puff
    body.tube([(0.1, -0.055, 0.045, 0.036 + q, 0.04 + q), (0.103, 0.02, 0.05, 0.038 + q, 0.045 + q),
               (0.108, 0.1, 0.032, 0.046 + q, 0.028 + q), (0.106, 0.165, 0.024, 0.034 + q, 0.018 + q)], 0.03, both=True)


def lips(p):
    z, side = p[:, 2] - NECK, np.abs(p[:, 0])
    on = (smooth(0.078, 0.084, z) * smooth(0.114, 0.108, z) * smooth(0.04, 0.032, side) * (p[:, 1] > 0.09))[:, None]
    cheek = np.exp(-(((side - 0.062) / 0.028) ** 2 + ((z - 0.13) / 0.026) ** 2))[:, None] * (p[:, 1] > 0.05)[:, None]
    return 1 - on * (0.1, 0.27, 0.24) - cheek * (0.0, 0.07, 0.06)


def is_head(p):
    return (p[:, 2] > NECK + 0.02) & (np.abs(p[:, 0]) < 0.2)


def is_hand(p):
    return (back(np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1))[:, 2] < -0.47) & (np.abs(p[:, 0]) > 0.3)


def everything(p):
    return np.ones(len(p), bool)


def rest(p):
    return ~is_head(p) & ~is_hand(p)


# --- drobiazgi z trójkątów -----------------------------------------------------
def eyes(part):
    for s in (-1, 1):
        centre, r = np.array((0.047 * s, 0.103, 0.185 + NECK)), 0.029
        rings = ((0.0, "eye"), (0.62, "eye"), (0.62, "white"), (1.05, "white"), (1.6, None))
        base = len(part.verts)
        for angle, _ in rings:
            for k in range(12):
                a = 2 * pi * k / 12
                part.verts.append(centre + r * np.array((sin(angle) * cos(a) * 1.08, cos(angle), sin(angle) * sin(a))))
        for i, (_, mat) in enumerate(rings[:-1]):
            if i == 1:
                continue
            for k in range(12):
                n = (k + 1) % 12
                ids = [base + i * 12 + n, base + (i + 1) * 12 + n, base + (i + 1) * 12 + k, base + i * 12 + k]
                ids = ids[1:] if i == 0 else ids
                part.face(ids, [(0.1, 0.1)] * len(ids), mat)
        base = len(part.verts)  # powieka
        for j in range(3):
            for k in range(7):
                a, up = -1.35 + 0.45 * k, 0.42 + 0.4 * j - 0.1 * abs(k - 3)
                part.verts.append(centre + 1.07 * r * np.array((sin(a) * cos(up) * 1.08, cos(a) * cos(up), sin(up))))
        for j in range(2):
            for k in range(6):
                a = base + j * 7 + k
                part.face([a + 1, a, a + 7, a + 8], [(0.1, 0.1)] * 4, "skin")
        glint = centre + (0.006, r + 0.0008, 0.008)  # błysk w oku
        base = len(part.verts)
        for k in range(5):
            a = 2 * pi * k / 5
            part.verts.append(glint + 0.0048 * np.array((cos(a), 0, sin(a))))
        part.face([base + k for k in reversed(range(5))], [(0.1, 0.1)] * 5, "white")


def brows(part, thick=0.008):
    for s in (-1, 1):
        part.tube(on_head([(0.02 * s, 0.133, 0.226, 0.004, thick * 0.8), (0.052 * s, 0.129, 0.24, 0.005, thick),
                           (0.088 * s, 0.094, 0.226, 0.002, 0.002)]), sides=5, steps=2, mat="hair", around=1)


def leaf(part, points, wide, mat, lean=(0, 0)):
    """Płaski liść albo źdźbło przez trzy punkty."""
    a, b, c = points
    part.tube([(*a, wide * 0.55, 0.004), (*b, wide, 0.005), (*c, 0.002, 0.002)], sides=4, steps=2, mat=mat, around=1)


def flower(part, at, out, size, mat, heart="metal"):
    """Kwiat z pięcioma płatkami zwrócony w stronę out."""
    out = np.array(out, float) / np.linalg.norm(out)
    side = np.cross(out, (0, 0, 1.0) if abs(out[2]) < 0.9 else (0, 1.0, 0))
    side /= np.linalg.norm(side)
    up, at = np.cross(side, out), np.array(at, float)
    for dish, radius, colour in ((0.12, size, mat), (0.3, size * 0.32, heart)):
        base = len(part.verts)
        part.verts.append(at + out * size * (0.05 if radius == size else 0.45))
        for k in range(10):
            a = 2 * pi * k / 10
            r = radius * (1.0 if k % 2 else 0.5)
            part.verts.append(at + (side * cos(a) + up * sin(a)) * r + out * size * dish * (1 if k % 2 else 0.4))
        for k in range(10):
            part.face([base, base + 1 + (k + 1) % 10, base + 1 + k], [(0.5, 0.5), (0.4, 0.6), (0.6, 0.6)], colour)
        if radius == size:
            part.face([base + 1 + k for k in range(10)], [(0.5, 0.5)] * 10, mat)


def garland(part, z, rx, ry, count, size, mats, y=0.0, drop=0.0, rng=None):
    for k in range(count):
        a = 2 * pi * k / count
        up = rng.uniform(-0.25, 0.35)
        part_at = (rx * sin(a), y + ry * cos(a), z - drop * max(cos(a), 0) ** 1.5)
        flower(part, part_at, (sin(a), cos(a), up), size * rng.uniform(0.85, 1.15), mats[k % len(mats)])


def fur(z, rx, ry, thick, count, rng, x=0.0, y=0.0, drop=0.0, droop=0.03):
    """Futrzany wieniec: gruby wałek z kosmykami."""
    shape, loop = Shape(), []
    for k in range(17):
        a = 2 * pi * k / 16
        loop.append((x + rx * sin(a), y + ry * cos(a), z - drop * max(cos(a), 0), thick, thick * 0.8))
    shape.tube(loop, steps=2)
    for k in range(count):
        a = 2 * pi * (k + rng.uniform(-0.3, 0.3)) / count
        out, low = rng.uniform(0.6, 1.2) * thick * 1.5, rng.uniform(0.7, 1.4) * droop
        root = (x + rx * sin(a), y + ry * cos(a), z - drop * max(cos(a), 0))
        shape.tube([(*root, thick * 0.7, thick * 0.7),
                    (root[0] + out * sin(a), root[1] + out * cos(a), root[2] - low, 0.006, 0.006)], 0.02, steps=2)
    return shape, Tube(loop, 2)


def cape(part):
    """Peleryna: tkanina z fałdami, która obejmuje ramiona i opada na plecy."""
    wide, tall, base = 12, 10, len(part.verts)
    for layer in (0.0, 0.012):
        for j in range(tall + 1):
            v = j / tall
            for i in range(wide + 1):
                u = 2 * i / wide - 1
                a = u * 1.75
                grow = float(smooth(0.0, 0.14, v))
                over = np.array(((0.085 + 0.125 * grow) * sin(a), -0.012 - (0.078 + 0.065 * grow) * cos(a), 1.425 - 0.075 * grow - 0.25 * v))
                fold = 0.022 * v * cos(u * 3 * pi + 0.6) + 0.009 * v * cos(u * 5 * pi)
                hang = np.array((u * (0.2 + 0.13 * v), -0.155 - 0.13 * v + fold + 0.05 * u * u, 1.41 - 1.02 * v - 0.02 * v * cos(u * 3 * pi)))
                mix = float(smooth(0.1, 0.38, v))
                p = over * (1 - mix) + hang * mix
                centre = np.array((0, 0.0, p[2]))
                part.verts.append(p + (centre - p) / np.linalg.norm(p - centre) * layer)
    row, face = wide + 1, (wide + 1) * (tall + 1)
    for j in range(tall):
        for i in range(wide):
            a = base + j * row + i
            ids = [a, a + 1, a + row + 1, a + row]
            uv = [((i + du) / 4, (j + dv) / 3) for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1))]
            part.face(ids[::-1], uv[::-1], "cape")
            part.face([k + face for k in ids], uv, "cape")


# --- fryzury, brody i nakrycia głowy --------------------------------------------
def hair_shape(kind, rng):
    hair = Shape()
    q = 0.0 if kind in ("viking", "wizard", "islander_warrior", "dwarf_smith") else 0.012
    hair.ball((0, -0.02, 0.232 + NECK), (0.121 + q, 0.138 + q, 0.122 + q))
    hair.ball((0, -0.06, 0.15 + NECK), (0.108 + q, 0.095 + q, 0.1), 0.05)
    hair.ball((0, 0.17, 0.13 + NECK), (0.108, 0.13, 0.13), 0.02, cut=True)
    for s in (-1, 1):  # odsłania uszy
        hair.ball((0.14 * s, 0.03, 0.15 + NECK), (0.05, 0.05, 0.055), 0.015, cut=True)
    if kind in ("rider", "islander_man", "dwarf"):  # potargane kosmyki zaczesane na bok
        for k in range(9):
            a = -1.15 + 2.3 * k / 8
            swing = 0.03 + rng.uniform(-0.012, 0.012)
            hair.tube(on_head([(0.075 * sin(a), 0.045 * cos(a), 0.352, 0.03, 0.02),
                               (0.12 * sin(a) + swing * 0.5, 0.115 * cos(a), 0.318, 0.026, 0.02),
                               (0.135 * sin(a) + swing, 0.146 * cos(a), rng.uniform(0.245, 0.27), 0.007, 0.007)]), 0.012, steps=3)
        for k in range(8):  # kark i boki
            a = pi / 2 + 0.25 + (pi - 0.5) * k / 7
            hair.tube(on_head([(0.11 * sin(a), 0.115 * cos(a) - 0.02, 0.19, 0.03, 0.022),
                               (0.108 * sin(a), 0.115 * cos(a) - 0.025, rng.uniform(0.02, 0.055), 0.007, 0.007)]), 0.018, steps=2)
        for k in range(5):  # czubek głowy
            a = 1.9 + 0.7 * k
            hair.tube(on_head([(0.02 * sin(a), 0.03 * cos(a), 0.345, 0.03, 0.022),
                               (0.095 * sin(a), 0.1 * cos(a) - 0.02, 0.325, 0.012, 0.012)]), 0.015, steps=2)
    if kind == "elf":  # gładko zaczesane do tyłu, za ramiona, z warkoczykami przy skroniach
        for k in range(7):
            x = -0.09 + 0.03 * k
            hair.tube(on_head([(x * 0.85, 0.105, 0.3, 0.02, 0.014), (x, 0.03, 0.356 - 5 * x * x, 0.026, 0.018),
                               (x * 1.15, -0.1, 0.3 - 3 * x * x, 0.026, 0.024)]), 0.012, steps=3)
        for k in range(9):
            a = pi / 2 + 0.12 + (pi - 0.24) * k / 8
            low = rng.uniform(-0.27, -0.2)
            hair.tube(on_head([(0.112 * sin(a), 0.115 * cos(a) - 0.02, 0.22, 0.03, 0.026),
                               (0.118 * sin(a), 0.12 * cos(a) - 0.03, 0.06, 0.028, 0.026),
                               (0.125 * sin(a), 0.14 * cos(a) - 0.05, -0.08, 0.026, 0.022),
                               (0.115 * sin(a), 0.14 * cos(a) - 0.07, low, 0.007, 0.007)]), 0.014, steps=3)
        for s in (-1, 1):
            hair.tube(on_head([(0.1 * s, 0.07, 0.25, 0.014, 0.018), (0.116 * s, 0.062, 0.12, 0.011, 0.012),
                               (0.108 * s, 0.075, -0.02, 0.011, 0.011), (0.1 * s, 0.1, -0.13, 0.005, 0.005)]), 0.01, steps=3)
    if kind == "dwarf_woman":  # przedziałek i dwa grube warkocze
        for s in (-1, 1):
            hair.tube(on_head([(0.01 * s, 0.03, 0.36, 0.03, 0.02), (0.08 * s, 0.1, 0.315, 0.035, 0.022),
                               (0.125 * s, 0.03, 0.22, 0.025, 0.035), (0.118 * s, -0.01, 0.1, 0.034, 0.04)]), 0.025)
            for k in range(6):  # kolejne sploty
                t = k / 5
                hair.ball((0.12 * s + 0.012 * s * sin(pi * t), 0.02 + 0.1 * t, 0.07 - 0.36 * t + NECK),
                          (0.036 - 0.008 * t, 0.036 - 0.008 * t, 0.042), 0.012)
            hair.tube(on_head([(0.12 * s, 0.12, -0.3, 0.012, 0.012), (0.125 * s, 0.125, -0.35, 0.028, 0.028),
                               (0.125 * s, 0.13, -0.41, 0.006, 0.006)]), 0.008)
    if kind in ("islander_woman", "elf_woman"):  # przedziałek i długie falujące pasma
        for s in (-1, 1):
            hair.tube(on_head([(0.01 * s, 0.03, 0.36, 0.03, 0.02), (0.08 * s, 0.1, 0.315, 0.035, 0.022),
                               (0.125 * s, 0.05, 0.22, 0.025, 0.03), (0.12 * s, -0.03, 0.1, 0.03, 0.04)]), 0.025)
        for k in range(7):
            x = -0.105 + 0.035 * k
            wave = 0.02 * sin(k * 2.1)
            low = -0.42 + 0.9 * abs(x) + rng.uniform(-0.05, 0.05)
            hair.tube(on_head([(x, -0.1, 0.24, 0.04, 0.045), (x * 1.15 + wave, -0.135, 0.05, 0.036, 0.034),
                               (x * 1.25 - wave, -0.155, -0.15, 0.034, 0.028), (x * 1.1 + wave, -0.165, low, 0.008, 0.008)]), 0.016)
    if kind == "sailor_woman":  # gruby warkocz na ramieniu
        for k in range(6):
            t = k / 5
            hair.ball((0.105 + 0.015 * sin(pi * t), 0.0 + 0.1 * t, 0.07 - 0.32 * t + NECK), (0.036 - 0.008 * t, 0.036 - 0.008 * t, 0.042), 0.012)
        hair.tube(on_head([(-0.02, -0.12, 0.12, 0.05, 0.03), (0.06, -0.1, 0.07, 0.035, 0.03), (0.105, -0.02, 0.07, 0.03, 0.03)]), 0.02)
    if kind == "wizard":  # siwe włosy do ramion
        for k in range(9):
            a = pi / 2 + 0.05 + (pi - 0.1) * k / 8
            hair.tube(on_head([(0.115 * sin(a), 0.11 * cos(a) - 0.02, 0.22, 0.03, 0.03),
                               (0.125 * sin(a), 0.115 * cos(a) - 0.03, 0.08, 0.028, 0.026),
                               (0.14 * sin(a), 0.12 * cos(a) - 0.04, rng.uniform(-0.1, -0.04), 0.007, 0.007)]), 0.016, steps=3)
    if kind in ("dwarf", "dwarf_smith"):  # ogromna broda spleciona w dwa warkocze
        for k in range(9):
            x = -0.112 + 0.028 * k
            y, low = 0.105 - 2.6 * x * x, -0.24 * (1 - (x / 0.15) ** 2) + rng.uniform(-0.02, 0.02)
            hair.tube(on_head([(x, y - 0.015, 0.085, 0.026, 0.028), (x * 1.02, y + 0.035, 0.02, 0.03, 0.03),
                               (x * 0.9, y + 0.045, low * 0.55, 0.028, 0.026), (x * 0.7, y + 0.045, low, 0.008, 0.008)]), 0.016, steps=3)
        for s in (-1, 1):
            hair.tube(on_head([(0.04 * s, 0.14, -0.13, 0.032, 0.03), (0.048 * s, 0.145, -0.24, 0.024, 0.024),
                               (0.05 * s, 0.14, -0.32, 0.022, 0.022), (0.05 * s, 0.135, -0.4, 0.006, 0.006)]), 0.012, steps=3)
            hair.tube(on_head([(0.1 * s, 0.03, 0.2, 0.02, 0.026), (0.1 * s, 0.05, 0.1, 0.03, 0.036), (0.07 * s, 0.09, 0.05, 0.028, 0.03)]), 0.02)
            hair.tube(on_head([(0.004 * s, 0.142, 0.122, 0.013, 0.015), (0.05 * s, 0.14, 0.104, 0.016, 0.017),
                               (0.11 * s, 0.12, 0.05, 0.005, 0.005)]), 0.01, steps=3)
    if kind in ("viking", "wizard"):
        long = -0.34 if kind == "wizard" else -0.12
        for k in range(7):
            x = -0.084 + 0.028 * k
            low = long * (1 - (x / 0.11) ** 2) + rng.uniform(-0.02, 0.02)
            y = 0.105 - 3.2 * x * x
            hair.tube(on_head([(x, y - 0.015, 0.075, 0.024, 0.026), (x * 0.95, y + 0.03, 0.02, 0.026, 0.026),
                               (x * 0.7, y + 0.04, low * 0.55, 0.022, 0.022), (x * 0.4, y + 0.045, low, 0.006, 0.006)]), 0.014, steps=3)
        for s in (-1, 1):
            hair.tube(on_head([(0.092 * s, 0.03, 0.19, 0.014, 0.02), (0.09 * s, 0.05, 0.1, 0.022, 0.03), (0.06 * s, 0.09, 0.05, 0.022, 0.024)]), 0.02)
            hair.tube(on_head([(0.004 * s, 0.137, 0.122, 0.009, 0.011), (0.04 * s, 0.132, 0.108, 0.011, 0.012),
                               (0.085 * s, 0.115, 0.07, 0.004, 0.004)]), 0.01, steps=3)
    return hair


def pointed_hat(part, mat, band):
    part.tube(on_head([(0, 0, 0.265, 0.31, 0.31), (0, 0, 0.275, 0.3, 0.3), (0, 0, 0.29, 0.165, 0.178),
                       (0, 0, 0.42, 0.13, 0.14), (0.02, -0.04, 0.6, 0.078, 0.078), (0.05, -0.15, 0.76, 0.034, 0.034),
                       (0.075, -0.25, 0.77, 0.004, 0.004)]), sides=16, steps=3, mat=mat, around=1)
    part.tube(on_head([(0, 0, 0.292, 0.169, 0.182), (0, 0, 0.32, 0.165, 0.176), (0, 0, 0.35, 0.153, 0.165)]),
              sides=16, steps=1, mat=band, around=1)


def headgear(kind, part, rng):
    if kind == "islander_man":  # wieniec z liści
        for k in range(16):
            a = 2 * pi * k / 16
            x, y, tip = sin(a), cos(a), rng.uniform(0.05, 0.1)
            leaf(part, on_head([(0.132 * x - 0.03 * y, 0.148 * y + 0.03 * x - 0.02, 0.275), (0.16 * x, 0.175 * y - 0.02, 0.295),
                                (0.17 * x + 0.05 * y, 0.185 * y - 0.05 * x - 0.02, 0.28 + tip)]), 0.026, "accent")
    if kind == "islander_woman":
        flower(part, (0.142, 0.045, 0.235 + NECK), (1, 0.7, 0.2), 0.055, "cape")
        flower(part, (0.142, 0.0, 0.285 + NECK), (1, 0.1, 0.6), 0.04, "cape")
    if kind == "islander_warrior":  # hełm z grzebieniem z piór (mahiole)
        part.tube(on_head([(0, -0.015, 0.232, 0.142, 0.163), (0, -0.015, 0.3, 0.138, 0.157), (0, -0.01, 0.37, 0.088, 0.1),
                           (0, -0.01, 0.4, 0.012, 0.012)]), sides=14, steps=3, mat="cape", around=1)
        crest = [(0, 0.165, 0.27, 0.02, 0.03), (0, 0.15, 0.38, 0.026, 0.055), (0, 0.03, 0.45, 0.028, 0.065),
                 (0, -0.12, 0.4, 0.028, 0.06), (0, -0.185, 0.25, 0.02, 0.035), (0, -0.19, 0.16, 0.008, 0.012)]
        part.tube(on_head(crest), sides=8, steps=4, mat="metal", around=1)
    if kind == "elf":  # cienki diadem z kamieniem
        loop = [(0.135 * sin(a), 0.151 * cos(a) - 0.016, 0.268 + 0.012 * cos(a), 0.0055, 0.008) for a in (2 * pi * k / 20 for k in range(21))]
        part.tube(on_head(loop), sides=5, steps=1, mat="metal", around=1)
        part.tube(on_head([(0, 0.137, 0.256, 0.002, 0.002), (0, 0.141, 0.28, 0.012, 0.009), (0, 0.137, 0.306, 0.002, 0.002)]), sides=6, steps=1, mat="cape")
    if kind == "elf_woman":  # wianek z liści i kwiatów
        for k in range(14):
            a = 2 * pi * k / 14
            x, y = sin(a), cos(a)
            leaf(part, on_head([(0.133 * x, 0.15 * y - 0.02, 0.285), (0.15 * x + 0.02 * y, 0.168 * y - 0.02 * x - 0.02, 0.3),
                                (0.155 * x + 0.05 * y, 0.172 * y - 0.05 * x - 0.02, 0.3 + rng.uniform(0.02, 0.05))]), 0.018, "accent")
        for a in (-0.9, -0.5, 0.5, 0.9):
            flower(part, (0.142 * sin(a), 0.158 * cos(a) - 0.018, 0.293 + NECK), (sin(a), cos(a), 0.3), 0.027, "white")
    if kind == "dwarf_smith":  # okrągły hełm z grzebieniem i okuciem
        part.tube(on_head([(0, -0.01, 0.23, 0.146, 0.164), (0, -0.01, 0.3, 0.142, 0.158), (0, -0.008, 0.375, 0.092, 0.104),
                           (0, -0.005, 0.415, 0.012, 0.012)]), sides=16, steps=3, mat="metal", around=1)
        part.tube(on_head([(0, -0.01, 0.222, 0.152, 0.17), (0, -0.01, 0.243, 0.158, 0.176), (0, -0.01, 0.264, 0.152, 0.17)]),
                  sides=16, steps=1, mat="wood", around=1)
        part.tube(on_head([(0, 0.158, 0.25, 0.014, 0.012), (0, 0.142, 0.33, 0.014, 0.014), (0, 0.06, 0.415, 0.014, 0.014), (0, -0.08, 0.41, 0.014, 0.014),
                           (0, -0.17, 0.29, 0.014, 0.014)]), sides=6, steps=2, mat="wood", around=1)
    if kind.startswith("sailor"):  # pilotka z klapkami na uszy i gogle na czole
        part.tube(on_head([(0, -0.014, 0.212, 0.142, 0.158), (0, -0.014, 0.28, 0.143, 0.16), (0, -0.012, 0.36, 0.1, 0.113), (0, -0.01, 0.395, 0.01, 0.01)]),
                  sides=16, steps=3, mat="leather", around=1)
        for s in (-1, 1):
            part.tube(on_head([(0.124 * s, -0.015, 0.25, 0.024, 0.075), (0.128 * s, -0.005, 0.15, 0.018, 0.062), (0.112 * s, 0.015, 0.06, 0.012, 0.025)]),
                      sides=8, steps=2, mat="leather", around=1)
            part.tube(on_head([(0.05 * s, 0.135, 0.29, 0.044, 0.038), (0.052 * s, 0.17, 0.3, 0.04, 0.034)]), sides=10, steps=1, mat="metal", around=1)
            part.tube(on_head([(0.051 * s, 0.165, 0.299, 0.03, 0.026), (0.052 * s, 0.175, 0.302, 0.028, 0.024)]), sides=10, steps=1, mat="eye", around=1)
        part.tube(on_head([(0.146 * sin(2 * pi * k / 16), -0.014 + 0.162 * cos(2 * pi * k / 16), 0.285, 0.008, 0.014) for k in range(17)]), sides=5, steps=1, mat="wood")
    if kind == "wizard":
        pointed_hat(part, "cape", "metal")
    if kind == "viking":  # hełm z rogami i nosalem
        part.tube(on_head([(0, -0.01, 0.23, 0.144, 0.162), (0, -0.01, 0.29, 0.141, 0.158), (0, -0.008, 0.365, 0.092, 0.104),
                           (0, -0.005, 0.41, 0.012, 0.012)]), sides=16, steps=3, mat="metal", around=1)
        part.tube(on_head([(0, -0.01, 0.222, 0.15, 0.168), (0, -0.01, 0.243, 0.156, 0.174), (0, -0.01, 0.264, 0.15, 0.168)]),
                  sides=16, steps=1, mat="leather", around=1)
        part.tube(on_head([(0, 0.158, 0.25, 0.017, 0.007), (0, 0.17, 0.2, 0.015, 0.006), (0, 0.174, 0.16, 0.01, 0.005)]), sides=6, steps=1, mat="metal")
        for s in (-1, 1):
            part.tube(on_head([(0.12 * s, -0.01, 0.29, 0.042, 0.042), (0.22 * s, 0.0, 0.31, 0.036, 0.036),
                               (0.285 * s, 0.02, 0.4, 0.022, 0.022), (0.275 * s, 0.04, 0.52, 0.003, 0.003)]), sides=8, steps=3, mat="accent", around=1)


def braid_rings(woman):
    """Metalowe obrączki na warkoczach krasnoludów."""
    rings, (x, y, z, r) = Part("Rings"), (0.12, 0.12, -0.3, 0.025) if woman else (0.05, 0.139, -0.31, 0.03)
    for s in (-1, 1):
        rings.tube(on_head([(x * s, y, z + 0.018, r, r), (x * s, y, z - 0.018, r, r)]), sides=8, steps=1, mat="metal", around=1)
    return rings


def weapon(kind, skin):
    x, y, z = GRIP
    held = Part("Held")
    if kind == "islander_warrior":
        held.tube([(x, -0.98, z, 0.013, 0.013), (x, 1.05, z, 0.013, 0.013)], sides=6, steps=1, mat="wood")
        held.tube([(x, 1.0, z, 0.017, 0.017), (x, 1.1, z, 0.045, 0.014), (x, 1.36, z, 0.003, 0.003)], sides=6, steps=2, mat="accent")
        skin.part(held, "Upright", place)
    if kind == "wizard":  # sękaty kostur z kryształem
        held.tube([(x, -1.0, z, 0.015, 0.015), (x + 0.012, -0.5, z, 0.019, 0.019), (x, 0, z, 0.016, 0.016),
                   (x - 0.012, 0.4, z + 0.01, 0.021, 0.021), (x, 0.72, z, 0.026, 0.026)], sides=7, steps=3, mat="wood", around=1)
        for a in (0.3, 2.4, 4.5):
            c, s = cos(a), sin(a)
            held.tube([(x, 0.7, z, 0.017, 0.017), (x + 0.085 * c, 0.79, z + 0.085 * s, 0.014, 0.014),
                       (x + 0.05 * c, 0.95, z + 0.05 * s, 0.004, 0.004)], sides=6, steps=3, mat="wood")
        held.tube([(x, 0.74, z, 0.006, 0.006), (x, 0.83, z, 0.052, 0.052), (x, 0.95, z, 0.004, 0.004)], sides=6, steps=1, mat="accent")
        skin.part(held, "Upright", place)
    if kind == "dwarf_smith":  # młot kowalski
        held.tube([(x, -0.14, z, 0.014, 0.014), (x, 0.46, z, 0.014, 0.014)], sides=6, steps=1, mat="wood")
        held.tube([(x, 0.4, z - 0.12, 0.05, 0.05), (x, 0.4, z - 0.1, 0.058, 0.058), (x, 0.4, z + 0.1, 0.058, 0.058), (x, 0.4, z + 0.12, 0.05, 0.05)],
                  sides=8, steps=1, mat="metal", around=1)
        skin.part(held, "ForearmR", place)
    if kind == "viking":
        held.tube([(x, -0.16, z, 0.013, 0.013), (x, 0.2, z, 0.015, 0.015), (x, 0.52, z, 0.014, 0.014)], sides=6, steps=2, mat="wood")
        held.tube([(x, 0.45, z - 0.03, 0.016, 0.03), (x, 0.45, z + 0.05, 0.016, 0.035), (x, 0.45, z + 0.11, 0.01, 0.075),
                   (x, 0.44, z + 0.17, 0.002, 0.12)], sides=8, steps=2, mat="metal")
        skin.part(held, "ForearmR", place)
        shield = Part("Shield")  # na przedramieniu, od zewnątrz
        h, c = -0.4, 0.075
        shield.tube([(c, 0, h, 0.3, 0.3), (c + 0.03, 0, h, 0.29, 0.29), (c + 0.055, 0, h, 0.12, 0.12)], sides=18, steps=1, mat="tunic", around=1)
        shield.tube([(c - 0.008, 0, h, 0.315, 0.315), (c + 0.034, 0, h, 0.315, 0.315), (c + 0.036, 0, h, 0.265, 0.265)],
                    sides=18, steps=1, mat="metal", around=1)
        shield.ball((c + 0.055, 0, h), 0.06, "metal")
        skin.part(shield, "ForearmR", place).mirrored("ForearmL", keep=False)


# --- składanie -----------------------------------------------------------------
def person(kind):
    start(SLOTS)
    rng = random.Random(kind)
    bare, woman = kind.startswith("islander"), kind.endswith("woman")
    folk = kind.split("_")[0] if kind.startswith(("elf", "dwarf")) else "human"
    fist = kind in ("viking", "wizard", "islander_warrior", "dwarf_smith")
    bones = {"Hips": (None, (0, 0, HIP)), "Torso": ("Hips", (0, 0, HIP)), "Head": ("Torso", (0, 0, NECK)),
             "Cape": ("Torso", (0, -0.1, 1.38))}
    for side, s in (("R", 1), ("L", -1)):
        elbow = place([(0, 0, -ELBOW)])[0]
        bones |= {"Arm" + side: ("Torso", (SHOULDER[0] * s, 0, SHOULDER[2])),
                  "Forearm" + side: ("Arm" + side, (elbow[0] * s, elbow[1], elbow[2])),
                  "Thigh" + side: ("Hips", (0.088 * s, 0, HIP)), "Shin" + side: ("Thigh" + side, (0.096 * s, 0, KNEE))}
    if kind in ("wizard", "islander_warrior"):  # ta kość mówi grze, że broń trzyma się pionowo
        bones["Upright"] = ("ForearmR", place([GRIP])[0])
    skin = Skin("Rider", bones)
    if folk == "dwarf":
        skin.warp = dwarf_warp
    weigh, soft = human(skin), human(skin, cloth=0.12, legs=0.6)
    trunk = Tube([(0, 0, 0.7, 0.15, 0.1), (0, 0, 1.1, 0.13, 0.1), (0, 0, 1.4, 0.1, 0.08)], 2)
    skull = Tube([(0, 0, 1.38, 0.05, 0.05), (0, 0.01, 1.6, 0.11, 0.11), (0, 0, 1.8, 0.05, 0.05)], 2)
    limbs = [ARM, Mirror(ARM), LEG, Mirror(LEG)]

    hair = hair_shape(kind, rng)
    if bare:
        body = torso_shape(woman)
        body.add(LEG, 0.05, both=True).add(ARM, 0.05, both=True)
        add_head(body, woman)
        add_hand(body, fist)
        add_foot(body)
        skin.shape(body, "skin", weigh, [(is_head, 1450), (is_hand, 640), (rest, 1500)], 0.0075,
                   [trunk, skull, *limbs], hidden_by=[hair], tint=lips)
    else:
        head = Shape().ball((0, -0.012, 1.36), (0.1, 0.07, 0.06))
        add_head(head, woman, folk)
        skin.shape(head, "skin", weigh, [(everything, 1450 if folk == "elf" else 1300)], 0.0065, [skull], hidden_by=[hair], tint=lips)
        robe = kind == "wizard" or woman  # długa szata zamiast tuniki
        tunic = torso_shape(woman, puff=0.016, dressed=True)
        sleeve = 0.05 if kind in ("wizard", "elf_woman") else 0.018
        tunic.add(limb([(0, 0, 0.03, 0.07, 0.076), (0, 0, -0.1, 0.064, 0.07), (0, -0.002, -ELBOW, 0.054, 0.06),
                        (0, 0, -0.4, 0.046 + sleeve * 0.5, 0.05 + sleeve), (0, 0, -0.45, 0.044 + sleeve * 0.7, 0.05 + sleeve * 1.5)]), 0.06, both=True)
        skirt_inside = Shape().ball((0, 0, 1.0), (0.5, 0.5, 0.2))
        skin.shape(tunic, "tunic", weigh, [(everything, 1150)], 0.01, [trunk, ARM, Mirror(ARM)])
        gloves = Shape()
        add_hand(gloves, fist, 0.003)
        gloves.add(limb([(0, 0, -0.36, 0.05, 0.054), (0, 0, -0.38, 0.049, 0.053), (0, 0, -0.49, 0.031, 0.036)]), 0.02, both=True)
        skin.shape(gloves, "leather", weigh, [(everything, 620)], 0.0075, [ARM, Mirror(ARM)])
        if not woman:  # pod suknią nóg nie widać
            legs = Shape().add(LEG, 0.05, both=True)
            legs.tube([(0.088, 0, 0.9, 0.05, 0.05), (0.09, 0, 0.8, 0.07, 0.07)], both=True)
            skin.shape(legs, "trousers", weigh, [(everything, 330)], 0.011, [LEG, Mirror(LEG)], hidden_by=[skirt_inside], hide=0.0)
        boots = Shape()
        boots.tube([(0.098, -0.012, 0.365, 0.069, 0.078), (0.099, -0.014, 0.34, 0.07, 0.079), (0.099, -0.015, 0.22, 0.057, 0.064),
                    (0.1, -0.012, 0.1, 0.05, 0.056)], both=True)
        add_foot(boots, 0.013)
        # Buty kobiet ruszają się razem z suknią, więc nie przebijają jej w biegu.
        skin.shape(boots, "leather", soft if woman else weigh, [(everything, 560)], 0.01, [LEG, Mirror(LEG)])

    skin.shape(hair, "hair", human(skin, long_hair=True) if woman or kind == "wizard" or folk != "human" else (lambda p: np.tile(skin.only("Head"), (len(p), 1))),
               [(everything, 1000 if fist or woman or folk != "human" else 800)], 0.0075, [skull])
    face = Part("Face")
    eyes(face)
    brows(face, 0.014 if kind in ("wizard", "dwarf", "dwarf_smith") else 0.008)
    headgear(kind, face, rng)
    skin.part(face, "Head")
    if folk == "dwarf":
        skin.part(braid_rings(woman), human(skin, long_hair=True))

    # Dół ubrania idzie trochę za nogami, więc nie przebijają go kolana.
    if bare:
        low = 0.3 if woman else 0.5
        hip = 0.172 if woman else 0.16
        skirt = Shape().tube([(0, 0, low - 0.15, hip + 0.065, 0.185), (0, 0, 0.7, hip + 0.045, 0.165), (0, 0, 0.87, hip + 0.02, 0.14), (0, 0, 0.94, hip + 0.004, 0.128)])
        skirt.add(Below(low), 0.015, cut=True)
        skin.shape(skirt, "tunic", soft, [(everything, 260)], 0.02, [trunk])
        details = Part("Leaves")
        for k in range(30):
            a = 2 * pi * (k + rng.uniform(-0.25, 0.25)) / 30
            x, y = sin(a), cos(a)
            tip = low + rng.uniform(-0.03, 0.12) + (0.06 if k % 2 else 0)
            out, turn = 0.075 + rng.uniform(0, 0.03), rng.uniform(-0.05, 0.05)
            leaf(details, [((hip + 0.02) * x, 0.142 * y, 0.91), ((hip + 0.045) * x, 0.17 * y, 0.72),
                           ((hip + out) * x + turn * y, (0.12 + out) * y - turn * x, tip)], rng.uniform(0.02, 0.028), "accent")
        skin.part(details, soft)
        flowers = Part("Flowers")
        garland(flowers, 0.925, hip + 0.024, 0.146, 16, 0.036, ["cape", "accent"], rng=rng)
        garland(flowers, 1.385, 0.112, 0.095, 17, 0.04, ["cape", "metal", "cape"], y=0.012, drop=0.13, rng=rng)
        skin.part(flowers, "Torso")
        band = Part("Band")
        for k in range(7):
            a = 2 * pi * k / 7
            flower(band, (0.033 * cos(a), 0.037 * sin(a), -0.475), (cos(a), sin(a), 0), 0.017, ["cape", "accent"][k % 2])
        skin.part(band, "ForearmR", place)
        if not fist:
            skin.mirrored("ForearmL")
        if woman:
            top = Shape().tube([(0, 0.006, 1.135, 0.124, 0.102), (0, 0.008, 1.2, 0.146, 0.118), (0, 0.0, 1.25, 0.15, 0.108)])
            top.ball((0.06, 0.09, 1.2), (0.06, 0.047, 0.052), 0.04, both=True)
            skin.shape(top, "tunic", weigh, [(everything, 320)], 0.01, [trunk])
    else:
        if kind == "elf_woman":
            hem = [(0, 0, -0.05, 0.27, 0.25), (0, 0, 0.4, 0.2, 0.175), (0, 0, 0.75, 0.178, 0.148), (0, 0, 0.98, 0.145, 0.112)]
        elif robe:
            hem = [(0, 0, -0.05, 0.315, 0.285), (0, 0, 0.4, 0.235, 0.2), (0, 0, 0.75, 0.178, 0.148), (0, 0, 0.98, 0.15, 0.115)]
        else:
            hem = [(0, 0, 0.5, 0.245, 0.205), (0, 0, 0.75, 0.205, 0.168), (0, 0, 0.9, 0.17, 0.136), (0, 0, 1.0, 0.148, 0.112)]
        skirt = Shape().tube(hem)
        for k in range(9):  # fałdy
            a = 2 * pi * (k + rng.uniform(-0.2, 0.2)) / 9
            x, y, (_, _, z0, r0, d0), (_, _, z1, r1, d1) = sin(a), cos(a), hem[0], hem[-1]
            skirt.tube([(r0 * 0.96 * x, d0 * 0.96 * y, z0 + 0.01, 0.03, 0.03), (r1 * 0.9 * x, d1 * 0.9 * y, z1 - 0.1, 0.012, 0.012)], 0.03, steps=3)
        skirt.add(Below(0.05 if robe else 0.6), 0.015, cut=True)
        skin.shape(skirt, "tunic", soft, [(everything, 560 if robe else 380)], 0.014, [trunk])
        belt = Part("Belt")
        belt.tube([(0, 0, 0.965, 0.158, 0.126), (0, 0, 0.985, 0.163, 0.13), (0, 0, 1.015, 0.161, 0.128), (0, 0, 1.03, 0.153, 0.121)],
                  sides=18, steps=1, mat="leather", around=2)
        belt.tube([(0.03, 0.128, 0.965, 0.018, 0.008), (0.045, 0.146, 0.86, 0.017, 0.006), (0.05, 0.155, 0.78, 0.012, 0.005)],
                  sides=6, steps=2, mat="leather")
        belt.tube([(-0.026, 0.132, 0.998, 0.006, 0.024), (0.026, 0.132, 0.998, 0.006, 0.024)], sides=6, steps=1, mat="metal")
        skin.part(belt, "Torso")
        if robe:
            trim = Part("Trim")
            wide, deep = hem[0][3], hem[0][4]
            trim.tube([(0, 0, 0.03, wide + 0.003, deep + 0.003), (0, 0, 0.055, wide + 0.01, deep + 0.01), (0, 0, 0.1, wide - 0.007, deep - 0.007)], sides=22, steps=1, mat="metal", around=1)
            skin.part(trim, soft)
        if kind == "wizard":
            mantle = Shape().tube([(0, -0.01, 1.27, 0.215, 0.155), (0, -0.012, 1.34, 0.19, 0.13), (0, -0.014, 1.41, 0.1, 0.09)])
            skin.shape(mantle, "cape", weigh, [(everything, 360)], 0.012, [trunk])
        if kind == "elf":  # liście na brzegu tuniki i na ramionach
            details = Part("Leaves")
            for k in range(12):
                a = 2 * pi * (k + 0.5) / 12
                x, y = sin(a), cos(a)
                tip = 0.6 if k % 2 else 0.54
                leaf(details, [(0.164 * x, 0.132 * y, 0.96), (0.206 * x, 0.17 * y, 0.78), (0.25 * x, 0.21 * y, tip)], 0.058, "accent")
            skin.part(details, soft)
            pads = Part("Pads")
            for s in (-1, 1):
                for k, (y, tip) in enumerate(((0.07, 0.075), (0.0, 0.0), (-0.06, -0.065))):
                    leaf(pads, [(0.09 * s, y * 0.6, 1.412), (0.18 * s, y * 0.9, 1.407 - 0.014 * abs(k - 1)), (0.25 * s, tip, 1.33)], 0.058, "accent")
            skin.part(pads, "Torso")
        if kind == "dwarf_smith":  # skórzany fartuch
            apron, rows, cols = Part("Apron"), 5, 8
            for j in range(rows + 1):
                z = 0.6 + 0.37 * j / rows
                r = np.interp(z, (0.6, 0.75, 0.9, 1.0), (0.236, 0.21, 0.177, 0.158))
                for i in range(cols + 1):
                    a = -1.0 + 2.0 * i / cols
                    apron.verts.append(np.array((r * sin(a), r * 0.84 * cos(a) + 0.012, z)))
            for j in range(rows):
                for i in range(cols):
                    a = j * (cols + 1) + i
                    ids, uv = [a + 1, a, a + cols + 1, a + cols + 2], [((i + 1) / 8, j / 5), (i / 8, j / 5), (i / 8, (j + 1) / 5), ((i + 1) / 8, (j + 1) / 5)]
                    apron.face(ids, uv, "leather")
                    apron.face(ids[::-1], uv[::-1], "leather")
            skin.part(apron, soft)
        if kind.startswith("sailor"):  # futrzany kołnierz kurtki i długi szalik
            collar, loop = fur(1.365, 0.125, 0.09, 0.034, 22, rng, y=-0.01, drop=0.03)
            skin.shape(collar, "accent", weigh, [(everything, 420)], 0.01, [loop], around=1)
            scarf = Part("Scarf")
            scarf.tube([(0.082 * sin(2 * pi * k / 14), 0.012 + 0.084 * cos(2 * pi * k / 14), 1.425 + 0.008 * sin(4 * pi * k / 14), 0.03, 0.034) for k in range(15)],
                       sides=7, steps=1, mat="cape", around=1)
            scarf.tube([(-0.05, 0.085, 1.42, 0.036, 0.02), (-0.075, 0.15, 1.3, 0.04, 0.014), (-0.08, 0.165, 1.12, 0.042, 0.012), (-0.07, 0.17, 0.98, 0.045, 0.01)],
                       sides=8, steps=3, mat="cape", around=1)
            scarf.tube([(0.05, -0.07, 1.42, 0.036, 0.02), (0.075, -0.17, 1.33, 0.042, 0.014), (0.1, -0.25, 1.17, 0.046, 0.012), (0.09, -0.27, 1.0, 0.048, 0.01)],
                       sides=8, steps=3, mat="cape", around=1)
            skin.part(scarf, "Torso")
        if folk == "dwarf":
            for s in (1, -1):
                cuff, loop = fur(0.345, 0.066, 0.074, 0.02, 12, rng, x=0.098 * s, y=-0.012)
                skin.shape(cuff, "accent", weigh, [(everything, 150)], 0.008, [loop], around=1)
        if kind == "viking":
            collar, loop = fur(1.365, 0.15, 0.1, 0.045, 30, rng, y=-0.01, drop=0.05, droop=0.06)
            skin.shape(collar, "accent", weigh, [(everything, 800)], 0.009, [loop], around=1)
            for s in (1, -1):
                cuff, loop = fur(0.345, 0.066, 0.074, 0.02, 12, rng, x=0.098 * s, y=-0.012)
                skin.shape(cuff, "accent", weigh, [(everything, 150)], 0.008, [loop], around=1)
    if kind in ("rider", "viking", "islander_warrior", "elf", "dwarf"):
        cloak = Part("Cape")
        cape(cloak)

        def hang(p):
            w = skin.blank(p)
            w["Cape"] = smooth(1.36, 1.0, p[:, 2])
            w["Torso"] = 1 - w["Cape"]
            return skin.pack(w)
        skin.part(cloak, hang)
    weapon(kind, skin)
    skin.build()
    export(MODELS / f"{kind}.glb")


if __name__ == "__main__":
    for kind in KINDS:
        if kind in ONLY:
            person(kind)
