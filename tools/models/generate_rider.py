"""Buduje ludzi i rybę: rider, islander_man, islander_woman, islander_warrior, viking, wizard oraz fish (.glb).

Użycie: blender --background --factory-startup --python tools/models/generate_rider.py

Postać patrzy w stronę +Y Blendera (-Z w Godocie), ma 1,75 m i stopy na wysokości 0.
Kolory i proporcje ustawia w grze RiderLook, więc ten sam model posłuży innym rasom.
"""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
HIP = 0.84

# --- ludzie ------------------------------------------------------------------
SLOTS = ["skin", "hair", "tunic", "trousers", "leather", "cape", "eye", "accent", "metal", "wood"]


def ring(part, z, rx, ry, count, size, mats, y=0.0, drop=0.0):
    """Wieniec z kulek, np. naszyjnik z kwiatów."""
    for k in range(count):
        a = 2 * pi * k / count
        p = (rx * sin(a), y + ry * cos(a), z - drop * max(cos(a), 0))
        part.tube([(p[0], p[1], p[2] - size, 0.01, 0.01), (*p, size, size),
                   (p[0], p[1], p[2] + size, 0.01, 0.01)], sides=6, steps=1, mat=mats[k % len(mats)], around=1)


def torso_part(root, kind):
    torso = Part("Torso", root, (0, 0, HIP))
    body = [(0, 0, -0.06, 0.16, 0.12), (0, 0, 0.12, 0.165, 0.125), (0, 0, 0.32, 0.18, 0.13),
            (0, 0, 0.48, 0.215, 0.135), (0, 0, 0.57, 0.15, 0.1), (0, 0, 0.62, 0.065, 0.065)]
    bare = kind.startswith("islander")
    torso.tube(body, sides=16, steps=4, mat="skin" if bare else "tunic", around=1)
    if bare:
        length = -0.62 if kind == "islander_woman" else -0.36
        # Spódnica z tkaniny i na niej liście.
        torso.tube([(0, 0, length, 0.27, 0.22), (0, 0, -0.1, 0.205, 0.165), (0, 0, 0.09, 0.172, 0.135)],
                   sides=16, steps=3, mat="tunic", around=1)
        for k in range(18):
            a = 2 * pi * k / 18
            x, y = sin(a), cos(a)
            torso.cone((0.18 * x, 0.145 * y, 0.05), (0.29 * x, 0.25 * y, length * 0.8), 0.035, "accent",
                       bend=(0.03 * x, 0.03 * y, 0))
        ring(torso, 0.08, 0.18, 0.145, 14, 0.032, ["accent", "cape"])
        ring(torso, 0.5, 0.15, 0.13, 15, 0.042, ["cape", "metal", "cape"], y=0.03, drop=0.12)
        if kind == "islander_woman":
            torso.tube([(0, 0, 0.27, 0.185, 0.137), (0, 0.006, 0.36, 0.2, 0.152), (0, 0, 0.45, 0.212, 0.142)],
                       sides=16, steps=3, mat="tunic", around=1)
        return torso.build()
    torso.tube([(0, 0, -0.24, 0.235, 0.19), (0, 0, -0.1, 0.205, 0.16), (0, 0, 0.06, 0.172, 0.132)],
               sides=16, steps=3, mat="tunic", around=1)
    torso.tube([(0, 0, 0.015, 0.183, 0.145), (0, 0, 0.05, 0.186, 0.148), (0, 0, 0.085, 0.18, 0.142)],
               sides=16, steps=2, mat="leather", around=1)
    torso.ball((0, 0.146, 0.05), 0.032, "metal" if kind == "viking" else "eye")
    if kind == "wizard":  # długa szata z jasnym brzegiem i szerokim kołnierzem
        torso.tube([(0, 0, -0.8, 0.36, 0.33), (0, 0, -0.4, 0.27, 0.23), (0, 0, 0.02, 0.185, 0.145)],
                   sides=16, steps=4, mat="tunic", around=1)
        torso.tube([(0, 0, -0.81, 0.368, 0.338), (0, 0, -0.76, 0.366, 0.334), (0, 0, -0.71, 0.348, 0.316)],
                   sides=16, steps=1, mat="metal", around=1)
        ring(torso, 0.53, 0.19, 0.13, 14, 0.05, ["cape"])
    if kind == "viking":  # futrzany kołnierz
        ring(torso, 0.53, 0.19, 0.125, 14, 0.075, ["accent"])
        ring(torso, 0.47, 0.235, 0.15, 14, 0.06, ["accent"])
    return torso.build()


def head_part(torso, kind):
    head = Part("Head", torso, (0, 0, 0.6))
    head.tube([(0, 0, -0.03, 0.055, 0.055), (0, 0.005, 0.05, 0.075, 0.08), (0, 0.012, 0.1, 0.125, 0.13),
               (0, 0.01, 0.2, 0.145, 0.15), (0, 0, 0.31, 0.12, 0.125), (0, 0, 0.37, 0.02, 0.02)],
              sides=16, steps=4, mat="skin", around=1)
    head.tube([(0, -0.055, 0.06, 0.11, 0.085), (0, -0.045, 0.15, 0.152, 0.13), (0, -0.03, 0.25, 0.158, 0.158),
               (0, -0.012, 0.34, 0.125, 0.14), (0, 0, 0.405, 0.03, 0.03)],
              sides=16, steps=4, mat="hair", around=1)
    if kind not in ("viking", "islander_warrior", "wizard"):
        for x, dx in ((-0.09, -0.03), (-0.035, 0.02), (0.03, 0.045), (0.09, 0.03)):
            head.cone((x, 0.09, 0.34), (x + dx, 0.165, 0.235), 0.045, "hair", bend=(0, 0.035, 0.02))
    for s in (-1, 1):
        head.ball((0.055 * s, 0.142, 0.185), 0.022, "eye", 0.8)
        head.ball((0.145 * s, 0.0, 0.18), 0.032, "skin", 0.5)
    head.cone((0, 0.145, 0.15), (0, 0.188, 0.142), 0.022, "skin")
    if kind == "islander_man":  # opaska z liści
        for k in range(12):
            a = 2 * pi * k / 12
            head.cone((0.145 * sin(a), 0.15 * cos(a), 0.28), (0.2 * sin(a), 0.2 * cos(a), 0.4), 0.032, "accent")
    if kind == "islander_woman":  # długie włosy i kwiat za uchem
        head.tube([(0, -0.1, 0.3, 0.14, 0.08), (0, -0.14, 0.05, 0.16, 0.065), (0, -0.16, -0.25, 0.15, 0.05),
                   (0, -0.16, -0.48, 0.05, 0.02)], sides=10, steps=4, mat="hair", around=1)
        for k in range(5):
            a = 2 * pi * k / 5
            head.ball((0.155, 0.05 + 0.045 * cos(a), 0.27 + 0.045 * sin(a)), 0.034, "cape", 0.6)
        head.ball((0.175, 0.05, 0.27), 0.025, "metal")
    if kind == "islander_warrior":  # hełm z grzebieniem z piór (mahiole)
        head.tube([(0, 0, 0.24, 0.168, 0.176), (0, 0, 0.3, 0.166, 0.172), (0, 0, 0.39, 0.11, 0.12),
                   (0, 0, 0.44, 0.015, 0.015)], sides=14, steps=3, mat="cape", around=1)
        head.tube([(0, 0.2, 0.3, 0.035, 0.05), (0, 0.16, 0.46, 0.04, 0.08), (0, 0, 0.53, 0.04, 0.09),
                   (0, -0.16, 0.45, 0.04, 0.08), (0, -0.21, 0.26, 0.03, 0.04)], sides=8, steps=4, mat="metal", around=1)
    if kind == "wizard":  # spiczasty kapelusz i broda do pasa
        head.tube([(0, 0, 0.25, 0.33, 0.33), (0, 0, 0.27, 0.32, 0.32), (0, 0, 0.29, 0.18, 0.185),
                   (0, 0, 0.42, 0.145, 0.15), (0.02, -0.04, 0.62, 0.085, 0.085), (0.05, -0.15, 0.8, 0.035, 0.035),
                   (0.07, -0.25, 0.84, 0.004, 0.004)], sides=16, steps=3, mat="cape", around=1)
        head.tube([(0, 0, 0.29, 0.186, 0.191), (0, 0, 0.32, 0.182, 0.187), (0, 0, 0.35, 0.172, 0.177)],
                  sides=16, steps=1, mat="metal", around=1)
        for x, z in ((-0.1, -0.02), (-0.055, -0.22), (0, -0.36), (0.055, -0.22), (0.1, -0.02)):
            head.cone((x, 0.1, 0.11), (x * 0.6, 0.2, z), 0.06, "hair", bend=(0, 0.05, 0))
        for s in (-1, 1):
            head.cone((0.01 * s, 0.165, 0.125), (0.13 * s, 0.16, 0.04), 0.024, "hair")
            head.cone((0.03 * s, 0.15, 0.235), (0.1 * s, 0.155, 0.24), 0.018, "hair")
    if kind == "viking":  # hełm z rogami i broda
        head.tube([(0, 0, 0.235, 0.172, 0.178), (0, 0, 0.29, 0.168, 0.172), (0, 0, 0.38, 0.115, 0.12),
                   (0, 0, 0.44, 0.015, 0.015)], sides=14, steps=3, mat="metal", around=1)
        head.tube([(0, 0, 0.225, 0.18, 0.186), (0, 0, 0.25, 0.186, 0.192), (0, 0, 0.275, 0.18, 0.186)],
                  sides=14, steps=1, mat="leather", around=1)
        head.tube([(0, 0.175, 0.26, 0.02, 0.012), (0, 0.185, 0.14, 0.018, 0.012)], sides=6, steps=1, mat="metal")
        for s in (-1, 1):
            head.cone((0.15 * s, 0, 0.32), (0.33 * s, 0.03, 0.56), 0.048, "accent", bend=(0.075 * s, 0, -0.05))
        for x, z in ((-0.09, -0.02), (-0.045, -0.1), (0, -0.15), (0.045, -0.1), (0.09, -0.02)):
            head.cone((x, 0.1, 0.1), (x * 0.8, 0.17, z), 0.055, "hair")
        for s in (-1, 1):
            head.cone((0.01 * s, 0.16, 0.118), (0.09 * s, 0.15, 0.075), 0.022, "hair")
    head.build()


def limbs(root, torso, kind):
    bare = kind.startswith("islander")
    arm = Part("Arm", torso, (0.215, 0, 0.49))
    arm.tube([(-0.02, 0, 0.04, 0.05, 0.055), (0.02, 0, -0.02, 0.075, 0.078), (0.035, 0, -0.25, 0.055, 0.058)],
             sides=10, steps=4, mat="skin" if bare else "tunic", around=1)
    arm.tube([(0.035, 0, -0.22, 0.045, 0.045), (0.04, 0.02, -0.42, 0.038, 0.038)],
             sides=10, steps=2, mat="skin", around=1)
    arm.tube([(0.04, 0.018, -0.36, 0.05, 0.05), (0.042, 0.025, -0.46, 0.048, 0.052),
              (0.042, 0.035, -0.54, 0.045, 0.055), (0.042, 0.04, -0.59, 0.01, 0.01)],
             sides=10, steps=3, mat="skin" if bare else "leather", around=1)
    if bare:
        ring(arm, -0.36, 0.05, 0.055, 7, 0.02, ["accent", "cape"], y=0.015)
    thigh = Part("Thigh", root, (0.092, 0, HIP))
    thigh.tube([(0, 0, 0.05, 0.075, 0.08), (0, 0, -0.1, 0.092, 0.1), (0, 0, -0.42, 0.066, 0.07)],
               sides=10, steps=4, mat="skin" if bare else "trousers", around=1)
    shin = Part("Shin", None, (0, 0, -0.41))
    low, foot = ("skin", "skin") if bare else ("trousers", "leather")
    shin.tube([(0, 0, 0.04, 0.05, 0.05), (0, 0, 0, 0.066, 0.07), (0, -0.01, -0.2, 0.058, 0.062)],
              sides=10, steps=3, mat=low, around=1)
    thick = 0.72 if bare else 1.0
    shin.tube([(0, -0.005, -0.12, 0.078 * thick, 0.082 * thick), (0, -0.01, -0.28, 0.062 * thick, 0.066 * thick),
               (0, 0, -0.37, 0.066 * thick, 0.075 * thick), (0, 0, -0.43, 0.06, 0.07)],
              sides=10, steps=3, mat=foot, around=1)
    shin.tube([(0, -0.07, -0.385, 0.05, 0.04), (0, 0.05, -0.385, 0.066, 0.045),
               (0, 0.16, -0.395, 0.055, 0.033), (0, 0.2, -0.4, 0.02, 0.02)],
              sides=10, steps=3, mat=foot, around=1)
    if kind == "viking":
        ring(shin, -0.13, 0.08, 0.085, 9, 0.035, ["accent"])
    for side, mirror in (("R", False), ("L", True)):
        built = arm.build(mirror, f"Arm{side}")
        if kind == "islander_warrior" and side == "R":  # włócznia
            spear = Part("Spear", built, (0.042, 0.04, -0.53))
            spear.tube([(0, -0.75, 0, 0.018, 0.018), (0, 1.15, 0, 0.018, 0.018)], sides=6, steps=1, mat="wood")
            spear.tube([(0, 1.1, 0, 0.022, 0.022), (0, 1.2, 0, 0.055, 0.02), (0, 1.5, 0, 0.004, 0.004)], sides=6, steps=2, mat="accent")
            spear.build()
        if kind == "wizard" and side == "R":  # kostur z kryształem
            staff = Part("Staff", built, (0.042, 0.05, -0.53))
            staff.tube([(0, 0, -0.3, 0.02, 0.02), (0.01, 0, 0.5, 0.022, 0.022), (0, 0, 1.15, 0.026, 0.026)],
                       sides=7, steps=3, mat="wood", around=1)
            for a in range(3):
                staff.cone((0, 0, 1.12), (0.09 * cos(2.1 * a), 0.09 * sin(2.1 * a), 1.36), 0.022, "wood",
                           bend=(0.05 * cos(2.1 * a), 0.05 * sin(2.1 * a), 0))
            staff.ball((0, 0, 1.27), 0.075, "accent")
            staff.build()
        if kind == "viking" and side == "R":  # topór
            axe = Part("Axe", built, (0.042, 0.04, -0.53))
            axe.tube([(0, -0.18, 0, 0.018, 0.018), (0, 0.55, 0, 0.018, 0.018)], sides=6, steps=1, mat="wood")
            axe.tube([(0, 0.46, 0.03, 0.022, 0.05), (0, 0.47, 0.12, 0.016, 0.09), (0, 0.48, 0.2, 0.004, 0.15)],
                     sides=8, steps=2, mat="metal")
            axe.build()
        if kind == "viking" and side == "L":  # okrągła tarcza
            shield = Part("Shield", built, (-0.1, 0.02, -0.4))
            shield.tube([(0.02, 0, 0, 0.33, 0.33), (-0.02, 0, 0, 0.33, 0.33), (-0.05, 0, 0, 0.12, 0.12)],
                        sides=18, steps=1, mat="tunic", around=1)
            shield.tube([(0.03, 0, 0, 0.35, 0.35), (-0.028, 0, 0, 0.35, 0.35), (-0.029, 0, 0, 0.29, 0.29)],
                        sides=18, steps=1, mat="metal", around=1)
            shield.ball((-0.06, 0, 0), 0.075, "metal")
            shield.build()
        shin.parent = thigh.build(mirror, f"Thigh{side}")
        shin.build(mirror, f"Shin{side}")


def person(kind):
    start(SLOTS)
    root = empty("Rider")
    torso = torso_part(root, kind)
    head_part(torso, kind)
    if kind in ("rider", "viking", "islander_warrior"):
        cape = Part("Cape", torso, (0, -0.1, 0.56))
        cape.tube([(0, 0.02, 0.02, 0.15, 0.03), (0, -0.05, -0.12, 0.205, 0.022), (0, -0.09, -0.45, 0.25, 0.018),
                   (0, -0.15, -0.95, 0.31, 0.012)], sides=14, steps=4, mat="cape", around=1)
        cape.build()
    limbs(root, torso, kind)
    export(MODELS / f"{kind}.glb")


for kind in ("rider", "islander_man", "islander_woman", "islander_warrior", "viking", "wizard"):
    person(kind)

# --- ryba --------------------------------------------------------------------
start(["fish", "fin", "eye"])
fish = Part("Fish", empty("Root"))
fish.tube([(0, 0.42, 0, 0.02, 0.03), (0, 0.3, 0, 0.08, 0.12), (0, 0.05, 0, 0.11, 0.18),
           (0, -0.25, 0, 0.05, 0.08), (0, -0.36, 0, 0.025, 0.045)], sides=12, steps=4, around=1)
fish.tube([(0, -0.33, 0, 0.02, 0.04), (0, -0.48, 0, 0.018, 0.17), (0, -0.58, 0, 0.008, 0.2)],
          sides=8, steps=3, mat="fin")
fish.cone((0, 0.05, 0.14), (0, -0.16, 0.32), 0.07, "fin")
for s in (-1, 1):
    fish.cone((0.09 * s, 0.1, -0.04), (0.22 * s, -0.06, -0.1), 0.04, "fin")
    fish.ball((0.075 * s, 0.29, 0.03), 0.025, "eye", 0.6)
fish.build()
export(MODELS / "fish.glb")
