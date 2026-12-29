"""Buduje wędkę, spławik, butelkę z mapą i krzyż nad skarbem.

Użycie: blender --background --factory-startup --python tools/models/generate_sea_finds.py [-- nazwa ...]

Wędka wychodzi z początku układu w stronę +Y. Butelka leży na boku, a jej środek jest w zerze.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from mesh_parts import Part, empty, export, natural, start  # noqa: E402

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
SLOTS = ["wood", "timber", "iron", "paint", "bone", "glass"]


def rod():
    p = Part("Rod", empty("Rodroot"))
    p.tube([(0, -0.3, 0, 0.045, 0.045), (0, 0.15, 0, 0.045, 0.045)], sides=6, steps=1, mat="timber")
    p.tube([(0, 0.15, 0, 0.032, 0.032), (0, 1.2, 0.02, 0.026, 0.026), (0, 2.3, -0.1, 0.014, 0.014)], sides=5, steps=2, mat="wood")
    p.tube([(-0.05, 0.02, -0.06, 0.05, 0.05), (0.05, 0.02, -0.06, 0.05, 0.05)], sides=8, steps=1, mat="iron")
    p.build()


def bobber():
    p = Part("Bobber", empty("Bobberroot"))
    p.ball((0, 0, 0.0), 0.13, "bone", 1.0)
    p.tube([(0, 0, 0.02, 0.134, 0.134), (0, 0, 0.08, 0.108, 0.108), (0, 0, 0.13, 0.03, 0.03)], sides=10, steps=1, mat="paint")
    p.tube([(0, 0, 0.1, 0.015, 0.015), (0, 0, 0.3, 0.012, 0.012)], sides=5, steps=1, mat="paint")
    p.build()


def bottle():
    p = Part("Bottle", empty("Bottleroot"))
    p.tube([(0, -0.42, 0, 0.03, 0.03), (0, -0.4, 0, 0.15, 0.15), (0, 0.08, 0, 0.16, 0.16), (0, 0.24, 0, 0.07, 0.07), (0, 0.42, 0, 0.055, 0.055)], sides=10, steps=1, mat="glass")
    p.tube([(0, 0.4, 0, 0.05, 0.05), (0, 0.5, 0, 0.06, 0.06)], sides=8, steps=1, mat="wood")
    p.tube([(0, -0.24, -0.02, 0.09, 0.09), (0, 0.06, -0.02, 0.09, 0.09)], sides=8, steps=1, mat="bone")
    p.tube([(0, -0.11, -0.02, 0.096, 0.096), (0, -0.07, -0.02, 0.096, 0.096)], sides=8, steps=1, mat="paint")
    p.build()


def treasurecross():
    p = Part("Cross", empty("Crossroot"))
    for way in (-1, 1):
        z = 0.12 + 0.04 * way
        p.tube([(-0.85, -0.85 * way, z, 0.15, 0.06), (0.85, 0.85 * way, z, 0.15, 0.06)], sides=4, steps=1, mat="paint")
    natural(p, 4, small={"paint": 0.03}, shade=0.3)
    p.build()


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for build in (rod, bobber, bottle, treasurecross):
        if not wanted or build.__name__ in wanted:
            start(SLOTS)
            build()
            export(MODELS / f"{build.__name__}.glb")
