"""Buduje potwory i strażników pięciu lochów na dalszych wyspach; lista jest w BUILDERS.

Użycie: blender --background --factory-startup --python tools/models/generate_cave_monsters.py [-- nazwa ...]

Dwunożne mają kości jeźdźca (rusza nimi RiderModel), pająki kości z SpiderModel, a szlam jedną kość.
"""

import random
import sys
from math import cos, pi, sin
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from generate_folk_village import ALL_SLOTS  # noqa: E402
from generate_monsters import bones  # noqa: E402
from generate_rider import ARM, ELBOW, GRIP, HIP, LEG, MODELS, NECK, everything, human, limb, place  # noqa: E402
from generate_village import box  # noqa: E402
from mesh_parts import Part, blob, export, start  # noqa: E402
from skin import Mirror, Shape, Skin, Tube, smooth  # noqa: E402

TRUNK = Tube([(0, 0, 0.7, 0.2, 0.15), (0, 0, 1.1, 0.2, 0.15), (0, 0, 1.4, 0.15, 0.1)], 2)
SKULL = Tube([(0, 0, 1.38, 0.1, 0.1), (0, 0.01, 1.6, 0.15, 0.15), (0, 0, 1.8, 0.05, 0.05)], 2)


def beast(name, legs=True):
    start(ALL_SLOTS)
    kept = bones()
    if not legs:
        kept = {bone: at for bone, at in kept.items() if not bone.startswith(("Thigh", "Shin"))}
    skin = Skin("Rider", kept)
    skin.file = name
    return skin


def save(skin):
    skin.build()
    export(MODELS / f"{skin.file}.glb")


def body(belly, chest, arm, leg, fist=0.07, hunch=0.0):
    """Tęga postać z jednej bryły: tułów, ręce, nogi i pięści. Liczby to grubości."""
    whole = Shape()
    whole.tube([(0, 0, 0.78, belly * 0.8, belly * 0.7), (0, 0.02, 0.95, belly, belly * 0.85), (0, 0, 1.15, (belly + chest) / 2, chest * 0.72),
                (0, -hunch, 1.3, chest, chest * 0.7), (0, -hunch * 0.5, 1.4, chest * 0.55, chest * 0.5)], 0.05)
    whole.add(limb([(0, 0, 0.0, arm * 1.25, arm * 1.25), (0, 0, -0.14, arm, arm), (0, 0, -ELBOW, arm * 0.85, arm * 0.85), (0, 0, -0.42, arm * 1.05, arm * 1.05),
                    (0, 0, -0.52, arm * 0.8, arm * 0.8), (0, 0, -0.58, fist, fist), (0, 0, -0.63, fist * 0.7, fist * 0.7)]), 0.05, both=True)
    whole.tube([(0.1, 0, 0.84, leg * 1.2, leg * 1.2), (0.12, 0, 0.6, leg, leg), (0.125, 0, 0.42, leg * 0.8, leg * 0.85), (0.125, -0.01, 0.2, leg * 0.85, leg * 0.9),
                (0.125, 0, 0.07, leg * 0.8, leg * 0.8)], 0.05, both=True)
    whole.tube([(0.125, -0.05, 0.045, leg * 0.7, 0.045), (0.13, 0.1, 0.04, leg * 0.8, 0.04)], 0.04, both=True)
    return whole


def dress(skin, shape, mat, triangles, cell=0.013, **more):
    skin.shape(shape, mat, human(skin), [(everything, triangles)], cell, [TRUNK, SKULL, ARM, Mirror(ARM), LEG, Mirror(LEG)], **more)


def rocky(skin, spots, mat, seed):
    """Nierówne skały przypięte do kości: (kość, punkt, promień). Na rękach punkt jest w układzie ręki."""
    rng = random.Random(seed)
    for bone, at, r in spots:
        for side in ("R", "L") if bone in ("Arm", "Forearm", "Thigh", "Shin") else ("",):
            part = Part("Rock")
            blob(part, at, r, mat, rng, 0.9)
            on_arm = bone in ("Arm", "Forearm")
            if side == "L":
                skin.part(part, bone + "R", place if on_arm else None).mirrored(bone + "L", keep=False)
            else:
                skin.part(part, bone + side, place if on_arm else None)


def glare(part, wide, z, y, r, mat):
    for s in (-1, 1):
        part.ball((wide * s, y, z), r, mat, squash=1.2)


def lavaling(boss=False):
    """Żywiołak lawy: ogień w środku, na nim skorupa z zastygłych skał. Golem jest większy i ma rogi."""
    skin = beast("magmagolem" if boss else "lavaling")
    k = 1.25 if boss else 1.0
    dress(skin, body(0.16 * k, 0.2 * k, 0.062 * k, 0.082 * k, 0.085 * k, 0.03), "lava", 1700)
    rocky(skin, [("Torso", (0, 0.09, 1.24), 0.16 * k), ("Torso", (0, -0.12, 1.22), 0.2 * k), ("Torso", (0.13 * k, 0.03, 1.33), 0.13 * k), ("Torso", (-0.13 * k, 0.03, 1.33), 0.13 * k),
                 ("Torso", (0.06, 0.11, 1.05), 0.12 * k), ("Torso", (-0.08, 0.1, 1.0), 0.1 * k), ("Torso", (0.02, -0.11, 1.0), 0.14 * k), ("Hips", (0.08, 0.05, 0.9), 0.13 * k), ("Hips", (-0.09, -0.02, 0.9), 0.14 * k),
                 ("Arm", (0.02, 0, 0.02), 0.115 * k), ("Arm", (0.01, 0, -0.16), 0.08 * k), ("Forearm", (0.01, 0, -0.4), 0.1 * k), ("Forearm", (0, 0, -0.58), 0.115 * k),
                 ("Thigh", (0.125, 0.01, 0.74), 0.105 * k), ("Thigh", (0.125, 0.0, 0.58), 0.1 * k), ("Shin", (0.13, 0.02, 0.42), 0.095 * k), ("Shin", (0.13, 0.0, 0.26), 0.105 * k), ("Shin", (0.13, 0.04, 0.05), 0.11 * k)], "dark", "lava" + skin.file)
    head = Part("Head")
    rng = random.Random("glowa")
    blob(head, (0, 0.0, NECK + 0.14), 0.15 * k, "dark", rng, 0.95)
    blob(head, (0, 0.06, NECK + 0.02), 0.1 * k, "dark", rng, 0.6)
    glare(head, 0.06 * k, NECK + 0.15, 0.13 * k, 0.032 * k, "lava")
    head.tube([(-0.07 * k, 0.12 * k, NECK + 0.05, 0.012, 0.012), (0, 0.155 * k, NECK + 0.04, 0.016, 0.02), (0.07 * k, 0.12 * k, NECK + 0.05, 0.012, 0.012)], sides=6, steps=2, mat="lava")
    if boss:
        for s in (-1, 1):
            head.tube([(0.12 * s, 0, NECK + 0.24, 0.05, 0.05), (0.26 * s, 0.03, NECK + 0.3, 0.045, 0.045), (0.31 * s, 0.09, NECK + 0.44, 0.02, 0.02), (0.29 * s, 0.13, NECK + 0.52, 0.004, 0.004)],
                      sides=7, steps=3, mat="dark", around=1)
        back = Part("Vents")  # kratery na plecach
        for x, z, r in ((0, 1.36, 0.09), (0.16, 1.22, 0.07), (-0.17, 1.2, 0.07)):
            back.tube([(x, -0.2, z, r * 1.3, r * 1.3), (x, -0.36, z + 0.1, r * 0.8, r * 0.8)], sides=8, steps=1, mat="dark", around=1)
            back.cone((x, -0.34, z + 0.08), (x, -0.5, z + 0.24), r * 0.65, "lava")
        skin.part(back, "Torso")
    for j in range(5 if boss else 7):  # płomienie zamiast włosów
        a = 2 * pi * j / 6
        far = 0.07 * k if j else 0
        head.cone((far * cos(a), far * sin(a) - 0.02, NECK + 0.2), (far * 1.9 * cos(a), far * 1.9 * sin(a) - 0.06, NECK + 0.38 + 0.06 * (j % 2)), 0.05 * k, "lava")
    skin.part(head, "Head")
    save(skin)


def stonegolem():
    """Kamienny golem z kopalni: grube skały, żyły złota i mech."""
    skin = beast("stonegolem")
    bulk = body(0.2, 0.27, 0.085, 0.115, 0.13, 0.06)
    for at, r in (((0, 0.09, 1.25), (0.25, 0.15, 0.15)), ((0.1, -0.13, 1.33), (0.19, 0.13, 0.13)), ((-0.12, -0.12, 1.2), (0.16, 0.14, 0.17)), ((0.03, 0.1, 0.97), (0.19, 0.12, 0.11))):
        bulk.ball(at, r, 0.02, tilt=0.4)
    for z, r in ((0.02, 0.16), (-0.4, 0.13), (-0.6, 0.15)):  # barki, przedramiona i pięści jak głazy
        bulk.add(limb([(0.01, 0, z + 0.1, r * 0.7, r * 0.75), (0.01, 0, z, r, r), (0.01, 0, z - 0.1, r * 0.75, r * 0.7)], 2), 0.018, both=True)
    for z, r in ((0.66, 0.135), (0.24, 0.14)):
        bulk.ball((0.135, 0.01, z), (r, r * 1.05, r * 0.95), 0.018, both=True, tilt=0.5)
    bulk.ball((0.14, 0.04, 0.06), (0.13, 0.17, 0.08), 0.02, both=True)
    dress(skin, bulk, "stone", 2500, 0.013)
    head = Part("Head")
    blob(head, (0, 0.03, NECK + 0.1), 0.17, "stone", random.Random("g"), 0.8)
    box(head, (-0.13, 0.12, NECK + 0.15), (0.13, 0.215, NECK + 0.2), "stone")
    glare(head, 0.065, NECK + 0.105, 0.16, 0.034, "gold")
    skin.part(head, "Head")
    gold, rng = Part("Ore"), random.Random("ruda")
    for n in range(14):  # bryłki złota
        a, z = rng.uniform(0, 2 * pi), rng.uniform(1.05, 1.4)
        x, y = 0.24 * sin(a), 0.23 * cos(a)
        gold.cone((x * 0.8, y * 0.8, z), (x * 1.12, y * 1.12, z + rng.uniform(-0.02, 0.05)), 0.035, "gold")
    moss = Part("Moss")
    for x, y, z, r in ((0.14, -0.06, 1.46, 0.09), (-0.12, -0.1, 1.47, 0.1), (0.02, -0.2, 1.42, 0.1)):
        moss.ball((x, y, z), r, "leaf", squash=1.1)
        for v in moss.verts[-84:]:
            v.z = z + (v.z - z) * 0.4
    skin.part(gold, "Torso").part(moss, "Torso")
    save(skin)


def icewraith():
    """Lodowy upiór: kaptur, świecące oczy i poszarpana szata. Nie ma nóg, unosi się nad ziemią."""
    skin = beast("icewraith", legs=False)
    cloak = Shape().tube([(0, -0.1, 0.35, 0.1, 0.05), (0, -0.05, 0.6, 0.17, 0.12), (0, 0, 0.9, 0.16, 0.12), (0, 0, 1.2, 0.18, 0.13), (0, -0.01, 1.36, 0.13, 0.1)])
    cloak.add(limb([(0, 0, 0.02, 0.08, 0.08), (0, 0, -ELBOW, 0.065, 0.07), (0, 0, -0.42, 0.075, 0.1), (0, 0, -0.52, 0.085, 0.13)]), 0.05, both=True)
    hood = [(0, -0.03, 1.36, 0.12, 0.11), (0, -0.03, 1.55, 0.15, 0.155), (0, -0.06, 1.72, 0.11, 0.12), (0, -0.16, 1.83, 0.03, 0.03)]
    cloak.tube(hood, 0.04).ball((0, 0.13, 1.59), (0.1, 0.13, 0.13), 0.02, cut=True)

    def weigh(p):
        found = {bone: np.zeros(len(p)) for bone in skin.order}
        x, z = np.abs(p[:, 0]), p[:, 2]
        head = smooth(1.38, 1.48, z) * (x < 0.25)
        arm = smooth(0.17, 0.27, x + smooth(1.2, 1.4, z) * 0.04) * (z > 0.75) * (1 - head)
        fore = smooth(0.34, 0.44, x)
        for side, mine in (("R", p[:, 0] > 0), ("L", p[:, 0] <= 0)):
            found["Arm" + side], found["Forearm" + side] = arm * (1 - fore) * mine, arm * fore * mine
        torso = smooth(0.8, 1.0, z)
        found["Head"] = head
        found["Torso"], found["Hips"] = (1 - head - arm) * torso, (1 - head - arm) * (1 - torso)
        return skin.pack(found)

    skin.shape(cloak, "cloth", weigh, [(everything, 1900)], 0.012, [TRUNK, SKULL, ARM, Mirror(ARM)])
    rags, rng = Part("Rags"), random.Random("upior")
    for n in range(16):
        a = 2 * pi * n / 16
        x, y, long = 0.15 * sin(a), -0.05 + 0.1 * cos(a), rng.uniform(0.25, 0.5)
        rags.tube([(x, y, 0.66, 0.045, 0.012), (x * 1.3, y * 1.3, 0.66 - long * 0.5, 0.038, 0.01), (x * 1.2, y * 1.2 - 0.08, 0.66 - long, 0.005, 0.004)], sides=6, steps=2, mat="cloth", around=1)
    skin.part(rags, "Hips")
    face = Part("Face")
    face.ball((0, 0.03, 1.57), 0.105, "dark")
    glare(face, 0.045, 1.6, 0.125, 0.024, "rune")
    for n in range(5):  # sople na brzegu kaptura
        x = -0.08 + 0.04 * n
        face.cone((x, 0.1 - abs(x) * 0.4, 1.725 - abs(x) * 0.5), (x, 0.12 - abs(x) * 0.4, 1.66 - abs(x) * 0.6), 0.014, "snow")
    skin.part(face, "Head")
    claws = Part("Claws")
    claws.ball((0, 0, -0.52), 0.05, "dark")
    for n in range(4):
        y = -0.045 + 0.03 * n
        claws.tube([(0, y * 0.6, -0.52, 0.014, 0.014), (0.012, y, -0.62, 0.011, 0.011), (-0.03, y * 1.3, -0.72, 0.003, 0.003)], sides=5, steps=2, mat="rune", around=1)
    skin.part(claws, "ForearmR", place).mirrored("ForearmL")
    spikes = Part("Spikes")
    for x, y, z, long in ((0.17, -0.04, 1.36, 0.2), (0.2, 0.02, 1.33, 0.13), (0.12, -0.09, 1.38, 0.15)):
        for s in (-1, 1):
            spikes.cone((x * s, y, z), ((x + long * 0.5) * s, y - 0.05, z + long), 0.035, "rune")
    skin.part(spikes, "Torso")
    save(skin)


def frostjarl():
    """Zamarznięty Jarl: wódz wikingów skuty lodem, z rogatym hełmem, lodową brodą i toporem."""
    skin = beast("frostjarl")
    dress(skin, body(0.19, 0.21, 0.07, 0.095, 0.07), "cloth", 1700)
    armor = Shape().tube([(0, 0, 0.98, 0.2, 0.165), (0, 0.005, 1.15, 0.215, 0.175), (0, 0, 1.3, 0.215, 0.155), (0, 0, 1.36, 0.16, 0.12)])
    skin.shape(armor, "iron", human(skin), [(everything, 420)], 0.016, [TRUNK])
    fur, rng = Part("Fur"), random.Random("jarl")
    for n in range(20):  # futrzany kołnierz
        a = 2 * pi * n / 20
        blob(fur, (0.215 * sin(a), 0.15 * cos(a) - 0.01, 1.37 + rng.uniform(-0.015, 0.02)), 0.062, "snow", rng, 0.8)
    skin.part(fur, "Torso")
    head = Part("Head")
    z = NECK + 0.15
    head.ball((0, 0, z), 0.13, "rune")
    head.ball((0, 0.07, z - 0.05), 0.09, "snow")
    glare(head, 0.047, z + 0.01, 0.118, 0.026, "dark")
    for s in (-1, 1):
        head.ball((0.047 * s, 0.14, z + 0.012), 0.012, "rune")
        head.tube([(0.02 * s, 0.13, z + 0.055, 0.014, 0.014), (0.09 * s, 0.11, z + 0.045, 0.014, 0.014)], sides=5, steps=1, mat="snow")
        head.tube([(0.12 * s, 0, z + 0.09, 0.05, 0.05), (0.24 * s, 0, z + 0.12, 0.042, 0.042), (0.31 * s, 0.03, z + 0.26, 0.024, 0.024), (0.29 * s, 0.05, z + 0.38, 0.004, 0.004)], sides=8, steps=3, mat="bone", around=1)
    head.tube([(0, 0, z + 0.03, 0.142, 0.142), (0, 0, z + 0.08, 0.146, 0.146), (0, 0, z + 0.15, 0.11, 0.11), (0, 0, z + 0.19, 0.03, 0.03)], sides=14, steps=2, mat="iron", around=1)
    head.tube([(0, 0, z + 0.03, 0.15, 0.15), (0, 0, z + 0.065, 0.15, 0.15)], sides=14, steps=1, mat="gold", around=1)
    box(head, (-0.014, 0.12, z - 0.04), (0.014, 0.152, z + 0.05), "gold")
    for n in range(9):  # broda z sopli
        x = -0.088 + 0.022 * n
        head.cone((x, 0.11 - abs(x) * 0.4, z - 0.06), (x * 1.1, 0.16 - abs(x) * 0.5, z - 0.3 + abs(x) * 1.3), 0.03, "snow" if n % 2 else "rune")
    skin.part(head, "Head")
    ice = Part("Ice")
    for x, y, zz, dx, dz in ((0.2, -0.03, 1.36, 0.12, 0.26), (0.14, -0.1, 1.36, 0.05, 0.32), (0.24, 0.03, 1.32, 0.17, 0.12)):
        for s in (-1, 1):
            ice.cone((x * s, y, zz), ((x + dx) * s, y - 0.06, zz + dz), 0.055, "rune")
    skin.part(ice, "Torso")
    kilt = Part("Kilt")
    for n in range(14):
        a = 2 * pi * n / 14
        x, y = 0.2 * sin(a), 0.165 * cos(a)
        kilt.tube([(x, y, 1.0, 0.055, 0.02), (x * 1.18, y * 1.22, 0.78, 0.055, 0.016), (x * 1.2, y * 1.25, 0.6 + 0.04 * (n % 2), 0.02, 0.008)], sides=6, steps=2, mat="snow" if n % 2 else "wood", around=1)
    skin.part(kilt, "Hips")
    gx, _, gz = GRIP
    axe = Part("Axe")
    axe.tube([(gx, -0.3, gz, 0.018, 0.018), (gx, 0.75, gz, 0.02, 0.02)], sides=7, steps=1, mat="wood", around=1)
    for s in (-1, 1):
        axe.tube([(gx, 0.62, gz + 0.02 * s, 0.025, 0.05), (gx, 0.62, gz + 0.12 * s, 0.016, 0.075), (gx, 0.62, gz + 0.26 * s, 0.003, 0.2)], sides=8, steps=2, mat="rune", around=1)
    axe.cone((gx, 0.74, gz), (gx, 0.92, gz), 0.03, "rune")
    skin.part(axe, "ForearmR", place)
    save(skin)


def greatmole():
    """Wielki Kret: futro, ogromne łopaty z pazurami, różowy nos i hełm górnika ze świeczką."""
    skin = beast("greatmole")
    fur = body(0.27, 0.24, 0.085, 0.1, 0.1, 0.03)
    fur.ball((0, 0.05, 0.95), (0.27, 0.25, 0.26), 0.08)
    fur.tube([(0, -0.02, 1.34, 0.18, 0.16), (0, 0.0, 1.52, 0.165, 0.155), (0, 0.13, 1.54, 0.11, 0.1), (0, 0.28, 1.5, 0.055, 0.05)], 0.07)
    dress(skin, fur, "paint", 2300, 0.014, tint=lambda p: (0.82 + 0.18 * np.sin(p[:, 2] * 90 + p[:, 0] * 40))[:, None] * np.ones(3))
    head = Part("Head")
    head.ball((0, 0.335, 1.5), 0.045, "fish")
    for s in (-1, 1):
        head.ball((0.07 * s, 0.14, 1.605), 0.022, "dark")
        for n in range(3):  # wąsy
            head.tube([(0.045 * s, 0.26, 1.49, 0.004, 0.004), (0.2 * s, 0.3, 1.46 + 0.045 * n, 0.002, 0.002)], sides=4, steps=1, mat="bone")
        head.tube([(0.02 * s, 0.25, 1.45, 0.018, 0.012), (0.02 * s, 0.262, 1.385, 0.014, 0.008)], sides=6, steps=1, mat="bone")
    head.tube([(0, -0.03, 1.6, 0.22, 0.22), (0, -0.03, 1.625, 0.225, 0.225), (0, -0.03, 1.64, 0.17, 0.17), (0, -0.03, 1.73, 0.13, 0.13), (0, -0.03, 1.78, 0.04, 0.04)], sides=16, steps=2, mat="iron", around=2)
    head.tube([(0, 0.1, 1.69, 0.05, 0.05), (0, 0.15, 1.71, 0.055, 0.055)], sides=10, steps=1, mat="gold")
    head.ball((0, 0.16, 1.713), 0.042, "flame")
    skin.part(head, "Head")
    paw = Part("Paw")
    paw.tube([(0, 0, -0.5, 0.07, 0.09), (0, 0, -0.6, 0.06, 0.15), (0, 0, -0.68, 0.045, 0.13)], sides=9, steps=2, mat="fish", around=1)
    for n in range(5):
        y = -0.12 + 0.06 * n
        paw.tube([(0, y, -0.66, 0.026, 0.026), (0.01, y * 1.15, -0.78, 0.02, 0.022), (-0.03, y * 1.25, -0.92 + abs(y) * 0.4, 0.003, 0.003)], sides=6, steps=2, mat="bone", around=1)
    skin.part(paw, "ForearmR", place).mirrored("ForearmL")
    toes = Part("Toes")
    for n in range(4):
        toes.cone((0.07 + 0.038 * n, 0.11, 0.04), (0.06 + 0.046 * n, 0.23, 0.015), 0.022, "bone")
    skin.part(toes, "ShinR").mirrored("ShinL")
    save(skin)


def spider(name, queen=False):
    """Pająk: osiem nóg po dwie kości. Królowa ma koronę i wielki, świecący odwłok."""
    start(ALL_SLOTS)
    tree, high = {"Hips": (None, (0, 0, 0.5)), "Torso": ("Hips", (0, -0.12, 0.52)), "Head": ("Hips", (0, 0.2, 0.5))}, 0.5
    legs = []
    for n in range(4):
        a = (0.75, 0.25, -0.3, -0.85)[n]  # odchylenie nogi od boku ku przodowi
        x, y = cos(a), sin(a)
        hip, knee, foot = (0.13 * x, 0.06 + 0.15 * y, high), (0.5 * x, 0.06 + 0.52 * y, high + 0.32), (0.95 * x, 0.06 + 1.0 * y, 0.0)
        legs.append((hip, knee, foot))
        for side, s in (("R", 1), ("L", -1)):
            tree[f"Leg{n}{side}"] = ("Hips", (hip[0] * s, *hip[1:]))
            tree[f"Shin{n}{side}"] = (f"Leg{n}{side}", (knee[0] * s, *knee[1:]))
    skin = Skin("Rider", tree)
    big = 1.35 if queen else 1.0
    rear = Shape().ball((0, -0.42 * big, 0.62 * big ** 0.5), (0.3 * big, 0.38 * big, 0.28 * big), tilt=0.3).ball((0, -0.12, 0.52), (0.1, 0.12, 0.09), 0.05)
    skin.shape(rear, "paint", lambda p: np.tile(skin.only("Torso"), (len(p), 1)), [(everything, 620)], 0.022, [Tube([(0, 0.1, 0.5, 0.2, 0.2), (0, -0.9, 0.7, 0.2, 0.2)], 2)],
               tint=lambda p: (0.75 + 0.25 * np.sign(np.sin(p[:, 1] * 26 + np.abs(p[:, 0]) * 16)))[:, None] * np.ones(3))
    front = Shape().ball((0, 0.05, 0.5), (0.17, 0.2, 0.12)).ball((0, 0.24, 0.49), (0.12, 0.12, 0.1), 0.04)
    skin.shape(front, "paint", lambda p: np.where(p[:, 1:2] > 0.17, skin.only("Head"), skin.only("Hips")), [(everything, 420)], 0.016, [Tube([(0, -0.1, 0.5, 0.15, 0.15), (0, 0.4, 0.5, 0.1, 0.1)], 2)])
    face = Part("Face")
    for x, z, r in ((0.035, 0.53, 0.03), (0.085, 0.545, 0.022), (0.03, 0.585, 0.018), (0.075, 0.59, 0.015)):
        for s in (-1, 1):
            face.ball((x * s, 0.335 - x * 0.45 - (z - 0.53) * 0.6, z), r, "flame" if queen else "rune")
    for s in (-1, 1):  # szczękoczułki
        face.tube([(0.045 * s, 0.31, 0.45, 0.035, 0.035), (0.055 * s, 0.37, 0.38, 0.026, 0.026), (0.03 * s, 0.37, 0.29, 0.004, 0.004)], sides=6, steps=2, mat="dark", around=1)
    if queen:
        for n in range(7):
            a = -1.2 + 0.4 * n
            face.cone((0.09 * sin(a), 0.2, 0.575), (0.17 * sin(a), 0.17, 0.72 + 0.08 * cos(a)), 0.025, "gold")
        dots = Part("Spots")
        for y, z, r in ((-0.3, 1.02, 0.075), (-0.5, 1.055, 0.095), (-0.72, 0.99, 0.07)):
            dots.ball((0, y, z), r, "rune", squash=1.0)
        skin.part(dots, "Torso")
    skin.part(face, "Head")
    for n, (hip, knee, foot) in enumerate(legs):
        upper, lower = Part("Leg"), Part("Shin")
        r = 0.034 * big
        upper.tube([(*hip, r, r), (*[(q + w) / 2 for q, w in zip(hip, knee)], r * 1.15, r * 1.15), (*knee, r * 0.85, r * 0.85)], sides=7, steps=2, mat="paint", around=1)
        upper.ball(knee, r * 1.1, "dark")
        lower.tube([(*knee, r * 0.8, r * 0.8), (*[q * 0.6 + w * 0.4 for q, w in zip(knee, foot)], r * 0.75, r * 0.75), (*foot, r * 0.15, r * 0.15)], sides=6, steps=2, mat="paint", around=1)
        for t in (0.25, 0.5):  # kolce na goleni
            at = [q + (w - q) * t for q, w in zip(knee, foot)]
            lower.cone(at, (at[0] * 1.08, at[1], at[2] + 0.07), 0.012, "dark")
        skin.part(upper, f"Leg{n}R").mirrored(f"Leg{n}L")
        skin.part(lower, f"Shin{n}R").mirrored(f"Shin{n}L")
    skin.build()
    export(MODELS / f"{name}.glb")


def cavespider():
    spider("cavespider")


def spiderqueen():
    spider("spiderqueen", queen=True)


def slime():
    """Szlam: drżąca kropla z wielkimi oczami i liściem na czubku."""
    start(ALL_SLOTS)
    # Rusza się tylko cała kropla, ale zapis skóry potrzebuje czterech kości.
    skin = Skin("Rider", {"Hips": (None, (0, 0, 0.0)), "A": ("Hips", (0, 0, 0)), "B": ("Hips", (0, 0, 0)), "C": ("Hips", (0, 0, 0))})
    drop = Shape().ball((0, 0, 0.36), (0.46, 0.46, 0.4)).ball((0, 0, 0.07), (0.6, 0.6, 0.07), 0.14).ball((0.05, -0.05, 0.78), (0.13, 0.13, 0.12), 0.16)
    for a, far in ((0.4, 0.6), (1.7, 0.66), (2.9, 0.6), (4.2, 0.64), (5.3, 0.62)):
        drop.ball((far * sin(a), far * cos(a), 0.05), (0.15, 0.15, 0.07), 0.08)
    drop.tube([(-0.16, 0.45, 0.27, 0.02, 0.02), (0, 0.5, 0.21, 0.035, 0.045), (0.16, 0.45, 0.27, 0.02, 0.02)], 0.03, cut=True)
    skin.shape(drop, "water", lambda p: np.tile(skin.only("Hips"), (len(p), 1)), [(everything, 1300)], 0.03, [Tube([(0, 0, 0.0, 0.5, 0.5), (0, 0, 0.9, 0.2, 0.2)], 2)],
               tint=lambda p: (0.6 + 0.4 * smooth(0.0, 0.7, p[:, 2]))[:, None] * np.ones(3))
    face, rng = Part("Face"), random.Random("szlam")
    for s, r in ((-1, 0.11), (1, 0.085)):
        face.ball((0.16 * s, 0.36, 0.5), r, "bone")
        face.ball((0.15 * s, 0.36 + r * 0.72, 0.5), r * 0.5, "dark")
    for n in range(9):  # bąble i liść
        a = rng.uniform(0, 2 * pi)
        face.ball((0.42 * sin(a), 0.42 * cos(a), rng.uniform(0.15, 0.5)), rng.uniform(0.03, 0.06), "water")
    face.tube([(0.05, -0.05, 0.89, 0.1, 0.012), (0.14, -0.1, 0.93, 0.11, 0.01), (0.26, -0.16, 0.9, 0.004, 0.004)], sides=6, steps=2, mat="leaf", around=1)
    skin.part(face, "Hips")
    skin.build()
    export(MODELS / "slime.glb")


def bogmonster():
    """Bagienny Potwór: góra mchu i korzeni ze świecącymi oczami, na plecach rosną muchomory."""
    skin = beast("bogmonster")
    hulk = body(0.27, 0.29, 0.095, 0.115, 0.12, 0.08)
    hulk.ball((0, 0.05, 1.47), (0.19, 0.18, 0.17), 0.1)
    dress(skin, hulk, "turf", 2300, 0.015)
    rng = random.Random("bagno")
    head = Part("Head")
    glare(head, 0.08, 1.53, 0.2, 0.038, "rune")
    head.tube([(-0.12, 0.17, 1.42, 0.012, 0.012), (0, 0.22, 1.4, 0.02, 0.035), (0.12, 0.17, 1.42, 0.012, 0.012)], sides=6, steps=2, mat="dark")
    for n in range(4):
        head.cone((-0.075 + 0.05 * n, 0.205, 1.425), (-0.075 + 0.05 * n, 0.225, 1.375), 0.013, "bone")
    for s in (-1, 1):  # poroże z gałęzi
        head.tube([(0.1 * s, 0, 1.6, 0.035, 0.035), (0.2 * s, -0.02, 1.76, 0.028, 0.028), (0.36 * s, 0.0, 1.88, 0.008, 0.008)], sides=6, steps=2, mat="wood", around=1)
        head.tube([(0.2 * s, -0.02, 1.76, 0.022, 0.022), (0.19 * s, 0.05, 1.95, 0.005, 0.005)], sides=5, steps=1, mat="wood", around=1)
    skin.part(head, "Head")
    vines = Part("Vines")
    for n in range(26):  # zwisające pnącza
        a, z = 2 * pi * n / 26, rng.uniform(1.15, 1.42)
        wide = 0.3 if z < 1.3 else 0.24
        x, y, long = wide * sin(a), (wide - 0.05) * cos(a) - 0.03, rng.uniform(0.2, 0.45)
        vines.tube([(x * 0.85, y * 0.85, z, 0.028, 0.02), (x * 1.1, y * 1.12, z - long * 0.5, 0.022, 0.014), (x * 1.1, y * 1.12, z - long, 0.004, 0.004)], sides=5, steps=2, mat="leaf", around=1)
    for x, y, z, r in ((0.12, -0.26, 1.4, 0.1), (-0.1, -0.3, 1.32, 0.075), (0.0, -0.22, 1.5, 0.06), (0.2, -0.2, 1.25, 0.06)):  # muchomory
        vines.tube([(x, y + 0.08, z - 0.05, r * 0.3, r * 0.3), (x, y - 0.03, z + r * 0.8, r * 0.25, r * 0.25)], sides=6, steps=1, mat="bone", around=1)
        vines.tube([(x, y - 0.03, z + r * 0.7, r, r), (x, y - 0.035, z + r * 1.0, r * 0.85, r * 0.85), (x, y - 0.04, z + r * 1.35, r * 0.3, r * 0.3)], sides=9, steps=2, mat="paint", around=1)
    skin.part(vines, "Torso")
    fist = Part("Roots")
    for n in range(5):
        y = -0.1 + 0.05 * n
        fist.tube([(0.02, y, -0.52, 0.03, 0.03), (0.05, y * 1.3, -0.68, 0.024, 0.024), (-0.03, y * 1.4, -0.82, 0.004, 0.004)], sides=6, steps=2, mat="wood", around=1)
    skin.part(fist, "ForearmR", place).mirrored("ForearmL")
    save(skin)


def magmagolem():
    lavaling(boss=True)


BUILDERS = [lavaling, magmagolem, stonegolem, icewraith, frostjarl, greatmole, cavespider, spiderqueen, slime, bogmonster]
if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [build.__name__ for build in BUILDERS]
    for build in BUILDERS:
        if build.__name__ in only:
            build()
