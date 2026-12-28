"""Buduje zwierzęta: turtle, seal, bear, wolf, fox, bird, eagle, goose, whale oraz kryształy lodu icecrystals (.glb).

Użycie: blender --background --factory-startup --python tools/models/generate_animals.py
Każde zwierzę ma części Body, Head i kończyny Limb1..Limb4, którymi porusza gra.
"""

import sys
from math import cos, pi, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"


def fur(part, name, size):
    """Sierść i pióra: lekkie nierówności, ciemniejszy spód i plamy jaśniejsze lub ciemniejsze."""
    natural(part, name + part.name, small={"main": 0.03 * size, "second": 0.02 * size}, shade=0.4)


def animal(name, body, head, head_at, limbs, size=1.0):
    start(["main", "second", "dark", "beak"])
    root = empty("Animal")
    trunk = Part("Body", root)
    body(trunk)
    fur(trunk, name, size)
    built = trunk.build()
    skull = Part("Head", built, head_at)
    head(skull)
    fur(skull, name, size)
    skull.build()
    for i, (at, shape) in enumerate(limbs, 1):
        limb = Part(f"Limb{i}", built, at)
        shape(limb)
        fur(limb, name, size)
        limb.build()
    export(MODELS / f"{name}.glb")


def eyes(p, x, y, z, r):
    for s in (-1, 1):
        p.ball((x * s, y, z), r, "dark")


def turtle_body(p):
    p.tube([(0, -0.62, 0.2, 0.05, 0.03), (0, -0.45, 0.24, 0.36, 0.13), (0, 0, 0.27, 0.5, 0.24), (0, 0.4, 0.25, 0.4, 0.15),
            (0, 0.58, 0.22, 0.1, 0.05)], sides=14, steps=3, mat="second", around=2)
    p.tube([(0, -0.55, 0.13, 0.1, 0.03), (0, 0, 0.12, 0.44, 0.06), (0, 0.5, 0.13, 0.12, 0.03)], sides=10, steps=3, mat="main")


def turtle_head(p):
    p.tube([(0, -0.1, 0, 0.1, 0.08), (0, 0.12, 0.05, 0.11, 0.1), (0, 0.3, 0.05, 0.1, 0.085), (0, 0.38, 0.02, 0.02, 0.02)],
           sides=9, steps=3, mat="main", around=1)
    eyes(p, 0.085, 0.24, 0.09, 0.026)


def flipper(side, back, long):
    def shape(p):
        p.tube([(0, 0, 0, 0.09, 0.04), (side * long * 0.55, -back * 0.4, -0.04, 0.13, 0.025), (side * long, -back, -0.08, 0.02, 0.01)],
               sides=8, steps=3, mat="main", around=1)
    return shape


animal("turtle", turtle_body, turtle_head, (0, 0.52, 0.2), [
    ((0.36, 0.3, 0.17), flipper(1, 0.32, 0.6)), ((-0.36, 0.3, 0.17), flipper(-1, 0.32, 0.6)),
    ((0.3, -0.42, 0.15), flipper(1, 0.2, 0.3)), ((-0.3, -0.42, 0.15), flipper(-1, 0.2, 0.3))])


def seal_body(p):
    p.tube([(0, -1.05, 0.1, 0.05, 0.05), (0, -0.7, 0.17, 0.17, 0.15), (0, 0, 0.32, 0.36, 0.31), (0, 0.5, 0.42, 0.28, 0.3),
            (0, 0.72, 0.6, 0.19, 0.2)], sides=14, steps=4, mat="main", around=1)
    for k in range(6):
        y, turn = -0.5 + 0.17 * k, 1.1 * sin(k * 2.1)  # plamki leżą na grzbiecie
        t = min((y + 0.7) / 0.7, 1.0)
        wide, tall = 0.17 + 0.19 * t, 0.15 + 0.16 * t
        p.ball((wide * sin(turn), y, 0.17 + 0.15 * t + 0.2 * max(y, 0) + tall * cos(turn) - 0.02), 0.055, "second")


def seal_head(p):
    p.tube([(0, -0.12, -0.05, 0.17, 0.18), (0, 0.08, 0.05, 0.19, 0.18), (0, 0.28, 0.02, 0.12, 0.1), (0, 0.36, 0.0, 0.05, 0.05)],
           sides=12, steps=3, mat="main", around=1)
    p.ball((0, 0.37, 0.05), 0.04, "dark")
    eyes(p, 0.12, 0.19, 0.12, 0.034)


animal("seal", seal_body, seal_head, (0, 0.74, 0.68), [
    ((0.26, 0.38, 0.26), flipper(1, 0.15, 0.34)), ((-0.26, 0.38, 0.26), flipper(-1, 0.15, 0.34)),
    ((0.05, -1.0, 0.12), flipper(0.5, 0.3, 0.3)), ((-0.05, -1.0, 0.12), flipper(-0.5, 0.3, 0.3))])


def bear_body(p):
    p.tube([(0, -1.05, 0.95, 0.12, 0.14), (0, -0.8, 1.0, 0.42, 0.45), (0, -0.1, 1.0, 0.48, 0.5), (0, 0.6, 1.1, 0.42, 0.45),
            (0, 1.0, 1.2, 0.26, 0.3)], sides=14, steps=4, mat="main", around=2)
    p.ball((0, -1.12, 1.0), 0.11, "main")


def bear_head(p):
    p.tube([(0, -0.34, -0.1, 0.27, 0.29), (0, 0.15, 0.06, 0.25, 0.23), (0, 0.4, 0.0, 0.14, 0.13), (0, 0.6, -0.02, 0.11, 0.1), (0, 0.65, -0.02, 0.03, 0.03)],
           sides=12, steps=3, mat="main", around=1)
    p.ball((0, 0.64, 0.04), 0.055, "dark")
    eyes(p, 0.12, 0.34, 0.14, 0.03)
    for s in (-1, 1):
        p.ball((0.19 * s, 0.05, 0.27), 0.08, "second")


def paw(p):
    p.tube([(0, 0, 0.1, 0.2, 0.24), (0, 0.02, -0.35, 0.15, 0.17), (0, 0, -0.78, 0.13, 0.14)], sides=9, steps=3, mat="main", around=1)
    p.tube([(0, -0.1, -0.76, 0.12, 0.08), (0, 0.12, -0.77, 0.15, 0.08), (0, 0.24, -0.79, 0.05, 0.04)], sides=8, steps=2, mat="main")
    for x in (-0.08, 0, 0.08):
        p.cone((x, 0.22, -0.78), (x, 0.32, -0.82), 0.022, "dark")


animal("bear", bear_body, bear_head, (0, 1.12, 1.3), [
    ((0.28, 0.62, 0.85), paw), ((-0.28, 0.62, 0.85), paw), ((0.28, -0.68, 0.85), paw), ((-0.28, -0.68, 0.85), paw)])


def bird_body(p):
    p.tube([(0, -0.42, 0, 0.1, 0.015), (0, -0.2, 0, 0.06, 0.05), (0, 0.05, 0, 0.1, 0.1), (0, 0.22, 0.03, 0.05, 0.05)],
           sides=8, steps=3, mat="main", around=1)


def bird_head(p):
    p.ball((0, 0.04, 0.02), 0.075, "main")
    p.cone((0, 0.09, 0.01), (0, 0.23, -0.02), 0.035, "second")
    eyes(p, 0.05, 0.08, 0.04, 0.013)


def bird_wing(s):
    def shape(p):
        p.tube([(0, 0, 0, 0.1, 0.02), (0.28 * s, 0.03, 0.03, 0.09, 0.012), (0.62 * s, -0.12, 0, 0.01, 0.005)], sides=6, steps=3, mat="main")
    return shape


animal("bird", bird_body, bird_head, (0, 0.24, 0.05), [((0.06, 0.05, 0.03), bird_wing(1)), ((-0.06, 0.05, 0.03), bird_wing(-1))])


def eagle_body(p):
    p.tube([(0, -0.42, 0, 0.07, 0.05), (0, -0.15, 0, 0.13, 0.12), (0, 0.18, 0, 0.15, 0.14), (0, 0.42, 0.04, 0.08, 0.08)],
           sides=10, steps=3, mat="main", around=1)
    p.tube([(0, -0.34, 0, 0.07, 0.03), (0, -0.6, 0, 0.17, 0.02), (0, -0.74, -0.01, 0.13, 0.01)], sides=8, steps=3, mat="second")


def eagle_head(p):
    p.tube([(0, -0.08, -0.02, 0.09, 0.09), (0, 0.06, 0.02, 0.1, 0.095), (0, 0.16, 0.01, 0.05, 0.05)], sides=9, steps=3, mat="second")
    p.cone((0, 0.13, 0.01), (0, 0.29, -0.07), 0.045, "beak", bend=(0, 0.03, 0.03))
    eyes(p, 0.075, 0.1, 0.05, 0.018)


def eagle_wing(s):
    def shape(p):
        p.tube([(0, 0, 0, 0.2, 0.035), (0.45 * s, 0.07, 0.05, 0.23, 0.028), (0.95 * s, 0.02, 0.06, 0.18, 0.016)],
               sides=8, steps=4, mat="main")
        for k in range(5):  # rozłożone lotki na końcu skrzydła
            y = 0.15 - 0.075 * k
            p.tube([(0.88 * s, y, 0.06, 0.04, 0.012), (1.12 * s, y * 1.5 - 0.02, 0.09, 0.035, 0.008),
                    (1.36 * s - 0.05 * k * s, y * 2.0 - 0.06, 0.15, 0.008, 0.004)], sides=6, steps=2, mat="dark")
    return shape


animal("eagle", eagle_body, eagle_head, (0, 0.46, 0.06), [((0.1, 0.1, 0.05), eagle_wing(1)), ((-0.1, 0.1, 0.05), eagle_wing(-1))])


def goose_body(p):
    p.tube([(0, -0.5, 0.02, 0.09, 0.015), (0, -0.25, 0, 0.12, 0.1), (0, 0.08, 0, 0.16, 0.15), (0, 0.32, 0.03, 0.08, 0.08),
            (0, 0.62, 0.06, 0.04, 0.045)], sides=10, steps=3, mat="main", around=1)
    p.tube([(0, -0.3, -0.05, 0.05, 0.05), (0, 0.05, -0.04, 0.13, 0.125), (0, 0.28, 0, 0.05, 0.05)], sides=9, steps=3, mat="second")


def goose_head(p):
    p.tube([(0, -0.06, 0, 0.04, 0.045), (0, 0.05, 0.01, 0.06, 0.06), (0, 0.12, 0, 0.035, 0.03)], sides=8, steps=3, mat="dark")
    p.cone((0, 0.1, 0), (0, 0.23, -0.02), 0.032, "beak")


def goose_wing(s):
    def shape(p):
        p.tube([(0, 0, 0, 0.15, 0.03), (0.35 * s, 0.05, 0.04, 0.14, 0.02), (0.65 * s, -0.04, 0.03, 0.1, 0.012)], sides=7, steps=3, mat="main")
        p.tube([(0.6 * s, -0.03, 0.03, 0.1, 0.012), (0.98 * s, -0.22, 0, 0.01, 0.005)], sides=7, steps=3, mat="dark")
    return shape


animal("goose", goose_body, goose_head, (0, 0.66, 0.07), [((0.09, 0.1, 0.05), goose_wing(1)), ((-0.09, 0.1, 0.05), goose_wing(-1))])


def canine(name, height, slim, tail, ear, muzzle, socks, skull):
    """Wilk i lis: ta sama budowa, inne proporcje."""
    h = height

    def body(p):
        p.tube([(0, -0.6, h, 0.08 * slim, 0.09 * slim), (0, -0.45, h + 0.01, 0.17 * slim, 0.19 * slim), (0, -0.1, h - 0.01, 0.16 * slim, 0.18 * slim),
                (0, 0.28, h, 0.2 * slim, 0.25 * slim), (0, 0.48, h + 0.1, 0.19 * slim, 0.23 * slim), (0, 0.66, h + 0.2, 0.15 * slim, 0.17 * slim)],
               sides=14, steps=4, mat="main", around=1)
        p.tube([(0, -0.3, h - 0.1 * slim, 0.09 * slim, 0.08 * slim), (0, 0.25, h - 0.08 * slim, 0.15 * slim, 0.2 * slim),
                (0, 0.5, h + 0.02, 0.16 * slim, 0.2 * slim), (0, 0.66, h + 0.12, 0.11 * slim, 0.13 * slim)], sides=12, steps=4, mat="second", around=1)
        p.tube([(0, -0.55, h + 0.04, 0.05, 0.05), (0, -0.55 - 0.45 * tail, h - 0.16, 0.12 * tail, 0.12 * tail),
                (0, -0.55 - 0.72 * tail, h - 0.3, 0.09 * tail, 0.09 * tail)], sides=10, steps=4, mat="main", around=1)
        p.tube([(0, -0.55 - 0.7 * tail, h - 0.29, 0.092 * tail, 0.092 * tail), (0, -0.55 - 1.0 * tail, h - 0.38, 0.01, 0.01)],
               sides=10, steps=3, mat="second", around=1)

    def head(p):
        p.tube([(0, -0.1, -0.02, 0.11, 0.12), (0, 0.06, 0.03, 0.135, 0.125), (0, 0.18, 0.01, 0.09, 0.085), (0, 0.2 + muzzle * 0.6, -0.025, 0.052, 0.05),
                (0, 0.2 + muzzle, -0.03, 0.035, 0.035)], sides=12, steps=4, mat="main", around=1)
        p.tube([(0, 0.04, -0.05, 0.12, 0.08), (0, 0.18, -0.045, 0.082, 0.055), (0, 0.19 + muzzle, -0.055, 0.03, 0.025)],
               sides=10, steps=3, mat="second", around=1)
        p.ball((0, 0.205 + muzzle, -0.014), 0.024, "dark")
        eyes(p, 0.075, 0.155, 0.065, 0.02)
        for s in (-1, 1):  # futro na policzkach i uszy
            p.cone((0.09 * s, 0.06, -0.03), (0.19 * s, -0.08, -0.09), 0.075, "second")
            p.tube([(0.08 * s, 0.02, 0.09, 0.055, 0.035), (0.095 * s, 0.01, 0.09 + ear * 0.6, 0.038, 0.02), (0.1 * s, 0, 0.1 + ear, 0.004, 0.004)],
                   sides=8, steps=3, mat="main")
            p.tube([(0.082 * s, 0.045, 0.1, 0.03, 0.012), (0.098 * s, 0.026, 0.09 + ear * 0.75, 0.008, 0.005)], sides=6, steps=2, mat="dark")

    def leg(back):
        def shape(p):
            thick = 1.35 if back else 1.0
            p.tube([(0, 0, 0.04, 0.075 * thick * slim, 0.11 * thick * slim), (0, 0.03 * back, -0.35 * h, 0.05 * slim, 0.065 * thick * slim),
                    (0, -0.07 * back, -0.62 * h, 0.042 * slim, 0.05 * slim), (0, -0.02 * back, -h + 0.05, 0.042 * slim, 0.044 * slim)], sides=8, steps=3, mat="main", around=1)
            p.tube([(0, -0.05, -h + 0.045, 0.036, 0.03), (0, 0.05, -h + 0.035, 0.045, 0.033), (0, 0.1, -h + 0.025, 0.02, 0.015)],
                   sides=8, steps=2, mat=socks)
        return shape

    def big_head(p):
        head(p)
        p.verts = [v * skull for v in p.verts]

    w = 0.12 * slim
    animal(name, body, big_head, (0, 0.72, h + 0.27), [
        ((w, 0.36, h - 0.04), leg(0)), ((-w, 0.36, h - 0.04), leg(0)), ((w, -0.44, h - 0.02), leg(1)), ((-w, -0.44, h - 0.02), leg(1))])


canine("wolf", 0.72, 1.12, 0.75, 0.13, 0.17, "main", 1.38)
canine("fox", 0.5, 0.78, 1.05, 0.19, 0.17, "dark", 1.12)


def whale_body(p):
    p.tube([(0, -4.6, 0.2, 0.18, 0.2), (0, -3.2, 0.1, 0.55, 0.65), (0, -0.8, 0, 1.25, 1.3), (0, 1.8, 0, 1.4, 1.4),
            (0, 3.6, 0.1, 1.0, 0.95), (0, 4.6, 0.15, 0.25, 0.2)], sides=18, steps=4, mat="main", belly=False, around=1)
    p.tube([(0, -1.5, -0.55, 0.7, 0.6), (0, 1.8, -0.35, 1.22, 1.15), (0, 3.6, -0.2, 0.86, 0.75), (0, 4.5, 0.05, 0.2, 0.15)],
           sides=16, steps=4, mat="second", around=1)
    p.cone((0, -1.6, 1.1), (0, -2.4, 1.85), 0.35, "main")
    for s in (-1, 1):  # płetwa ogonowa
        p.tube([(0, -4.4, 0.2, 0.3, 0.1), (0.9 * s, -5.0, 0.25, 0.42, 0.06), (1.9 * s, -5.5, 0.3, 0.04, 0.02)], sides=8, steps=3, mat="main")


def whale_head(p):
    eyes(p, 1.02, 0, 0, 0.09)


def whale_fin(s):
    def shape(p):
        p.tube([(0, 0, 0, 0.3, 0.12), (1.3 * s, -0.7, -0.25, 0.32, 0.07), (2.7 * s, -1.7, -0.3, 0.05, 0.03)], sides=8, steps=3, mat="second")
    return shape


animal("whale", whale_body, whale_head, (0, 3.2, 0.1), [((1.1, 2.0, -0.4), whale_fin(1)), ((-1.1, 2.0, -0.4), whale_fin(-1))], 2.5)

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
