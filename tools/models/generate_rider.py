"""Buduje jeźdźca i rybę: assets/models/rider.glb oraz assets/models/fish.glb.

Użycie: blender --background --factory-startup --python tools/models/generate_rider.py

Postać patrzy w stronę +Y Blendera (-Z w Godocie), ma 1,75 m i stopy na wysokości 0.
Kolory i proporcje ustawia w grze RiderLook, więc ten sam model posłuży innym rasom.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
HIP = 0.84

# --- jeździec ----------------------------------------------------------------
start(["skin", "hair", "tunic", "trousers", "leather", "cape", "eye"])
root = empty("Rider")

torso = Part("Torso", root, (0, 0, HIP))
torso.tube([(0, 0, -0.06, 0.16, 0.12), (0, 0, 0.12, 0.165, 0.125), (0, 0, 0.32, 0.18, 0.13),
            (0, 0, 0.48, 0.215, 0.135), (0, 0, 0.57, 0.15, 0.1), (0, 0, 0.62, 0.065, 0.065)],
           sides=16, steps=4, mat="tunic", around=1)
torso.tube([(0, 0, -0.24, 0.235, 0.19), (0, 0, -0.1, 0.205, 0.16), (0, 0, 0.06, 0.172, 0.132)],
           sides=16, steps=3, mat="tunic", around=1)
torso.tube([(0, 0, 0.015, 0.183, 0.145), (0, 0, 0.05, 0.186, 0.148), (0, 0, 0.085, 0.18, 0.142)],
           sides=16, steps=2, mat="leather", around=1)
torso.ball((0, 0.146, 0.05), 0.032, "eye")
torso_obj = torso.build()

head = Part("Head", torso_obj, (0, 0, 0.6))
head.tube([(0, 0, -0.03, 0.055, 0.055), (0, 0.005, 0.05, 0.075, 0.08), (0, 0.012, 0.1, 0.125, 0.13),
           (0, 0.01, 0.2, 0.145, 0.15), (0, 0, 0.31, 0.12, 0.125), (0, 0, 0.37, 0.02, 0.02)],
          sides=16, steps=4, mat="skin", around=1)
head.tube([(0, -0.055, 0.06, 0.11, 0.085), (0, -0.045, 0.15, 0.152, 0.13), (0, -0.03, 0.25, 0.158, 0.158),
           (0, -0.012, 0.34, 0.125, 0.14), (0, 0, 0.405, 0.03, 0.03)],
          sides=16, steps=4, mat="hair", around=1)
for x, dx in ((-0.09, -0.03), (-0.035, 0.02), (0.03, 0.045), (0.09, 0.03)):
    head.cone((x, 0.09, 0.34), (x + dx, 0.165, 0.235), 0.045, "hair", bend=(0, 0.035, 0.02))
for s in (-1, 1):
    head.ball((0.055 * s, 0.142, 0.185), 0.022, "eye", 0.8)
    head.ball((0.145 * s, 0.0, 0.18), 0.032, "skin", 0.5)
head.cone((0, 0.145, 0.15), (0, 0.188, 0.142), 0.022, "skin")
head.build()

cape = Part("Cape", torso_obj, (0, -0.1, 0.56))
cape.tube([(0, 0.02, 0.02, 0.15, 0.03), (0, -0.05, -0.12, 0.205, 0.022), (0, -0.09, -0.45, 0.25, 0.018),
           (0, -0.15, -0.95, 0.31, 0.012)], sides=14, steps=4, mat="cape", around=1)
cape.build()

arm = Part("Arm", torso_obj, (0.215, 0, 0.49))
arm.tube([(-0.02, 0, 0.04, 0.05, 0.055), (0.02, 0, -0.02, 0.075, 0.078), (0.035, 0, -0.25, 0.055, 0.058)],
         sides=10, steps=4, mat="tunic", around=1)
arm.tube([(0.035, 0, -0.22, 0.045, 0.045), (0.04, 0.02, -0.42, 0.038, 0.038)],
         sides=10, steps=2, mat="skin", around=1)
arm.tube([(0.04, 0.018, -0.36, 0.05, 0.05), (0.042, 0.025, -0.46, 0.048, 0.052),
          (0.042, 0.035, -0.54, 0.045, 0.055), (0.042, 0.04, -0.59, 0.01, 0.01)],
         sides=10, steps=3, mat="leather", around=1)
thigh = Part("Thigh", root, (0.092, 0, HIP))
thigh.tube([(0, 0, 0.05, 0.075, 0.08), (0, 0, -0.1, 0.092, 0.1), (0, 0, -0.42, 0.066, 0.07)],
           sides=10, steps=4, mat="trousers", around=1)
shin = Part("Shin", None, (0, 0, -0.41))
shin.tube([(0, 0, 0.04, 0.05, 0.05), (0, 0, 0, 0.066, 0.07), (0, -0.01, -0.2, 0.058, 0.062)],
          sides=10, steps=3, mat="trousers", around=1)
shin.tube([(0, -0.005, -0.12, 0.078, 0.082), (0, -0.01, -0.28, 0.062, 0.066),
           (0, 0, -0.37, 0.066, 0.075), (0, 0, -0.43, 0.06, 0.07)],
          sides=10, steps=3, mat="leather", around=1)
shin.tube([(0, -0.07, -0.385, 0.05, 0.04), (0, 0.05, -0.385, 0.066, 0.045),
           (0, 0.16, -0.395, 0.055, 0.033), (0, 0.2, -0.4, 0.02, 0.02)],
          sides=10, steps=3, mat="leather", around=1)
for side, mirror in (("R", False), ("L", True)):
    arm.build(mirror, f"Arm{side}")
    shin.parent = thigh.build(mirror, f"Thigh{side}")
    shin.build(mirror, f"Shin{side}")
export(MODELS / "rider.glb")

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
