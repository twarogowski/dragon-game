"""Buduje potwory z lochów. Mają te same kości co jeźdźcy, więc rusza nimi RiderModel.

Użycie: blender --background --factory-startup --python tools/models/generate_monsters.py [-- nazwa ...]
"""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from generate_folk_village import ALL_SLOTS  # noqa: E402
from generate_rider import ELBOW, GRIP, HIP, KNEE, MODELS, NECK, SHOULDER, place  # noqa: E402
from generate_village import box  # noqa: E402
from mesh_parts import Part, export, start  # noqa: E402
from skin import Skin  # noqa: E402


def bones():
    elbow = place([(0, 0, -ELBOW)])[0]
    found = {"Hips": (None, (0, 0, HIP)), "Torso": ("Hips", (0, 0, HIP)), "Head": ("Torso", (0, 0, NECK)), "Cape": ("Torso", (0, -0.1, 1.38))}
    for side, s in (("R", 1), ("L", -1)):
        found |= {"Arm" + side: ("Torso", (SHOULDER[0] * s, 0, SHOULDER[2])),
                  "Forearm" + side: ("Arm" + side, (elbow[0] * s, elbow[1], elbow[2])),
                  "Thigh" + side: ("Hips", (0.088 * s, 0, HIP)), "Shin" + side: ("Thigh" + side, (0.096 * s, 0, KNEE))}
    return found


def long_bone(p, a, b, r, ends=1.6):
    def at(t):
        return [q + (w - q) * t for q, w in zip(a, b)]
    p.tube([(*at(0), r * ends * 0.8, r * ends * 0.8), (*at(0.06), r * ends, r * ends), (*at(0.2), r, r), (*at(0.8), r * 0.9, r * 0.9),
            (*at(0.94), r * ends * 0.95, r * ends * 0.95), (*at(1), r * ends * 0.7, r * ends * 0.7)], sides=7, steps=1, mat="bone", around=1)


def skeleton(king=False):
    start(ALL_SLOTS)
    skin = Skin("Rider", bones())

    head = Part("Skull")
    z = NECK + 0.2
    head.tube([(0, -0.14, z + 0.02, 0.02, 0.02), (0, -0.11, z + 0.02, 0.09, 0.085), (0, -0.02, z + 0.04, 0.122, 0.115), (0, 0.07, z + 0.03, 0.105, 0.1),
               (0, 0.115, z, 0.075, 0.075), (0, 0.13, z - 0.02, 0.03, 0.03)], sides=12, steps=2, mat="bone", around=1)
    head.tube([(0, 0.06, z - 0.13, 0.05, 0.035), (0, 0.115, z - 0.09, 0.056, 0.05), (0, 0.13, z - 0.08, 0.045, 0.035)], sides=10, steps=2, mat="bone", around=1)
    head.tube([(-0.075, 0.0, z - 0.1, 0.014, 0.035), (-0.06, 0.09, z - 0.165, 0.014, 0.018), (0, 0.13, z - 0.175, 0.016, 0.02), (0.06, 0.09, z - 0.165, 0.014, 0.018),
               (0.075, 0.0, z - 0.1, 0.014, 0.035)], sides=6, steps=3, mat="bone", around=1)
    for k in range(6):  # zęby
        x = -0.038 + 0.0152 * k
        box(head, (x - 0.006, 0.132, z - 0.15), (x + 0.006, 0.15 - abs(x) * 0.3, z - 0.112), "bone")
    for s in (-1, 1):
        head.ball((0.047 * s, 0.118, z + 0.012), 0.036, "dark")
        head.ball((0.047 * s, 0.143, z + 0.01), 0.017, "rune")
        head.ball((0.082 * s, 0.075, z - 0.035), 0.03, "bone", squash=0.7)
    head.cone((0, 0.135, z - 0.02), (0, 0.15, z - 0.07), 0.018, "dark")
    if king:  # korona
        head.tube([(0, -0.01, z + 0.075, 0.128, 0.13), (0, -0.01, z + 0.09, 0.134, 0.136), (0, -0.01, z + 0.135, 0.136, 0.138), (0, -0.01, z + 0.145, 0.126, 0.128)],
                  sides=16, steps=1, mat="gold", around=1)
        for k in range(8):
            a = 2 * pi * k / 8
            x, y, tall = 0.132 * sin(a), -0.01 + 0.134 * cos(a), 0.13 if k % 2 == 0 else 0.08
            head.cone((x, y, z + 0.13), (x * 1.12, y * 1.12, z + 0.14 + tall), 0.026, "gold")
            head.ball((x * 1.03, y * 1.03, z + 0.112), 0.016, "rune" if k % 2 == 0 else "paint")
    skin.part(head, "Head")

    body = Part("Ribs")
    spine = []
    for k in range(23):  # kręgosłup: na zmianę kręg i przewężenie
        t = k / 22
        r = (0.036 if k % 2 else 0.019) * (1 - 0.22 * t)
        spine.append((0, -0.045 + 0.02 * sin(t * pi), 0.84 + 0.62 * t, r * 1.15, r))
    body.tube(spine, sides=7, steps=1, mat="bone", around=1)
    for k in range(6):  # żebra
        high = 1.04 + 0.055 * k
        wide = (0.1, 0.122, 0.135, 0.138, 0.128, 0.105)[k]
        for s in (-1, 1):
            body.tube([(0.015 * s, -0.05, high + 0.02, 0.012, 0.012), (wide * 0.75 * s, -0.075, high + 0.01, 0.012, 0.012), (wide * s, 0.0, high - 0.02, 0.011, 0.014),
                       (wide * 0.72 * s, 0.085, high - 0.03, 0.01, 0.013), (0.02 * s, 0.108, high - 0.01, 0.009, 0.012)], sides=5, steps=2, mat="bone", around=1)
    body.tube([(0, 0.105, 1.08, 0.014, 0.008), (0, 0.112, 1.2, 0.022, 0.01), (0, 0.09, 1.34, 0.026, 0.012)], sides=6, steps=2, mat="bone", around=1)
    for s in (-1, 1):  # obojczyki i łopatki
        body.tube([(0.02 * s, 0.08, 1.345, 0.013, 0.013), (0.09 * s, 0.07, 1.365, 0.011, 0.011), (0.165 * s, 0.01, 1.345, 0.017, 0.017)], sides=6, steps=2, mat="bone", around=1)
        body.tube([(0.14 * s, -0.07, 1.36, 0.03, 0.01), (0.1 * s, -0.085, 1.27, 0.045, 0.01), (0.075 * s, -0.08, 1.17, 0.01, 0.006)], sides=6, steps=2, mat="bone", around=1)
    skin.part(body, "Torso")

    hips = Part("Pelvis")
    for s in (-1, 1):
        hips.tube([(0.02 * s, -0.05, 0.86, 0.02, 0.03), (0.085 * s, -0.04, 0.925, 0.026, 0.04), (0.128 * s, 0.01, 0.92, 0.018, 0.03), (0.105 * s, 0.03, 0.85, 0.024, 0.03),
                   (0.03 * s, 0.05, 0.8, 0.018, 0.018)], sides=7, steps=3, mat="bone", around=1)
    hips.tube([(0, 0, 0.9, 0.142, 0.095), (0, 0, 0.93, 0.146, 0.098), (0, 0, 0.955, 0.14, 0.092)], sides=14, steps=1, mat="wood", around=2)
    for front in (1, -1):  # strzępy materiału
        for k in range(5):
            x, long = -0.09 + 0.045 * k, (0.24, 0.36, 0.29, 0.4, 0.22)[k] * (1.25 if king else 1)
            hips.tube([(x, 0.092 * front, 0.93, 0.027, 0.006), (x * 1.05, 0.12 * front, 0.93 - long * 0.5, 0.025, 0.005), (x * 1.1, 0.115 * front, 0.93 - long, 0.006, 0.003)],
                      sides=6, steps=2, mat="cloth", around=1)
    skin.part(hips, "Hips")

    arm = Part("Arm")
    long_bone(arm, (0, 0, 0.0), (0, 0, -ELBOW + 0.012), 0.017, 1.9)
    skin.part(arm, "ArmR", place).mirrored("ArmL")
    if king:
        pads = Part("Pads")
        pads.tube([(-0.05, 0, 0.055, 0.03, 0.05), (0.0, 0, 0.05, 0.075, 0.09), (0.05, 0, 0.0, 0.085, 0.095), (0.07, 0, -0.07, 0.04, 0.09)], sides=10, steps=2, mat="gold", around=1)
        pads.cone((0.05, 0, 0.05), (0.13, 0, 0.17), 0.03, "bone")
        skin.part(pads, "ArmR", place).mirrored("ArmL")
    fore = Part("Forearm")
    for x, y in ((-0.014, 0.01), (0.016, -0.008)):
        long_bone(fore, (x, y, -ELBOW - 0.01), (x * 1.1, y, -0.5), 0.0105, 1.6)
    gx, _, gz = GRIP
    for k in range(4):  # palce zaciśnięte na rękojeści
        y = -0.03 + 0.021 * k
        fore.tube([(0.012, y, -0.51, 0.01, 0.01), (0.028, y, -0.555, 0.0085, 0.0085), (0.02, y, gz - 0.028, 0.008, 0.008), (gx - 0.012, y, gz - 0.026, 0.007, 0.007),
                   (gx - 0.03, y, gz - 0.004, 0.005, 0.005)], sides=4, steps=1, mat="bone", around=1)
    fore.tube([(-0.01, 0.03, -0.515, 0.01, 0.01), (-0.04, 0.045, -0.55, 0.009, 0.009), (gx - 0.012, 0.05, gz + 0.022, 0.006, 0.006)], sides=5, steps=2, mat="bone", around=1)
    skin.part(fore, "ForearmR", place).mirrored("ForearmL")
    blade = Part("Blade")
    big = 1.45 if king else 1.0
    blade.tube([(gx, -0.1, gz, 0.014, 0.014), (gx, 0.08, gz, 0.015, 0.015)], sides=6, steps=1, mat="wood")
    blade.tube([(gx, 0.085, gz - 0.09 * big, 0.011, 0.014), (gx, 0.085, gz + 0.09 * big, 0.011, 0.014)], sides=6, steps=1, mat="gold" if king else "iron")
    blade.tube([(gx, 0.09, gz, 0.008, 0.03 * big), (gx, 0.32 * big, gz + 0.005, 0.007, 0.027 * big), (gx, 0.36 * big, gz + 0.012, 0.007, 0.02 * big),
                (gx, 0.42 * big, gz, 0.007, 0.031 * big), (gx, 0.62 * big, gz, 0.006, 0.026 * big), (gx, 0.78 * big, gz, 0.002, 0.004)],
               sides=8, steps=1, mat="iron", around=1)
    skin.part(blade, "ForearmR", place)

    thigh = Part("Thigh")
    long_bone(thigh, (0.088, 0, HIP - 0.01), (0.096, 0, KNEE + 0.02), 0.021, 1.8)
    skin.part(thigh, "ThighR").mirrored("ThighL")
    shin = Part("Shin")
    shin.ball((0.097, 0.034, KNEE), 0.026, "bone", squash=0.9)
    long_bone(shin, (0.09, 0.005, KNEE - 0.02), (0.096, -0.008, 0.07), 0.017, 1.7)
    long_bone(shin, (0.122, -0.015, KNEE - 0.05), (0.118, -0.018, 0.08), 0.009, 1.5)
    shin.ball((0.1, -0.05, 0.035), 0.032, "bone")
    for k in range(4):
        x = 0.07 + 0.021 * k
        shin.tube([(0.1, -0.02, 0.055, 0.016, 0.014), (x, 0.06, 0.035, 0.012, 0.011), (x + (x - 0.1) * 0.5, 0.14 - 0.012 * k, 0.014, 0.009, 0.008)], sides=5, steps=1, mat="bone", around=1)
    skin.part(shin, "ShinR").mirrored("ShinL")

    if king:  # podarta peleryna
        cloak, rows, cols = Part("Cape"), 7, 9
        for j in range(rows + 1):
            t = j / rows
            for i in range(cols + 1):
                a = -1 + 2 * i / cols
                torn = (0.0, 0.12, 0.03, 0.2, 0.06, 0.16, 0.0, 0.18, 0.05, 0.1)[i] * (t == 1)
                cloak.verts.append(__import__("mathutils").Vector((a * (0.17 + 0.17 * t), -0.1 - 0.13 * t - 0.03 * cos(a * 7) * t, 1.39 - 1.12 * t + torn)))
        for j in range(rows):
            for i in range(cols):
                b = j * (cols + 1) + i
                ids = [b, b + 1, b + cols + 2, b + cols + 1]
                uv = [(i / cols, -j / rows), ((i + 1) / cols, -j / rows), ((i + 1) / cols, -(j + 1) / rows), (i / cols, -(j + 1) / rows)]
                cloak.face(ids, uv, "cloth")
                cloak.face(ids[::-1], uv[::-1], "cloth")
        skin.part(cloak, "Cape")
    skin.build()
    export(MODELS / f"{'boneking' if king else 'skeleton'}.glb")


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["skeleton", "boneking"]
    for name in only:
        skeleton(name == "boneking")
