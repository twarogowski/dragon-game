"""Buduje zwierzęta: turtle, seal, bear, wolf, fox, panther, bird, eagle, goose, whale, deer, crocodile,
frog, fish oraz kryształy lodu icecrystals (.glb).

Użycie: blender --background --factory-startup --python tools/models/generate_animals.py [-- nazwa ...]

Każde zwierzę to jedna ciągła skóra na szkielecie (skin.py). Kości, którymi porusza gra: Head, kończyny
Limb1..Limb4 (nieparzyste po prawej), a gdy gatunek je ma, także ich dalsze części Tip1..Tip4 i Tail.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from mathutils import noise

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402
from skin import Mirror, Shape, Skin, Tube, smooth, unit  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
NAMES = ("turtle", "seal", "bear", "wolf", "fox", "panther", "bird", "eagle", "goose", "whale", "deer", "crocodile",
         "frog", "fish", "icecrystals")
ONLY = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else NAMES


class Leg:
    """Kończyna: rura, punkt obrotu, staw w połowie i to, jak szeroko łączy się z tułowiem."""

    def __init__(self, points, pivot, joint=None, fade=0.2, blend=0.05, steps=4):
        self.tube, self.pivot, self.joint = Tube(points, steps), np.array(pivot, float), joint
        self.fade, self.blend = fade, blend
        self.way = unit(np.array(points[-1][:3], float) - self.pivot)


class Animal:
    def __init__(self, name, trunk, head_at, legs, head_way=(0, 1, 0.3), head_wide=0.1, tail=None, tail_wide=0.1, snout=None):
        """legs: kończyny z prawej strony, od przednich. tail: y, za którym zaczyna się ogon.

        snout: punkty od karku do nosa, wokół których układa się sierść na głowie.
        """
        start(["main", "second", "dark", "beak"])
        self.name, self.trunk, self.legs, self.tail, self.tail_wide = name, trunk, legs, tail, tail_wide
        self.head_at, self.head_way, self.head_wide = np.array(head_at, float), unit(np.array(head_way, float)), head_wide
        self.snout = Tube(snout, 3) if snout else None
        middle = trunk.rings[len(trunk.rings) // 2]
        bones = {"Body": (None, (0, 0, float(middle[2]))), "Head": ("Body", tuple(head_at))}
        if tail is not None:
            bones["Tail"] = ("Body", (0, tail, float(np.interp(tail, *trunk_line(trunk)))))
        for i, leg in enumerate(legs):
            for n, s in ((2 * i + 1, 1), (2 * i + 2, -1)):
                bones[f"Limb{n}"] = ("Body", (leg.pivot[0] * s, *leg.pivot[1:]))
                if leg.joint:
                    bones[f"Tip{n}"] = (f"Limb{n}", (leg.joint[0] * s, *leg.joint[1:]))
        self.skin = Skin("Animal", bones)
        self.shape = Shape().add(trunk)
        for leg in legs:
            self.shape.add(leg.tube, leg.blend, both=True)

    def weigh(self, p):
        w, left = self.skin.blank(p), np.ones(len(p))
        mine = np.abs(p) * (1, 0, 0) + p * (0, 1, 1)
        body = self.trunk(mine)
        reach = np.stack([leg.tube(mine) for leg in self.legs])
        for i, leg in enumerate(self.legs):
            along = (mine - leg.pivot) @ leg.way
            # Kończyna rusza tym, co jest bliżej niej niż tułowia i dalej niż jej nasada.
            part = smooth(-leg.fade * 0.25, leg.fade * 0.25, body - reach[i]) * smooth(-0.3 * leg.fade, leg.fade, along)
            part = part * (reach.argmin(0) == i)
            tip = np.zeros(len(p))
            if leg.joint:
                far = unit(leg.tube.rings[-1][:3] - np.array(leg.joint))
                tip = smooth(-leg.fade * 0.4, leg.fade * 0.4, (mine - np.array(leg.joint)) @ far)
            for n, here in ((2 * i + 1, p[:, 0] > 0), (2 * i + 2, p[:, 0] <= 0)):
                w[f"Limb{n}"] = left * part * (1 - tip) * here
                if leg.joint:
                    w[f"Tip{n}"] = left * part * tip * here
            left = left * (1 - part)
        head = smooth(-self.head_wide, self.head_wide, (p - self.head_at) @ self.head_way)
        w["Head"], left = left * head, left * (1 - head)
        if self.tail is not None:
            tail = smooth(self.tail + self.tail_wide, self.tail - self.tail_wide, p[:, 1])
            w["Tail"], left = left * tail, left * (1 - tail)
        w["Body"] = left
        return self.skin.pack(w)

    def layer(self, budgets, cell, shape=None, mat="main", second=None, tint=None, charts=None, around=1, mottled=0.16):
        def coat(p):
            """Nierówny odcień sierści, żeby zwierzę nie wyglądało jak pomalowane jedną farbą."""
            size = 5 * cell
            spots = np.array([noise.noise(tuple(v / (size * 4))) + 0.5 * noise.noise(tuple(v / size)) for v in p])
            return (1 - mottled * (0.5 - spots))[:, None] * (tint(p) if tint else 1)

        if charts is None:
            charts = [self.trunk, self.snout] if self.snout else [self.trunk]
            for leg in self.legs:
                charts += [leg.tube, Mirror(leg.tube)]
        if not isinstance(budgets, list):
            budgets = [(lambda p: np.ones(len(p), bool), budgets)]
        self.skin.shape(shape or self.shape, mat, self.weigh, budgets, cell, charts, field=second, other="second",
                        tint=coat, around=around, even=True)
        return self

    def add(self, part, bone=None, shade=1.0):
        self.skin.part(part, bone or self.weigh)
        self.skin.chunks[-1][5][:, :3] *= shade
        return self

    def save(self):
        self.skin.build()
        export(MODELS / f"{self.name}.glb")


def trunk_line(trunk):
    order = np.argsort(trunk.rings[:, 1])
    return trunk.rings[order, 1], trunk.rings[order, 2]


def under(trunk, level):
    """Jak wysoko punkt leży na tułowiu względem linii brzucha; ujemne pod nią."""
    order = np.argsort(trunk.rings[:, 1])
    rings = trunk.rings[order]

    def field(p):
        middle, tall = (np.interp(p[:, 1], rings[:, 1], rings[:, k]) for k in (2, 4))
        return (p[:, 2] - middle) / tall + level
    return field


def bead(part, at, r, mat, squash=1.0, sides=8, look=(0, 1, 0)):
    """Mała kulka: oko albo nos. Rury idą w stronę look."""
    at, look = np.array(at, float), unit(np.array(look, float))
    part.tube([(*(at - look * r * cos(a)), max(r * sin(a), 0.001) * squash, max(r * sin(a), 0.001))
               for a in (0.0, 0.8, pi / 2, 2.35, pi)], sides=sides, steps=1, mat=mat, around=1)


def eye(part, at, r, iris="dark", look=(0.75, 0.6, 0.15)):
    for s in (-1, 1):
        spot, way = np.array((at[0] * s, at[1], at[2])), unit(np.array((look[0] * s, look[1], look[2])))
        bead(part, spot, r, iris, look=way)
        if iris != "dark":
            bead(part, spot + way * r * 0.5, r * 0.62, "dark", look=way)


def blade(part, points, wide, mat, thin=0.006):
    """Pióro albo płaska płetwa przez kilka punktów."""
    a, *middle, b = points
    part.tube([(*a, wide * 0.6, thin), *((*m, wide, thin) for m in middle), (*b, wide * 0.25, thin * 0.5)], sides=4, steps=1, mat=mat, around=1)


# --- wilk, lis i pantera ----------------------------------------------------------------
def canine(name, h, slim, tail, ear, muzzle, skull, total, cat=False, socks=False):
    """Ta sama budowa, inne proporcje. Kot ma cienki ogon, krótki pysk i okrągłe uszy."""
    q = slim
    puff = 0.3 if cat else 1.0
    head_at = np.array((0, 0.72, h + 0.25))

    def on_head(points):
        return [(*(head_at + np.array((x, y, z)) * skull), *(r * skull for r in radii)) for x, y, z, *radii in points]

    trunk = Tube([(0, -0.55 - 1.02 * tail, h - 0.34, 0.012, 0.012), (0, -0.55 - 0.8 * tail, h - 0.3, 0.085 * tail * puff, 0.085 * tail * puff),
                  (0, -0.55 - 0.45 * tail, h - 0.17, 0.115 * tail * puff, 0.115 * tail * puff), (0, -0.62, h + 0.02, 0.05 * q, 0.055 * q),
                  (0, -0.48, h + 0.02, 0.135 * q, 0.165 * q), (0, -0.12, h + 0.005, 0.148 * q, 0.175 * q), (0, 0.24, h - 0.01, 0.165 * q, 0.225 * q),
                  (0, 0.46, h + 0.07, 0.145 * q, 0.2 * q), (0, 0.62, h + 0.17, 0.12 * q, 0.15 * q), (0, 0.76, h + 0.26, 0.1 * q, 0.115 * q)], 4)
    w = 0.115 * q
    front = Leg([(w * 0.9, 0.37, h - 0.02, 0.07 * q, 0.13 * q), (w * 1.1, 0.33, 0.62 * h, 0.05 * q, 0.068 * q), (w * 1.1, 0.35, 0.34 * h, 0.034 * q, 0.04 * q),
                 (w * 1.1, 0.35, 0.06, 0.032 * q, 0.035 * q)], (w, 0.37, h - 0.02), (w * 1.1, 0.35, 0.36 * h), 0.16)
    rear = Leg([(w * 0.8, -0.42, h - 0.01, 0.085 * q, 0.15 * q), (w * 1.1, -0.35, 0.62 * h, 0.06 * q, 0.095 * q), (w * 1.15, -0.5, 0.33 * h, 0.03 * q, 0.04 * q),
                (w * 1.15, -0.47, 0.06, 0.031 * q, 0.035 * q)], (w, -0.42, h - 0.01), (w * 1.12, -0.42, 0.5 * h), 0.18)
    beast = Animal(name, trunk, head_at - (0, 0.07, 0.03), [front, rear], (0, 0.8, 0.6), 0.09, tail=-0.6, tail_wide=0.12,
                   snout=on_head([(0, -0.12, 0.0, 0.12, 0.12), (0, 0.06, 0.02, 0.12, 0.11), (0, 0.21 + muzzle, -0.03, 0.035, 0.035)]))
    body = beast.shape
    for x, y in ((w * 1.1, 0.35), (w * 1.15, -0.47)):  # łapy z palcami
        for dx in (-0.024, 0.024):
            body.tube([(x + dx * 0.6 * q, y, 0.035, 0.028 * q, 0.028), (x + dx * q, y + 0.085, 0.025, 0.024 * q, 0.02)], 0.02, both=True, steps=2)
    short = 0.55 if cat else 1.0
    body.tube(on_head([(0, -0.08, -0.01, 0.1, 0.11), (0, 0.05, 0.03, 0.122, 0.112), (0, 0.15, 0.015, 0.085, 0.08)]), 0.06)
    body.tube(on_head([(0, 0.13, -0.005, 0.066, 0.062), (0, 0.2 + muzzle * 0.5, -0.025, 0.05 / short**0.5, 0.044), (0, 0.19 + muzzle, -0.03, 0.036 / short**0.5, 0.034)]), 0.04)
    body.ball(head_at + np.array((0.062, 0.13, 0.055)) * skull, np.array((0.03, 0.034, 0.024)) * skull, 0.03, both=True)
    body.ball(head_at + np.array((0.076, 0.165, 0.05)) * skull, np.array((0.022, 0.022, 0.018)) * skull, 0.02, both=True, cut=True)
    if cat:
        body.tube(on_head([(0.068, 0.02, 0.1, 0.038, 0.02), (0.088, 0.015, 0.165, 0.026, 0.013)]), 0.02, both=True, steps=2)
    else:
        body.tube(on_head([(0.066, 0.01, 0.08, 0.05, 0.028), (0.085, 0.005, 0.09 + ear * 0.55, 0.036, 0.018), (0.09, -0.005, 0.1 + ear, 0.008, 0.008)]), 0.03, both=True)
        for z, y, long in ((-0.02, 0.03, 0.17), (-0.07, 0.0, 0.15)):  # futro na policzkach
            body.tube(on_head([(0.075, y + 0.03, z, 0.05, 0.05), (long, y - 0.1, z - 0.05, 0.006, 0.006)]), 0.03, both=True, steps=3)
        for x, y, z in ((0, 0.62, h - 0.03 * q), (0.06, 0.59, h + 0.01), (-0.06, 0.59, h + 0.01), (0.035, 0.52, h - 0.1 * q), (-0.035, 0.52, h - 0.1 * q)):  # kryza na piersi
            body.tube([(x, y - 0.07, z + 0.12, 0.07 * q, 0.07 * q), (x * 1.2, y - 0.01, z, 0.014, 0.014)], 0.06, steps=3)
    belly = under(trunk, 0.35)

    def light(p):
        """Jasny brzuch, pierś, spód pyska i koniec ogona."""
        local = (p - head_at) / skull
        field = np.where(p[:, 1] < -0.5, 1.0, belly(p))
        jaw = (local[:, 2] + 0.035 + 0.12 * np.maximum(np.abs(local[:, 0]) - 0.03, 0)) * 8
        field = np.where(local[:, 1] > -0.02, jaw, field)
        mine = np.abs(p) * (1, 0, 0) + p * (0, 1, 1)
        field = np.maximum(field, (0.035 - np.minimum(front.tube(mine), rear.tube(mine))) * 9)
        field = np.where(p[:, 2] < 0.4 * h, 1.0, field)
        if not cat:
            field = np.where(p[:, 1] < -0.6, (p[:, 1] + 0.55 + 0.76 * tail + 0.02 * np.sin(p[:, 0] * 90)) * 8, field)
        return field

    def tint(p):
        local = (p - head_at) / skull
        shade = 1 - (0.0 if cat else 0.3) * smooth(0.45, 1.0, belly(p) - 0.35) * (local[:, 1] < 0)
        if socks:
            shade = shade * (1 - 0.85 * smooth(0.6 * h, 0.4 * h, p[:, 2]) * (p[:, 1] > -0.58))
        ears = smooth(0.11, 0.17, local[:, 2]) * (local[:, 1] > -0.2) * (0.0 if cat else 0.6)
        return (shade * (1 - ears))[:, None]

    beast.layer([(lambda p: p[:, 1] > 0.68, int(total * 0.36)), (lambda p: p[:, 1] <= 0.68, int(total * 0.5))], 0.0125 * (1.0 if h < 0.6 else 1.15), second=light, tint=tint)
    face = Part("Face")
    bead(face, head_at + np.array((0, 0.2 + muzzle, -0.012)) * skull, 0.023 * skull, "dark", 1.15)
    eye(face, head_at + np.array((0.066, 0.142, 0.05)) * skull, 0.0215 * skull, "beak" if name != "fox" else "dark", (0.62, 0.75, 0.1))
    if not cat:
        for s in (-1, 1):  # ciemne wnętrze ucha
            face.tube(on_head([(0.07 * s, 0.032, 0.1, 0.026, 0.008), (0.088 * s, 0.019, 0.09 + ear * 0.72, 0.012, 0.004)]), sides=5, steps=1, mat="dark")
    beast.add(face, "Head").save()


def bear():
    trunk = Tube([(0, -1.12, 1.02, 0.09, 0.09), (0, -0.98, 1.0, 0.28, 0.32), (0, -0.7, 0.99, 0.4, 0.45), (0, -0.1, 0.97, 0.44, 0.47),
                  (0, 0.45, 1.05, 0.39, 0.46), (0, 0.8, 1.16, 0.3, 0.36), (0, 1.12, 1.29, 0.23, 0.26)], 4)
    front = Leg([(0.27, 0.6, 1.0, 0.18, 0.27), (0.31, 0.58, 0.62, 0.145, 0.17), (0.31, 0.62, 0.3, 0.115, 0.125), (0.31, 0.62, 0.12, 0.115, 0.12)],
                (0.28, 0.6, 0.95), (0.31, 0.6, 0.48), 0.32, 0.12)
    rear = Leg([(0.26, -0.68, 0.98, 0.2, 0.33), (0.31, -0.55, 0.6, 0.17, 0.22), (0.31, -0.72, 0.3, 0.115, 0.13), (0.31, -0.7, 0.12, 0.115, 0.12)],
               (0.28, -0.68, 0.95), (0.31, -0.6, 0.5), 0.32, 0.12)
    beast = Animal("bear", trunk, (0, 1.1, 1.3), [front, rear], (0, 1, 0.3), 0.16, snout=[(0, 1.05, 1.33, 0.24, 0.24), (0, 1.35, 1.36, 0.2, 0.19), (0, 1.8, 1.27, 0.07, 0.07)])
    body = beast.shape
    body.ball((0, 0.42, 1.38), (0.24, 0.32, 0.2), 0.2)  # garb nad łopatkami
    for y in (0.62, -0.7):  # łapy
        body.tube([(0.31, y - 0.04, 0.09, 0.11, 0.085), (0.315, y + 0.14, 0.075, 0.13, 0.07), (0.315, y + 0.22, 0.06, 0.11, 0.05)], 0.05, both=True, steps=2)
    body.tube([(0, 1.1, 1.33, 0.24, 0.24), (0, 1.32, 1.37, 0.215, 0.2), (0, 1.46, 1.33, 0.15, 0.15)], 0.12)
    body.tube([(0, 1.42, 1.29, 0.125, 0.12), (0, 1.62, 1.27, 0.098, 0.09), (0, 1.75, 1.265, 0.075, 0.068)], 0.07)
    body.ball((0.15, 1.24, 1.26), (0.1, 0.13, 0.12), 0.1, both=True)
    body.ball((0.1, 1.45, 1.43), (0.06, 0.05, 0.035), 0.05, both=True)
    body.ball((0.17, 1.17, 1.56), (0.075, 0.038, 0.08), 0.035, both=True)
    body.ball((0.175, 1.215, 1.565), (0.045, 0.025, 0.045), 0.02, both=True, cut=True)
    for k in range(9):  # kosmata sierść na szyi i brzuchu
        a = pi + (k - 4) * 0.42
        body.tube([(0.24 * sin(a), 0.85, 1.12 + 0.28 * cos(a), 0.09, 0.09), (0.31 * sin(a), 0.74, 1.05 + 0.42 * cos(a), 0.012, 0.012)], 0.07, steps=2)

    def muzzle(p):
        return np.where(p[:, 1] > 1.3, np.linalg.norm((p - (0, 1.72, 1.24)) / (1, 1.45, 1), axis=1) - 0.16, 1.0)

    beast.layer([(lambda p: p[:, 1] > 1.0, 1250), (lambda p: p[:, 1] <= 1.0, 1600)], 0.028, second=muzzle,
                tint=lambda p: (1 - 0.35 * smooth(0.5, 0.1, p[:, 2]))[:, None])
    face = Part("Face")
    bead(face, (0, 1.8, 1.3), 0.05, "dark", 1.15)
    eye(face, (0.098, 1.48, 1.405), 0.027, "dark", (0.5, 0.85, 0.2))
    beast.add(face, "Head")
    claws = Part("Claws")
    for s in (-1, 1):
        for y in (0.62, -0.7):
            for x in (-0.075, -0.025, 0.025, 0.075):
                claws.tube([(0.315 * s + x, y + 0.25, 0.065, 0.018, 0.018), (0.315 * s + x, y + 0.33, 0.012, 0.003, 0.003)], sides=4, steps=1, mat="dark")
    beast.add(claws).save()


def deer():
    trunk = Tube([(0, -0.84, 1.08, 0.02, 0.02), (0, -0.74, 1.17, 0.055, 0.05), (0, -0.6, 1.14, 0.15, 0.19), (0, -0.1, 1.08, 0.165, 0.2), (0, 0.32, 1.1, 0.17, 0.24),
                  (0, 0.54, 1.24, 0.13, 0.2), (0, 0.7, 1.46, 0.085, 0.13), (0, 0.84, 1.7, 0.066, 0.085)], 4)
    front = Leg([(0.09, 0.4, 1.08, 0.06, 0.13), (0.11, 0.37, 0.78, 0.043, 0.06), (0.11, 0.4, 0.5, 0.032, 0.036), (0.11, 0.4, 0.18, 0.023, 0.026), (0.11, 0.42, 0.05, 0.028, 0.034)],
                (0.1, 0.4, 1.05), (0.11, 0.4, 0.5), 0.16)
    rear = Leg([(0.09, -0.5, 1.1, 0.08, 0.17), (0.11, -0.44, 0.8, 0.055, 0.09), (0.115, -0.62, 0.5, 0.03, 0.042), (0.115, -0.58, 0.18, 0.024, 0.027), (0.115, -0.55, 0.05, 0.028, 0.034)],
               (0.1, -0.5, 1.05), (0.112, -0.54, 0.64), 0.2)
    beast = Animal("deer", trunk, (0, 0.86, 1.72), [front, rear], (0, 0.6, 0.8), 0.09, snout=[(0, 0.8, 1.74, 0.08, 0.08), (0, 0.95, 1.76, 0.08, 0.08), (0, 1.22, 1.67, 0.035, 0.035)])
    body = beast.shape
    body.tube([(0, 0.8, 1.72, 0.075, 0.085), (0, 0.92, 1.765, 0.085, 0.085), (0, 1.06, 1.715, 0.055, 0.058), (0, 1.2, 1.67, 0.038, 0.037)], 0.05)
    body.ball((0.052, 0.965, 1.78), (0.026, 0.03, 0.018), 0.03, both=True)
    body.tube([(0.065, 0.84, 1.79, 0.022, 0.022), (0.17, 0.81, 1.84, 0.042, 0.018), (0.26, 0.79, 1.87, 0.006, 0.006)], 0.02, both=True)
    belly = under(trunk, 0.55)

    def light(p):
        mine = np.abs(p) * (1, 0, 0) + p * (0, 1, 1)
        legs = (0.03 - np.minimum(front.tube(mine), rear.tube(mine))) * 9
        field = np.maximum(np.where(p[:, 1] > 0.35, 1.0, belly(p)), legs)
        rump = np.where(p[:, 1] < -0.3, (np.linalg.norm((p - (0, -0.83, 1.08)) / (1, 1, 1.3), axis=1) - 0.17) * 6, 1.0)
        throat = np.where(p[:, 1] > 0.92, (p[:, 2] - 1.80 + 0.45 * (p[:, 1] - 0.86)) * 9, 1.0)
        return np.minimum(np.minimum(field, rump), throat)

    beast.layer([(lambda p: p[:, 2] > 1.6, 450), (lambda p: p[:, 2] <= 1.6, 820)], 0.0145, second=light,
                tint=lambda p: (1 - 0.8 * smooth(0.09, 0.06, p[:, 2]))[:, None])
    face = Part("Face")
    bead(face, (0, 1.225, 1.678), 0.025, "dark", 1.1, sides=6)
    eye(face, (0.072, 0.985, 1.762), 0.02, "dark", (0.9, 0.4, 0.1))
    for s in (-1, 1):  # poroże: łuk i trzy odnogi
        arc = [(0.035 * s, 0.86, 1.8), (0.15 * s, 0.76, 2.04), (0.29 * s, 0.75, 2.28), (0.26 * s, 0.9, 2.5)]
        face.tube([(*q, r, r) for q, r in zip(arc, (0.025, 0.021, 0.016, 0.004))], sides=5, steps=3, mat="second", around=1)
        for at, tip in ((arc[1], (0.13 * s, 0.98, 2.17)), (arc[2], (0.38 * s, 0.92, 2.42)), (arc[2], (0.4 * s, 0.63, 2.42))):
            face.tube([(*at, 0.016, 0.016), (*tip, 0.003, 0.003)], sides=4, steps=1, mat="second", around=1)
    beast.add(face, "Head").save()


# --- zwierzęta z wody i z brzegu -----------------------------------------------------------
def turtle():
    trunk = Tube([(0, -0.72, 0.14, 0.01, 0.01), (0, -0.5, 0.17, 0.12, 0.07), (0, 0, 0.18, 0.4, 0.1), (0, 0.42, 0.19, 0.2, 0.1), (0, 0.56, 0.22, 0.09, 0.08), (0, 0.72, 0.26, 0.085, 0.075)], 3)
    front = Leg([(0.26, 0.32, 0.18, 0.1, 0.055), (0.52, 0.32, 0.15, 0.115, 0.032), (0.78, 0.16, 0.1, 0.085, 0.022), (0.96, -0.06, 0.08, 0.02, 0.012)], (0.34, 0.3, 0.17), None, 0.2, 0.05, 3)
    rear = Leg([(0.2, -0.36, 0.17, 0.08, 0.05), (0.42, -0.5, 0.12, 0.09, 0.028), (0.56, -0.68, 0.08, 0.03, 0.014)], (0.28, -0.42, 0.15), None, 0.15, 0.04, 3)
    beast = Animal("turtle", trunk, (0, 0.54, 0.22), [front, rear], (0, 1, 0.2), 0.08, snout=[(0, 0.62, 0.25, 0.09, 0.08), (0, 0.8, 0.265, 0.095, 0.088), (0, 0.94, 0.235, 0.02, 0.02)])
    beast.shape.ball((0, 0.8, 0.265), (0.095, 0.13, 0.088), 0.05).tube([(0, 0.88, 0.25, 0.05, 0.045), (0, 0.935, 0.235, 0.02, 0.022)], 0.03, steps=2)
    shell = Shape().ball((0, -0.03, 0.2), (0.47, 0.58, 0.29))
    shell.ball((0, -0.05, 0.19), (0.53, 0.64, 0.06), 0.05)
    shell.ball((0, -0.03, -0.02), (0.7, 0.8, 0.19), 0.03, cut=True)
    beast.layer(780, 0.018, tint=lambda p: (1 - 0.25 * smooth(0.5, 0.95, np.abs(p[:, 0])))[:, None])
    plates = [(0, y, 0) for y in (-0.42, -0.14, 0.14, 0.4)] + [(x * s, y, 0) for s in (-1, 1) for x, y in ((0.27, -0.3), (0.3, 0.0), (0.26, 0.28))]

    def scutes(p):
        """Tarczki: ciemne rowki w połowie drogi między środkami płytek."""
        near = np.sort(np.stack([np.hypot(p[:, 0] - x, p[:, 1] - y) for x, y, _ in plates]), 0)
        groove = smooth(0.05, 0.01, near[1] - near[0]) * (p[:, 2] > 0.24)
        return (1.12 - 0.5 * groove - 0.25 * smooth(0.0, 0.3, near[0]))[:, None]

    beast.skin.shape(shell, "second", lambda p: np.tile(beast.skin.only("Body"), (len(p), 1)), [(lambda p: np.ones(len(p), bool), 480)], 0.02, [Tube([(0, -0.6, 0.2, 0.4, 0.2), (0, 0.6, 0.2, 0.4, 0.2)], 2)], tint=scutes, around=2)
    face = Part("Face")
    eye(face, (0.078, 0.83, 0.295), 0.02, "dark", (0.9, 0.4, 0.2))
    beast.add(face, "Head").save()


def seal():
    trunk = Tube([(0, -1.12, 0.1, 0.06, 0.04), (0, -0.95, 0.13, 0.1, 0.09), (0, -0.6, 0.21, 0.21, 0.19), (0, -0.1, 0.3, 0.33, 0.29), (0, 0.35, 0.38, 0.3, 0.31),
                  (0, 0.6, 0.52, 0.21, 0.23), (0, 0.72, 0.68, 0.165, 0.175)], 4)
    front = Leg([(0.2, 0.36, 0.26, 0.1, 0.06), (0.36, 0.33, 0.14, 0.095, 0.032), (0.54, 0.22, 0.05, 0.085, 0.02), (0.6, 0.14, 0.04, 0.03, 0.012)], (0.26, 0.38, 0.24), None, 0.16, 0.07)
    rear = Leg([(0.04, -1.05, 0.11, 0.05, 0.04), (0.12, -1.22, 0.09, 0.07, 0.025), (0.24, -1.4, 0.07, 0.085, 0.015), (0.28, -1.46, 0.07, 0.04, 0.01)], (0.06, -1.05, 0.11), None, 0.12, 0.05)
    beast = Animal("seal", trunk, (0, 0.72, 0.66), [front, rear], (0, 0.6, 0.8), 0.12, snout=[(0, 0.62, 0.72, 0.17, 0.17), (0, 0.8, 0.77, 0.17, 0.165), (0, 1.06, 0.71, 0.07, 0.06)])
    body = beast.shape
    body.ball((0, 0.8, 0.77), (0.17, 0.19, 0.165), 0.08)
    body.tube([(0, 0.9, 0.74, 0.11, 0.1), (0, 0.99, 0.72, 0.095, 0.082)], 0.06, steps=2)
    body.ball((0.045, 1.01, 0.7), (0.05, 0.05, 0.042), 0.03, both=True)
    rng = random.Random("foka")
    spots = np.array([(rng.uniform(-0.35, 0.35), rng.uniform(-0.9, 0.6), rng.uniform(0.25, 0.65)) for _ in range(60)])

    def speckled(p):
        near = np.linalg.norm(p[:, None] - spots[None], axis=2).min(1)
        return (1 - 0.45 * smooth(0.085, 0.05, near) - 0.1 * smooth(0.5, 0.9, p[:, 2]))[:, None] * np.ones(3)

    beast.layer([(lambda p: p[:, 1] > 0.7, 700), (lambda p: p[:, 1] <= 0.7, 1300)], 0.021, tint=speckled, second=lambda p: under(trunk, 0.7)(p) + (p[:, 1] > 0.5) * 9 + (np.abs(p[:, 0]) > 0.27) * 9)
    face = Part("Face")
    bead(face, (0, 1.06, 0.755), 0.034, "dark", 1.2)
    eye(face, (0.105, 0.915, 0.83), 0.038, "dark", (0.7, 0.7, 0.2))
    for s in (-1, 1):  # wąsy
        for k in range(3):
            face.tube([(0.06 * s, 1.03, 0.71 - 0.015 * k, 0.003, 0.003), (0.22 * s, 1.03 - 0.03 * k, 0.72 - 0.045 * k, 0.001, 0.001)], sides=3, steps=1, mat="dark")
    beast.add(face, "Head").save()


def crocodile():
    trunk = Tube([(0, -2.35, 0.1, 0.015, 0.03), (0, -1.6, 0.15, 0.06, 0.125), (0, -0.95, 0.21, 0.15, 0.155), (0, -0.4, 0.26, 0.28, 0.18), (0, 0.1, 0.27, 0.32, 0.19),
                  (0, 0.6, 0.27, 0.25, 0.17), (0, 0.9, 0.28, 0.19, 0.135)], 4)
    front = Leg([(0.2, 0.52, 0.24, 0.09, 0.09), (0.38, 0.46, 0.22, 0.062, 0.062), (0.43, 0.56, 0.07, 0.048, 0.048)], (0.24, 0.52, 0.24), (0.38, 0.47, 0.2), 0.14, 0.07)
    rear = Leg([(0.18, -0.5, 0.25, 0.11, 0.11), (0.38, -0.4, 0.23, 0.078, 0.078), (0.43, -0.55, 0.07, 0.052, 0.052)], (0.22, -0.5, 0.24), (0.38, -0.42, 0.2), 0.14, 0.07)
    beast = Animal("crocodile", trunk, (0, 0.9, 0.28), [front, rear], (0, 1, 0.1), 0.13, tail=-0.95, tail_wide=0.45,
                   snout=[(0, 0.85, 0.28, 0.19, 0.13), (0, 1.08, 0.3, 0.19, 0.12), (0, 1.35, 0.27, 0.12, 0.07), (0, 1.82, 0.27, 0.08, 0.05)])
    body = beast.shape
    for x, y in ((0.43, 0.56), (0.43, -0.55)):
        for dx in (-0.06, 0.0, 0.06):
            body.tube([(x + dx * 0.3, y, 0.05, 0.035, 0.03), (x + 0.03 + dx, y + 0.17, 0.02, 0.022, 0.014)], 0.03, both=True, steps=2)
    body.tube([(0, 0.88, 0.3, 0.19, 0.115), (0, 1.06, 0.315, 0.195, 0.105), (0, 1.32, 0.295, 0.125, 0.065), (0, 1.62, 0.285, 0.098, 0.05), (0, 1.8, 0.29, 0.085, 0.048)], 0.06)
    body.tube([(0, 0.95, 0.225, 0.165, 0.06), (0, 1.35, 0.215, 0.11, 0.036), (0, 1.77, 0.23, 0.07, 0.03)], 0.018)
    body.ball((0.092, 1.08, 0.405), (0.05, 0.075, 0.05), 0.04, both=True)
    body.ball((0.035, 1.79, 0.335), (0.03, 0.04, 0.018), 0.025, both=True)
    belly = under(trunk, 0.4)

    def light(p):
        mine = np.abs(p) * (1, 0, 0) + p * (0, 1, 1)
        legs = (0.05 - np.minimum(front.tube(mine), rear.tube(mine))) * 9
        return np.where(p[:, 1] > 0.95, (p[:, 2] - 0.245) * 8, np.maximum(belly(p), legs))

    def bands(p):
        dark = 0.28 * smooth(0.2, 0.8, np.sin(p[:, 1] * 11 + 2 * np.abs(p[:, 0]))) * (p[:, 1] < 0.7)
        return (1 - dark)[:, None] * np.ones(3)

    beast.layer([(lambda p: p[:, 1] > 0.85, 900), (lambda p: p[:, 1] <= 0.85, 1450)], 0.02, second=light, tint=bands, around=[2, 2, 1, 1, 1, 1])
    ridge = Part("Ridge")
    for k in range(18):  # rogowe łuski na grzbiecie, dalej grzebień na ogonie
        y = 0.72 - 0.165 * k
        ring = [np.interp(y, trunk.rings[:, 1], trunk.rings[:, c]) for c in range(5)]
        size = 0.05 + 0.015 * sin(k * 1.9)
        for turn in ((-0.62, -0.22, 0.22, 0.62) if y > -0.7 else (-0.3, 0.3) if y > -1.4 else (0,)):
            x, z = ring[3] * sin(turn), ring[2] + ring[4] * cos(turn) - 0.012
            up = size * (1.0 if y > -0.7 else 1.5)
            ridge.tube([(x, y + 0.06, z, 0.034, 0.02), (x * 1.04, y - 0.03, z + up * 0.6, 0.016, 0.014), (x * 1.05, y - 0.05, z + up, 0.002, 0.002)], sides=4, steps=1, mat="main", around=0)
    beast.add(ridge, shade=0.72)
    face = Part("Face")
    eye(face, (0.112, 1.1, 0.42), 0.032, "beak", (0.85, 0.5, 0.2))
    for s in (-1, 1):
        for k in range(8):
            y = 1.2 + 0.075 * k
            x = np.interp(y, (1.06, 1.32, 1.62, 1.8), (0.185, 0.12, 0.094, 0.075))
            face.tube([(x * s, y, 0.265, 0.011, 0.011), (x * 1.04 * s, y, 0.205 - 0.012 * (k % 3), 0.002, 0.002)], sides=4, steps=1, mat="second", around=0)
    beast.add(face, "Head").save()


def frog():
    trunk = Tube([(0, -0.19, 0.075, 0.03, 0.025), (0, -0.09, 0.1, 0.085, 0.06), (0, 0.04, 0.135, 0.095, 0.072), (0, 0.15, 0.165, 0.088, 0.055), (0, 0.235, 0.165, 0.045, 0.028)], 3)
    front = Leg([(0.06, 0.07, 0.12, 0.026, 0.028), (0.115, 0.05, 0.075, 0.018, 0.02), (0.115, 0.1, 0.018, 0.014, 0.014)], (0.07, 0.07, 0.11), None, 0.04, 0.02, 3)
    rear = Leg([(0.055, -0.12, 0.085, 0.036, 0.038), (0.145, 0.015, 0.095, 0.03, 0.032), (0.125, -0.12, 0.035, 0.018, 0.018), (0.165, -0.04, 0.014, 0.016, 0.012)], (0.07, -0.11, 0.085), None, 0.05, 0.02, 3)
    beast = Animal("frog", trunk, (0, 0.13, 0.16), [front, rear], (0, 1, 0.2), 0.04)
    body = beast.shape
    body.ball((0.056, 0.165, 0.212), (0.03, 0.033, 0.03), 0.02, both=True)
    for at, spread in (((0.115, 0.1, 0.016), 0.05), ((0.165, -0.04, 0.013), 0.075)):
        for dx in (-0.55, 0.0, 0.55):  # palce z przylgami
            tip = (at[0] + spread * sin(dx + 0.3), at[1] + spread * cos(dx + 0.3), 0.009)
            body.tube([(*at, 0.009, 0.008), (*tip, 0.008, 0.006)], 0.01, both=True, steps=1)
    belly = under(trunk, 0.35)
    beast.layer([(lambda p: p[:, 1] > 0.12, 330), (lambda p: p[:, 1] <= 0.12, 520)], 0.0058, second=lambda p: np.maximum(belly(p), (np.abs(p[:, 0]) - 0.085) * 40),
                tint=lambda p: (1 - 0.35 * smooth(0.25, 0.6, np.sin(p[:, 0] * 75) * np.sin(p[:, 1] * 60 + 1)))[:, None] * np.ones(3))
    face = Part("Face")
    eye(face, (0.071, 0.18, 0.219), 0.021, "beak", (0.85, 0.5, 0.15))
    beast.add(face, "Head").save()


def whale():
    trunk = Tube([(0, -5.0, 0.24, 0.16, 0.12), (0, -4.3, 0.18, 0.24, 0.32), (0, -3.0, 0.1, 0.58, 0.7), (0, -0.8, 0, 1.22, 1.28), (0, 1.6, 0, 1.4, 1.38),
                  (0, 3.4, 0.08, 1.05, 1.0), (0, 4.5, 0.12, 0.5, 0.45), (0, 4.85, 0.12, 0.2, 0.16)], 4)
    front = Leg([(0.95, 2.0, -0.4, 0.36, 0.2), (1.7, 1.55, -0.62, 0.34, 0.11), (2.6, 0.85, -0.72, 0.27, 0.07), (3.5, 0.1, -0.7, 0.05, 0.03)], (1.1, 2.0, -0.4), None, 0.6, 0.25)
    beast = Animal("whale", trunk, (0, 3.2, 0.1), [front], (0, 1, 0), 0.5, tail=-3.0, tail_wide=1.2)
    body = beast.shape
    body.tube([(0, -4.7, 0.23, 0.4, 0.13), (0.8, -5.05, 0.27, 0.42, 0.075), (1.6, -5.5, 0.32, 0.24, 0.05), (2.05, -5.85, 0.36, 0.04, 0.025)], 0.2, both=True)
    body.tube([(0, -1.4, 1.05, 0.12, 0.4), (0, -1.85, 1.42, 0.07, 0.24), (0, -2.25, 1.66, 0.03, 0.05)], 0.2)
    body.ball((0, 3.0, 0.92), (0.42, 0.7, 0.22), 0.2)  # nozdrza na grzbiecie
    for s in (-1, 1):  # łuk paszczy
        body.tube([(0.2 * s, 4.75, -0.02, 0.06, 0.05), (0.78 * s, 4.0, -0.22, 0.07, 0.05), (1.12 * s, 3.1, -0.12, 0.05, 0.05)], 0.05, cut=True)
    belly = under(trunk, 0.28)

    def light(p):
        fin = front.tube(np.abs(p) * (1, 0, 0) + p * (0, 1, 1)) - 0.05 < trunk(p)
        return np.where(fin, 1.0, np.maximum(belly(p), (-1.9 - p[:, 1]) * 0.8))

    def grooves(p):
        """Bruzdy na gardle, blizny i guzki na głowie."""
        throat = (belly(p) < 0) * (p[:, 1] > 0)
        return (1 - 0.35 * throat * (np.sin(p[:, 0] * 13) > 0.3))[:, None] * np.ones(3)

    beast.layer(1230, 0.085, second=light, tint=grooves)
    bumps = Part("Bumps")
    for x, y, z in ((0.0, 4.3, 0.62), (0.25, 4.0, 0.7), (-0.25, 4.0, 0.7), (0.0, 3.7, 0.92), (0.5, 3.6, 0.72), (-0.5, 3.6, 0.72)):
        bead(bumps, (x, y, z), 0.09, "main", sides=5, look=(0, 0, 1))
    eye(bumps, (1.1, 2.95, 0.12), 0.1, "dark", (1, 0.1, 0))
    beast.add(bumps, "Head").save()


# --- ptaki ----------------------------------------------------------------------------------
def fly(name, trunk, head_at, wing, total, cell, second=None, tint=None, extra=None, feathers=(), tip_mat="main", head_wide=0.05):
    bird = Animal(name, trunk, head_at, [wing], (0, 1, 0.1), head_wide)
    if extra:
        extra(bird.shape)
    bird.layer(total, cell, second=second, tint=tint)
    if feathers:
        plumes = Part("Feathers")
        for points, wide in feathers:
            blade(plumes, points, wide, tip_mat, cell * 0.45)
        bird.add(plumes, "Limb1")
        verts, normals, faces, uvs, mats, colors, _ = bird.skin.chunks[-1]
        far = smooth(-0.06, 0.06, verts[:, 0] - wing.joint[0])
        w = bird.skin.blank(verts)
        w["Limb1"], w["Tip1"] = 1 - far, far  # lotki rosną ze skrzydła, więc nie patrzą na tułów
        bird.skin.chunks[-1] = (verts, normals, faces, uvs, mats, colors, bird.skin.pack(w))
        bird.skin.mirrored("Limb2")
        w["Limb2"], w["Tip2"], w["Limb1"], w["Tip1"] = w["Limb1"], w["Tip1"], 0 * far, 0 * far
        bird.skin.chunks[-1] = (*bird.skin.chunks[-1][:-1], bird.skin.pack(w))
    return bird


def small_bird():
    trunk = Tube([(0, -0.44, 0.0, 0.085, 0.01), (0, -0.28, 0.0, 0.05, 0.022), (0, -0.14, 0, 0.066, 0.06), (0, 0.05, -0.008, 0.09, 0.094), (0, 0.19, 0.02, 0.06, 0.064), (0, 0.3, 0.05, 0.066, 0.068), (0, 0.345, 0.05, 0.045, 0.048)], 4)
    wing = Leg([(0.05, 0.05, 0.04, 0.1, 0.028), (0.28, 0.08, 0.055, 0.085, 0.014), (0.46, 0.0, 0.045, 0.065, 0.01), (0.64, -0.14, 0.03, 0.012, 0.006)], (0.06, 0.05, 0.03), (0.3, 0.06, 0.055), 0.08, 0.04)
    quills = [([(0.1 + 0.1 * k, 0.0, 0.045), (0.13 + 0.115 * k, -0.1 - 0.008 * k, 0.04), (0.15 + 0.125 * k, -0.17 - 0.02 * k, 0.035)], 0.045) for k in range(5)]
    bird = fly("bird", trunk, (0, 0.25, 0.04), wing, 430, 0.0125, tint=lambda p: (1 - 0.35 * smooth(0.35, 0.6, np.abs(p[:, 0])) - 0.2 * smooth(-0.2, -0.4, p[:, 1]))[:, None], feathers=quills)
    face = Part("Face")
    face.tube([(0, 0.33, 0.045, 0.027, 0.027), (0, 0.4, 0.04, 0.015, 0.017), (0, 0.455, 0.022, 0.002, 0.002)], sides=5, steps=1, mat="second", around=1)
    eye(face, (0.05, 0.325, 0.07), 0.013, "dark", (0.9, 0.4, 0.1))
    bird.add(face, "Head").save()


def eagle():
    trunk = Tube([(0, -0.74, -0.01, 0.13, 0.012), (0, -0.56, 0, 0.12, 0.018), (0, -0.4, 0, 0.065, 0.045), (0, -0.15, 0, 0.12, 0.11), (0, 0.18, -0.005, 0.138, 0.135), (0, 0.4, 0.035, 0.088, 0.092),
                  (0, 0.55, 0.075, 0.09, 0.088), (0, 0.62, 0.075, 0.06, 0.062)], 4)
    wing = Leg([(0.08, 0.1, 0.06, 0.18, 0.05), (0.42, 0.18, 0.1, 0.16, 0.026), (0.7, 0.14, 0.11, 0.13, 0.02), (1.02, 0.06, 0.12, 0.08, 0.014)], (0.1, 0.1, 0.05), (0.52, 0.16, 0.1), 0.14, 0.07)
    quills = [([(0.2 + 0.1 * k, 0.03, 0.08), (0.21 + 0.105 * k, -0.12, 0.075), (0.22 + 0.11 * k, -0.24 + 0.006 * k, 0.065)], 0.06) for k in range(7)]
    quills += [([(0.9, 0.12 - 0.045 * k, 0.118), (1.14 - 0.03 * k, 0.14 - 0.1 * k, 0.14), (1.4 - 0.075 * k, 0.1 - 0.15 * k, 0.19)], 0.037) for k in range(6)]
    bird = fly("eagle", trunk, (0, 0.44, 0.05), wing, 680, 0.0165, second=lambda p: np.where(np.abs(p[:, 0]) > 0.19, 1.0, np.minimum(0.41 - p[:, 1] - 0.25 * (p[:, 2] - 0.03), p[:, 1] + 0.46) * 8),
               extra=lambda s: s.ball((0.055, 0.585, 0.115), (0.028, 0.045, 0.016), 0.02, both=True), feathers=quills, tip_mat="dark")
    face = Part("Face")
    face.tube([(0, 0.6, 0.075, 0.042, 0.042), (0, 0.69, 0.082, 0.03, 0.034), (0, 0.745, 0.055, 0.016, 0.02), (0, 0.752, 0.015, 0.002, 0.002)], sides=6, steps=2, mat="beak", around=1)
    eye(face, (0.068, 0.605, 0.1), 0.019, "beak", (0.85, 0.55, 0.05))
    bird.add(face, "Head").save()


def goose():
    trunk = Tube([(0, -0.52, 0.02, 0.09, 0.012), (0, -0.36, 0.0, 0.085, 0.05), (0, -0.1, -0.01, 0.135, 0.125), (0, 0.14, -0.005, 0.135, 0.13), (0, 0.32, 0.03, 0.068, 0.07), (0, 0.5, 0.055, 0.04, 0.043),
                  (0, 0.64, 0.065, 0.04, 0.043), (0, 0.72, 0.075, 0.055, 0.055), (0, 0.79, 0.07, 0.034, 0.034)], 3)
    wing = Leg([(0.08, 0.1, 0.05, 0.14, 0.035), (0.36, 0.16, 0.085, 0.12, 0.018), (0.66, 0.06, 0.08, 0.085, 0.013), (0.98, -0.16, 0.06, 0.014, 0.007)], (0.09, 0.1, 0.05), (0.42, 0.14, 0.085), 0.1, 0.05, 3)
    belly = under(trunk, 0.15)
    dark = lambda p: (1 - 0.75 * np.maximum(smooth(0.4, 0.5, p[:, 1]) * (np.abs(p[:, 0]) < 0.12), smooth(0.6, 0.72, np.abs(p[:, 0]))))[:, None] * np.ones(3)  # noqa: E731
    bird = fly("goose", trunk, (0, 0.63, 0.065), wing, 370, 0.0155, second=lambda p: np.where((np.abs(p[:, 0]) > 0.14) | (p[:, 1] > 0.36), 1.0, belly(p)), tint=dark,
               feathers=[([(0.16 + 0.105 * k, 0.05, 0.07), (0.18 + 0.115 * k, -0.08, 0.062), (0.2 + 0.125 * k, -0.2 - 0.01 * k, 0.05)], 0.085) for k in range(6)])
    face = Part("Face")
    face.tube([(0, 0.77, 0.07, 0.03, 0.028), (0, 0.84, 0.06, 0.022, 0.015), (0, 0.89, 0.05, 0.012, 0.006)], sides=5, steps=1, mat="beak", around=1)
    eye(face, (0.045, 0.745, 0.09), 0.011, "dark", (0.9, 0.4, 0.1))
    bird.add(face, "Head").save()


def fish():
    """Ryba do zebrania: jedna bryła bez kości, bo gra tylko nią obraca."""
    start(["fish", "fin", "eye"])
    trunk = Tube([(0, -0.38, 0, 0.018, 0.04), (0, -0.24, 0, 0.045, 0.085), (0, 0.02, 0, 0.085, 0.165), (0, 0.24, 0, 0.078, 0.135), (0, 0.4, -0.01, 0.03, 0.045)], 4)
    body = Shape().add(trunk)
    body.tube([(0, -0.34, 0.01, 0.014, 0.035), (0, -0.47, 0.1, 0.013, 0.06), (0, -0.6, 0.19, 0.008, 0.02)], 0.03)
    body.tube([(0, -0.34, -0.01, 0.014, 0.035), (0, -0.46, -0.09, 0.013, 0.055), (0, -0.57, -0.17, 0.008, 0.02)], 0.03)
    body.tube([(0, 0.14, 0.13, 0.014, 0.05), (0, 0.0, 0.2, 0.013, 0.065), (0, -0.16, 0.2, 0.008, 0.02)], 0.03)
    body.tube([(0, -0.05, -0.13, 0.013, 0.04), (0, -0.17, -0.19, 0.008, 0.02)], 0.03)
    body.tube([(0.07, 0.14, -0.05, 0.035, 0.014), (0.15, 0.04, -0.09, 0.045, 0.011), (0.2, -0.04, -0.12, 0.02, 0.008)], 0.02, both=True)
    body.tube([(-0.03, 0.4, -0.03, 0.01, 0.008), (0.03, 0.4, -0.03, 0.01, 0.008)], 0.01, cut=True)
    skin = Skin("Fish", {"Body": (None, (0, 0, 0))})
    skin.shape(body, "fish", lambda p: np.ones((len(p), 1)), [(lambda p: np.ones(len(p), bool), 740)], 0.0125, [trunk], field=lambda p: 0.022 - trunk(p), other="fin")
    face = Part("Eyes")
    for s in (-1, 1):
        bead(face, (0.064 * s, 0.29, 0.035), 0.026, "eye", look=(s, 0.2, 0))
    skin.part(face, "Body")
    skin.build(still=empty("Root"))
    export(MODELS / "fish.glb")


BUILD = {
    "wolf": lambda: canine("wolf", 0.72, 1.12, 0.75, 0.12, 0.17, 1.38, 3150),
    "fox": lambda: canine("fox", 0.5, 0.78, 1.05, 0.18, 0.17, 1.12, 3300, socks=True),
    "panther": lambda: canine("panther", 0.6, 1.02, 1.25, 0.045, 0.045, 1.25, 2980, cat=True),
    "bear": bear, "deer": deer, "turtle": turtle, "seal": seal, "crocodile": crocodile, "frog": frog, "whale": whale,
    "bird": small_bird, "eagle": eagle, "goose": goose, "fish": fish,
}
for name, build in BUILD.items():
    if name in ONLY:
        build()

if "icecrystals" in ONLY:
    start(["snow"])
    ice = Part("Icecrystals", empty("Root"))
    for k in range(8):
        a = 2.4 * k
        d = 0.16 * k
        h = 2.6 - 0.22 * k
        x, y = d * cos(a), d * sin(a)
        lean = 0.25 * d
        ice.tube([(x, y, -0.4, 0.26, 0.26), (x + lean * cos(a), y + lean * sin(a), h * 0.75, 0.2, 0.2),
                  (x + 1.5 * lean * cos(a), y + 1.5 * lean * sin(a), h, 0.01, 0.01)], sides=6, steps=1)
    ice.build()
    export(MODELS / "icecrystals.glb")
