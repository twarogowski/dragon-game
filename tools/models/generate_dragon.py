"""Buduje model smoka: jedną ciągłą skórę na szkielecie, i zapisuje assets/models/dragon.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_dragon.py

Smok patrzy w stronę +Y Blendera, czyli -Z w Godocie. Stopy są na wysokości 0.
Nazwy materiałów (scales, belly, membrane, horn, eye) podmienia w grze DragonSkin.
Wymiary tułowia i czaszki muszą pasować do siodła i zbroi z generate_shop.py.
"""

import random
import sys
from math import atan2, cos, pi, sin
from pathlib import Path

import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, export, start  # noqa: E402
from skin import Mirror, Shape, Skin, Tube, smooth  # noqa: E402

start(["scales", "belly", "membrane", "horn", "eye"])
rng = random.Random("smok")

NECK_END = (0, 3.05, 2.95)
JAW = (0, 3.25, 2.83)
SHOULDER = np.array((0.5, 0.75, 2.08))
WRIST = np.array((2.45, 1.25, 2.4))
INNER_TIP = np.array((2.25, -1.0, 2.08))  # wspólny punkt błony ramienia i dłoni
TAIL_START, TAIL_STEP, TAIL_BONES = -1.75, 0.84, 5
HIPS = {"Front": (0.5, 0.95, 1.4), "Back": (0.45, -0.95, 1.42)}
KNEES = {"Front": (0.66, 0.66, 0.82), "Back": (0.68, -0.6, 0.84)}

bones = {"Body": (None, (0, 0, 1.45)), "Head": ("Body", NECK_END), "Jaw": ("Head", JAW)}
for i in range(1, TAIL_BONES + 1):
    bones[f"Tail{i}"] = (f"Tail{i - 1}" if i > 1 else "Body", (0, TAIL_START - TAIL_STEP * (i - 1), 1.45))
for side, s in (("R", 1), ("L", -1)):
    bones["Wing" + side] = ("Body", (SHOULDER[0] * s, *SHOULDER[1:]))
    bones["Hand" + side] = ("Wing" + side, (WRIST[0] * s, *WRIST[1:]))
    for pair in ("Front", "Back"):
        x, y, z = HIPS[pair]
        bones[f"Leg{pair}{side}"] = ("Body", (x * s, y, z))
        x, y, z = KNEES[pair]
        bones[f"Shin{pair}{side}"] = (f"Leg{pair}{side}", (x * s, y, z))
skin = Skin("Dragon", bones)

# --- osie: wokół nich układa się tekstura łusek i dzielą się wagi --------------------
SPINE = [(0, -5.95, 1.45, 0.035, 0.035), (0, -4.9, 1.45, 0.1, 0.105), (0, -3.8, 1.45, 0.175, 0.19), (0, -2.7, 1.45, 0.26, 0.28),
         (0, -1.85, 1.45, 0.36, 0.38), (0, -1.2, 1.45, 0.52, 0.54), (0, -0.45, 1.44, 0.63, 0.64), (0, 0.45, 1.5, 0.76, 0.79),
         (0, 1.2, 1.68, 0.63, 0.68), (0, 1.85, 2.02, 0.42, 0.46), (0, 2.4, 2.46, 0.31, 0.34), (0, 2.85, 2.82, 0.26, 0.28), (0, 3.1, 2.98, 0.25, 0.26)]
trunk = Tube(SPINE, 4)
skull = Tube([(0, 2.95, 2.95, 0.24, 0.24), (0, 3.3, 3.06, 0.34, 0.3), (0, 3.8, 3.01, 0.23, 0.18), (0, 4.45, 2.96, 0.13, 0.1)], 3)
wing = Tube([(0.36, 0.7, 1.96, 0.24, 0.24), (0.85, 0.72, 2.16, 0.15, 0.16), (1.4, 0.6, 2.32, 0.105, 0.115),
             (1.95, 0.9, 2.38, 0.085, 0.09), (*WRIST, 0.085, 0.085)], 4)
legs = {
    "Front": Tube([(0.42, 1.0, 1.5, 0.27, 0.34), (0.58, 0.88, 1.15, 0.2, 0.26), (*KNEES["Front"], 0.135, 0.15),
                   (0.67, 0.78, 0.5, 0.1, 0.115), (0.67, 0.9, 0.2, 0.09, 0.09), (0.68, 1.02, 0.12, 0.14, 0.085)], 4),
    "Back": Tube([(0.36, -1.02, 1.5, 0.3, 0.42), (0.58, -0.82, 1.12, 0.23, 0.33), (*KNEES["Back"], 0.16, 0.19),
                  (0.68, -0.98, 0.56, 0.105, 0.125), (0.68, -1.14, 0.4, 0.085, 0.1), (0.68, -1.0, 0.18, 0.09, 0.09), (0.69, -0.86, 0.12, 0.145, 0.085)], 4),
}


# --- wagi kości ----------------------------------------------------------------------
def weigh(p):
    w = skin.blank(p)
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    mine = np.stack([x, y, z], 1)
    left = np.ones(len(p))

    along = (p[:, 1:] - np.array(NECK_END[1:])) @ np.array((0.78, 0.62))
    w["Head"] = smooth(-0.55, 0.12, along) * (y > 2)
    left -= w["Head"]

    share = left * (y < 0)
    for i in range(TAIL_BONES, 0, -1):
        at = TAIL_START - TAIL_STEP * (i - 1)
        part = smooth(at + 0.4, at - 0.4, y)
        w[f"Tail{i}"] = share * part
        share = share * (1 - part)
    left -= sum(w[f"Tail{i}"] for i in range(1, TAIL_BONES + 1))

    body = trunk(mine)
    for pair, sign in (("Front", 1), ("Back", -1)):
        near = smooth(-0.1, 0.18, body - legs[pair](mine)) * (y * sign > 0)
        hip, knee = HIPS[pair][2], KNEES[pair][2]
        leg = np.maximum(near * smooth(hip + 0.12, hip - 0.4, z), (z < 0.78) * (x > 0.25)) * (y * sign > 0) * (y > -1.8)
        shin = smooth(knee + 0.12, knee - 0.12, z)
        for side, here in (("R", p[:, 0] > 0), ("L", p[:, 0] <= 0)):
            w[f"Leg{pair}{side}"] = left * leg * (1 - shin) * here
            w[f"Shin{pair}{side}"] = left * leg * shin * here
        left = left * (1 - leg)

    out = smooth(0.5, 1.0, x + 0.35 * (z - 2.0)) * (z > 1.6) * (y < 1.9) * (y > -1.6)
    edge = atan2(INNER_TIP[1] - WRIST[1], INNER_TIP[0] - WRIST[0])
    turn = (np.arctan2(y - WRIST[1], x - WRIST[0]) - edge + pi) % (2 * pi) - pi
    fan = smooth(-0.3, 0.3, turn) * (turn < 2.35)
    # Tuż przy nadgarstku dłoń zaczyna się dopiero za stawem.
    bone = smooth(-0.13, 0.13, (mine - WRIST) @ np.array((0.86, 0.5, 0.1)))
    close = smooth(0.35, 0.12, np.linalg.norm(mine - WRIST, axis=1))
    hand = np.where(turn > 2.35, 0, fan) * (1 - close) + bone * close
    for side, here in (("R", p[:, 0] > 0), ("L", p[:, 0] <= 0)):
        w["Wing" + side], w["Hand" + side] = left * out * (1 - hand) * here, left * out * hand * here
    w["Body"] = left * (1 - out)
    return skin.pack(w)


def rigid(at):
    """Cały kolec dostaje wagi z miejsca, w którym wyrasta, więc się nie wygina."""
    one = weigh(np.array([at], float))
    return lambda p: np.repeat(one, len(p), 0)


def spike(root, tip, radius, bend=(0, 0, 0), sides=5, flat=1.0, bone=None):
    root, tip = Vector(root), Vector(tip)
    mid = (root + tip) / 2 + Vector(bend)
    horn = Part("Horn")
    horn.tube([(*root, radius * flat, radius), (*mid, radius * 0.6 * flat, radius * 0.62), (*tip, 0.004, 0.004)], sides=sides, steps=2, mat="horn", around=1)
    skin.part(horn, bone or rigid(root))


# --- ciało: tułów, szyja, głowa, ogon, łapy i ramiona skrzydeł w jednym kawałku ------------
body = Shape().add(trunk)
body.ball((0, 0.75, 1.22), (0.5, 0.75, 0.52), 0.2)  # mostek
body.ball((0.44, 0.92, 1.42), (0.28, 0.42, 0.44), 0.16, both=True)  # łopatki
body.ball((0.36, -0.98, 1.42), (0.33, 0.5, 0.42), 0.16, both=True)  # uda
body.add(wing, 0.22, both=True)
body.ball((1.42, 0.6, 2.31), (0.13, 0.13, 0.12), 0.08, both=True)  # łokieć skrzydła
for pair, leg in legs.items():
    body.add(leg, 0.14, both=True)
    x, y = (0.68, 1.02) if pair == "Front" else (0.69, -0.86)
    for k, dx in enumerate((-0.13, 0.0, 0.13)):  # palce
        body.tube([(x + dx * 0.6, y, 0.1, 0.075, 0.07), (x + dx * 1.15, y + 0.2, 0.115, 0.062, 0.062), (x + dx * 1.45, y + 0.36, 0.055, 0.052, 0.048)],
                  0.05, both=True, steps=3)
    body.tube([(x, y - 0.05, 0.11, 0.06, 0.06), (x, y - 0.24, 0.06, 0.045, 0.042)], 0.05, both=True, steps=2)
# głowa
body.ball((0, 3.22, 3.06), (0.33, 0.4, 0.3), 0.14)
body.tube([(0, 3.45, 3.08, 0.29, 0.23), (0, 3.8, 3.03, 0.22, 0.165), (0, 4.15, 2.995, 0.185, 0.13), (0, 4.42, 2.975, 0.135, 0.1)], 0.12)
body.ball((0.25, 3.2, 2.93), (0.14, 0.24, 0.17), 0.1, both=True)  # mięśnie szczęk
body.tube([(0.13, 3.95, 3.13, 0.03, 0.03), (0.19, 3.65, 3.24, 0.05, 0.045), (0.3, 3.42, 3.31, 0.06, 0.05), (0.33, 3.15, 3.26, 0.045, 0.04)], 0.06, both=True)
body.ball((0.315, 3.5, 3.185), (0.09, 0.125, 0.09), 0.05, both=True, cut=True)  # oczodoły
body.ball((0.1, 4.37, 3.07), (0.055, 0.075, 0.05), 0.05, both=True)
body.ball((0.125, 4.43, 3.085), (0.028, 0.035, 0.022), 0.02, both=True, cut=True)  # nozdrza


def on_head(p):
    return p[:, 1] > 2.9


def under(p):
    """Ujemne na brzuchu: pas od gardła po koniec ogona, węższy przy łapach."""
    middle, tall = (np.interp(p[:, 1], trunk.rings[:, 1], trunk.rings[:, k]) for k in (2, 4))
    level = np.where(p[:, 1] > 2.95, 1.0, (p[:, 2] - middle) / tall + 0.6)
    limb = np.min([leg(np.abs(p) * (1, 0, 0) + p * (0, 1, 1)) for leg in legs.values()], 0)
    return np.maximum(level, 0.12 - limb * 1.2)


charts = [trunk, skull, wing, Mirror(wing), *legs.values(), *(Mirror(leg) for leg in legs.values())]
skin.shape(body, "scales", weigh, [(on_head, 1800), (lambda p: ~on_head(p), 4700)], 0.034, charts, field=under, other="belly",
           around=[3, 2, 2, 2, 2, 2, 2, 2], even=True)

# --- szczęka, język i zęby ----------------------------------------------------------------
jaw = Shape().tube([(0, 3.12, 2.84, 0.2, 0.09), (0, 3.45, 2.8, 0.225, 0.085), (0, 3.85, 2.81, 0.165, 0.065), (0, 4.2, 2.835, 0.12, 0.05), (0, 4.33, 2.85, 0.07, 0.035)])
jaw.tube([(0, 4.2, 2.8, 0.03, 0.03), (0, 4.24, 2.72, 0.012, 0.012)], 0.05)
only_jaw = np.array(skin.only("Jaw"))
skin.shape(jaw, "scales", lambda p: np.tile(only_jaw, (len(p), 1)), [(lambda p: np.ones(len(p), bool), 460)], 0.022, [skull],
           field=lambda p: p[:, 2] - 2.8 - 0.02 * (p[:, 1] - 3.4), other="belly", around=1)
tongue = Part("Tongue")
tongue.tube([(0, 3.3, 2.88, 0.1, 0.02), (0, 3.75, 2.89, 0.085, 0.02), (0, 4.1, 2.9, 0.05, 0.014), (0, 4.2, 2.915, 0.01, 0.006)], sides=6, steps=2, mat="membrane", around=1)
skin.part(tongue, "Jaw")
for s in (-1, 1):
    for k in range(6):
        y = 3.72 + k * 0.125
        x = 0.196 - k * 0.0165
        long = (0.12, 0.085, 0.095, 0.08, 0.15, 0.08)[k]
        spike((x * s, y, 2.93), (x * s * 1.03, y + 0.02, 2.9 - long), 0.027, sides=4, bone="Head")
    for k in range(4):
        x, y = 0.142 - 0.017 * k, 3.79 + k * 0.125
        spike((x * s, y, 2.84), (x * s, y, 2.95 + 0.02 * (k == 3)), 0.022, sides=4, bone="Jaw")

# --- rogi, kolce i oczy ---------------------------------------------------------------------
for s in (-1, 1):
    horn = Part("Horn")
    horn.tube([(0.17 * s, 3.12, 3.24, 0.105, 0.105), (0.25 * s, 2.85, 3.42, 0.085, 0.085), (0.34 * s, 2.45, 3.56, 0.055, 0.055),
               (0.36 * s, 2.05, 3.75, 0.024, 0.024), (0.33 * s, 1.9, 3.88, 0.004, 0.004)], sides=9, steps=3, mat="horn", around=1)
    skin.part(horn, "Head")
    spike((0.29 * s, 3.05, 3.05), (0.62 * s, 2.62, 3.1), 0.075, (0.05 * s, 0.05, 0), bone="Head")
    spike((0.28 * s, 3.08, 2.88), (0.5 * s, 2.72, 2.76), 0.055, (0.03 * s, 0.03, 0), bone="Head")
    spike((0.31 * s, 3.36, 3.33), (0.4 * s, 3.1, 3.45), 0.035, bone="Head")
    eye = Part("Eye")
    eye.ball((0.262 * s, 3.5, 3.18), 0.1, "eye", 0.85)
    skin.part(eye, "Head")
    pupil = Part("Pupil")  # pionowa źrenica
    pupil.tube([(0.333 * s, 3.53, 3.245, 0.006, 0.006), (0.35 * s, 3.53, 3.185, 0.012, 0.02), (0.338 * s, 3.53, 3.12, 0.006, 0.006)], sides=6, steps=2, mat="membrane", around=0)
    skin.part(pupil, "Head")

lengths = np.cumsum([0, *np.linalg.norm(np.diff(trunk.rings[:, :3], axis=0), axis=1)])
for d in np.arange(0.35, lengths[-1] - 0.35, 0.3):  # grzebień od karku po ogon
    ring = np.array([np.interp(d, lengths, trunk.rings[:, k]) for k in range(5)])
    if 0.2 < ring[1] < 1.55:
        continue  # tu siedzi jeździec
    ahead = np.array([np.interp(d + 0.1, lengths, trunk.rings[:, k]) for k in range(3)]) - ring[:3]
    ahead /= np.linalg.norm(ahead)
    up = np.array((0, -ahead[2], ahead[1]))
    size = (0.1 + 0.62 * ring[3] ** 0.8) * rng.uniform(0.85, 1.1) * (1.25 if ring[1] > 1.5 else 0.85)
    root = ring[:3] + up * (ring[4] - 0.03)
    spike(root, root + up * size * 0.85 - ahead * size * 0.75, size * 0.34, tuple(up * size * 0.14), flat=0.42)
arrow = Part("Arrow")
arrow.tube([(0, -5.8, 1.45, 0.05, 0.045), (0, -6.02, 1.45, 0.24, 0.045), (0, -6.2, 1.45, 0.17, 0.045), (0, -6.62, 1.45, 0.005, 0.005)], sides=8, steps=3, mat="horn", around=1)
skin.part(arrow, f"Tail{TAIL_BONES}")
for s in (-1, 1):
    for x, y in ((0.68, 1.02), (0.69, -0.86)):
        for dx in (-0.13, 0.0, 0.13):
            spike(((x + dx * 1.45) * s, y + 0.36, 0.07), ((x + dx * 1.6) * s, y + 0.56, 0.012), 0.042, (0, 0, 0.03))
        spike((x * s, y - 0.24, 0.07), (x * s, y - 0.38, 0.012), 0.034, (0, 0, 0.02))
    spike(((WRIST[0] - 0.02) * s, WRIST[1] + 0.04, WRIST[2] + 0.03), ((WRIST[0] + 0.1) * s, WRIST[1] + 0.42, WRIST[2] + 0.1), 0.055)


# --- błony i palce skrzydeł -------------------------------------------------------------------
def scallop(tips, hub, depth, steps=6):
    """Falista krawędź błony między końcami palców."""
    edge, hub = [], Vector(hub)
    for a, b in zip(tips, tips[1:]):
        for s in range(steps):
            t = s / steps
            p = Vector(a).lerp(Vector(b), t).lerp(hub, depth * sin(pi * t))
            edge.append((*p, sin(pi * t)))
    return [*edge, (*tips[-1], 0.0)]


tips = [WRIST + d for d in ((2.75, -0.35, 0.1), (2.35, -1.55, 0.02), (1.3, -2.3, -0.1))] + [INNER_TIP]
flank = [(1.25, -1.2, 1.9), (0.36, -1.35, 1.72)]
sail = Part("Sail")
sail.membrane(WRIST, scallop([INNER_TIP, *flank], WRIST, 0.13)
              + [(0.5, -0.8, 1.83, 0.3), (0.58, -0.1, 1.95, 0.3), (0.55, 0.62, 2.08, 0.1), (1.4, 0.58, 2.32, 0.0), (1.95, 0.88, 2.38, 0.0)], sag=0.1)
sail.membrane(WRIST, scallop(tips, WRIST, 0.2), sag=0.13)
for i, tip in enumerate(tips):
    way = np.array(tip) - WRIST
    lift = WRIST + way * 0.45 + np.array((0, 0.14 if i == 0 else 0.03, 0.08))
    r = 0.072 - i * 0.008
    sail.tube([(*WRIST, r, r), (*lift, r * 0.62, r * 0.62), (*tip, 0.01, 0.01)], sides=6, steps=5, mat="scales", around=1)
skin.part(sail, weigh)
right = skin.chunks[-1][-1]
skin.mirrored("WingL")
swap = [skin.order.index(b[:-1] + "L" if b.endswith("R") else b[:-1] + "R" if b.endswith("L") else b) for b in skin.order]
skin.chunks[-1] = (*skin.chunks[-1][:-1], right[:, swap])

skin.build()
export(Path(__file__).resolve().parents[2] / "assets" / "models" / "dragon.glb")
