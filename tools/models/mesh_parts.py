"""Wspólne narzędzia do budowania modeli z ruchomych części (Blender)."""

import random
from math import cos, pi, sin
from pathlib import Path

import bpy
from mathutils import Vector, noise

TILE = 2.2  # ile metrów zajmuje jedno powtórzenie tekstury
MATERIALS = []
MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
PLANT_SLOTS = ["leaves", "bark", "flower", "fruit", "frost", "dark", "stem", "rock", "sprig"]


def start(materials):
    """Czyści scenę i tworzy materiały, które gra podmienia według nazwy."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATERIALS[:] = materials
    for material in materials:
        bpy.data.materials.new(material)


def empty(name):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    return root


def export(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE")
    meshes = [o.data for o in bpy.data.objects if o.type == "MESH"]
    print(path.name, "trójkąty:", sum(len(p.vertices) - 2 for m in meshes for p in m.polygons))


class Part:
    """Jedna ruchoma część: zbiera siatkę, a potem tworzy obiekt."""

    def __init__(self, name, parent=None, at=(0, 0, 0)):
        self.name, self.parent, self.at = name, parent, at
        self.verts, self.faces, self.uvs, self.mats = [], [], [], []
        self.cards = {}  # wierzchołki gałązek: (normalna, jasność 0..1)
        self.shades = None  # kolory wierzchołków, które dodaje natural()

    def face(self, ids, uvs, mat):
        self.faces.append(ids)
        self.uvs.extend(uvs)
        self.mats.append(MATERIALS.index(mat))

    def tube(self, points, sides=14, steps=5, mat=None, belly=False, around=2):
        """Rura przez punkty (x, y, z, promień_w_bok, promień_w_górę), wygładzona."""
        rings = catmull(points, steps)
        mat = mat or MATERIALS[0]
        base, travelled = len(self.verts), 0.0
        for i, p in enumerate(rings):
            here = Vector(p[:3])
            if i:
                travelled += (here - Vector(rings[i - 1][:3])).length
            ahead = Vector(rings[min(i + 1, len(rings) - 1)][:3])
            behind = Vector(rings[max(i - 1, 0)][:3])
            axis = (ahead - behind).normalized()
            ref = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((0, 1, 0))
            side = axis.cross(ref).normalized()
            up = side.cross(axis).normalized()
            for k in range(sides):
                a = 2 * pi * k / sides
                self.verts.append(here + side * sin(a) * p[3] + up * cos(a) * p[4])
            rings[i] = (*p, travelled / TILE)
        for i in range(len(rings) - 1):
            for k in range(sides):
                n = (k + 1) % sides
                a, b = base + i * sides, base + (i + 1) * sides
                v0, v1 = rings[i][5], rings[i + 1][5]
                u0, u1 = around * k / sides, around * (k + 1) / sides
                under = belly and abs((k + 0.5) / sides - 0.5) < 0.17
                self.face([a + k, a + n, b + n, b + k],
                          [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], "belly" if under else mat)
        for start, order in ((base, reversed(range(sides))),
                             (base + (len(rings) - 1) * sides, range(sides))):
            # Zaślepki też potrzebują sensownych UV, inaczej mapa normalnych daje czarne plamy.
            uv = [(0.05 * cos(2 * pi * k / sides), 0.05 * sin(2 * pi * k / sides)) for k in range(sides)]
            order = list(order)
            self.face([start + k for k in order], [uv[k] for k in order], mat)
        return self

    def card(self, root, along, side, normal, light, needles=False):
        """Gałązka: kwadrat z przezroczystą teksturą, od root w stronę along."""
        base, root = len(self.verts), Vector(root)
        self.verts += [root - side, root + side, root + side + along, root - side + along]
        for i in range(4):
            self.cards[base + i] = (Vector(normal).normalized(), light)
        u = 0.5 if needles else 0.0
        self.face([base, base + 1, base + 2, base + 3], [(u, 0), (u + 0.5, 0), (u + 0.5, 1), (u, 1)], "sprig")

    def cone(self, root, tip, radius, mat="horn", bend=(0, 0, 0)):
        root, tip = Vector(root), Vector(tip)
        mid = (root + tip) / 2 + Vector(bend)
        return self.tube([(*root, radius, radius), (*mid, radius * 0.62, radius * 0.62),
                          (*tip, 0.004, 0.004)], sides=7, steps=3, mat=mat)

    def ball(self, at, r, mat, squash=1.0):
        x, y, z = at
        pts = []
        for i in range(7):
            a = pi * i / 6
            pts.append((x, y - r * cos(a), z, max(r * sin(a), 0.003) * squash,
                        max(r * sin(a), 0.003)))
        return self.tube(pts, sides=12, steps=1, mat=mat)

    def membrane(self, hub, edge, sag=0.12, radial=5):
        """Błona rozpięta wachlarzem od punktu hub do krzywej edge."""
        base, hub = len(self.verts), Vector(hub)
        n = len(edge)
        for i, e in enumerate(edge):
            for r in range(radial + 1):
                t = r / radial
                p = hub.lerp(Vector(e[:3]), t)
                p.z += sag * sin(pi * t) * e[3]
                self.verts.append(p)
        w = radial + 1
        for i in range(n - 1):
            for r in range(radial):
                a, b = base + i * w + r, base + (i + 1) * w + r
                u0, u1 = i / (n - 1), (i + 1) / (n - 1)
                self.face([a, a + 1, b + 1, b],
                          [(u0, r / radial), (u0, (r + 1) / radial),
                           (u1, (r + 1) / radial), (u1, r / radial)], "membrane")
        return self

    def build(self, mirror=False, name=None):
        flip = -1 if mirror else 1
        mesh = bpy.data.meshes.new(name or self.name)
        faces = [list(reversed(f)) for f in self.faces] if mirror else self.faces
        mesh.from_pydata([(v[0] * flip, v[1], v[2]) for v in self.verts], [], faces)
        uvs, start = [], 0
        for f in self.faces:
            chunk = self.uvs[start : start + len(f)]
            uvs.extend(reversed(chunk) if mirror else chunk)
            start += len(f)
        layer = mesh.uv_layers.new()
        for loop, uv in zip(layer.data, uvs):
            loop.uv = uv
        if self.shades:
            colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
            for spot, shade in zip(colors.data, self.shades):
                spot.color = shade
        for m in MATERIALS:
            mesh.materials.append(bpy.data.materials[m])
        for poly, m in zip(mesh.polygons, self.mats):
            poly.material_index, poly.use_smooth = m, True
        if self.cards:  # gałązki oświetlamy jak kulistą koronę, a nie jak płaskie kartki
            mesh.normals_split_custom_set_from_vertices(
                [self.cards[i][0] if i in self.cards else v.normal for i, v in enumerate(mesh.vertices)])
        obj = bpy.data.objects.new(name or self.name, mesh)
        obj.location = (self.at[0] * flip, self.at[1], self.at[2])
        obj.parent = self.parent
        bpy.context.scene.collection.objects.link(obj)
        return obj


def catmull(points, steps):
    out = []
    for i in range(len(points) - 1):
        p0, p1 = points[max(i - 1, 0)], points[i]
        p2, p3 = points[i + 1], points[min(i + 2, len(points) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(
                0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                       + (3 * b - a - 3 * c + d) * t**3)
                for a, b, c, d in zip(p0, p1, p2, p3)))
    out.append(tuple(points[-1]))
    return [(*p[:3], max(p[3], 0.003), max(p[4], 0.003)) for p in out]


def blob(part, at, r, mat, rng, squash=0.85):
    """Nierówna bryła skały albo liści. Liście to mały rdzeń i wystające gałązki."""
    x, y, z = at
    leafy = mat == "leaves"
    count, sides, core = (5, 7, r * 0.9) if leafy else (6, 9, r)
    rings = []
    for i in range(count):
        a = pi * i / (count - 1)
        w = max(core * sin(a), 0.02) * rng.uniform(0.88, 1.14)
        rings.append((x + rng.uniform(-0.08, 0.08) * r, y + rng.uniform(-0.08, 0.08) * r,
                      z - core * squash * cos(a), w, w * rng.uniform(0.9, 1.1)))
    part.tube(rings, sides=sides, steps=1, mat=mat, around=2)
    if leafy:
        for k in range(14):  # równomiernie po kuli (złoty kąt), z losowym odchyleniem
            up = 1 - 2 * (k + 0.5) / 14
            a = 2.39996 * k + rng.uniform(-0.3, 0.3)
            flat = (1 - up * up) ** 0.5
            out = Vector((flat * cos(a), flat * sin(a), up * squash))
            sprig(part, Vector(at) + out * core * 0.8, out, r * rng.uniform(0.95, 1.25), (up + 1) / 2, rng)


def sprig(part, root, out, size, light, rng):
    """Gałązka liści odstająca od korony w stronę out."""
    out = out.normalized()
    side = out.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
    flap = out.cross(side)
    along = (out * rng.uniform(0.35, 0.8) + flap * rng.uniform(0.6, 1.0)).normalized()
    part.card(root - along * size * 0.5, along * size, side * size * 0.5, out + Vector((0, 0, 0.25)), light)


def frond(part, at, way, length, wide, droop, mat="leaves", pieces=4):
    """Pierzasty liść: wąski pas opadający od środka."""
    base = len(part.verts)
    x, y, z = at
    for i in range(pieces + 1):
        t = i / pieces
        w = wide * sin(pi * min(t * 0.9 + 0.1, 1.0))
        d = length * t
        h = z + length * 0.42 * sin(pi * t * 0.6) - droop * t * t
        for s in (-1, 1):
            part.verts.append(Vector((x + cos(way) * d - sin(way) * w * s, y + sin(way) * d + cos(way) * w * s, h - 0.35 * w)))
    for i in range(pieces):
        a = base + 2 * i
        part.face([a, a + 1, a + 3, a + 2], [(0, i / pieces), (1, i / pieces), (1, (i + 1) / pieces), (0, (i + 1) / pieces)], mat)


def pieces(part):
    """Dzieli siatkę na osobne bryły; zwraca numer bryły dla każdego wierzchołka."""
    root = list(range(len(part.verts)))

    def find(i):
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i

    for face in part.faces:
        for i in face[1:]:
            root[find(i)] = find(face[0])
    return [find(i) for i in range(len(root))]


def natural(part, seed, big=0.0, small=None, lean=0.0, thin=False, shade=0.45):
    """Psuje symetrię i cieniuje wierzchołki, nie dodając ani jednego trójkąta.

    big: jak mocno wygina się całość (sąsiednie części ruszają się razem, więc nie ma szpar),
    small: nierówności powierzchni dla wybranych materiałów, lean: przechył całej rośliny,
    thin: liście z jednej warstwy ciemnieją przy nasadzie zamiast od spodu.
    """
    rng = random.Random(str(seed))
    small = small or {}
    shift = Vector([rng.uniform(-50, 50) for _ in range(3)])
    way = rng.uniform(0, 2 * pi)
    slope = Vector((cos(way), sin(way), 0)) * lean
    mats = {}
    for face, mat in zip(part.faces, part.mats):
        for i in face:
            mats.setdefault(i, MATERIALS[mat])
    group = pieces(part)
    members = {}
    for i, g in enumerate(group):
        members.setdefault(g, []).append(i)

    part.shades = [None] * len(part.verts)
    for ids in members.values():
        low = min(part.verts[i].z for i in ids)
        tall = max(max(part.verts[i].z for i in ids) - low, 0.001)
        start_at = part.verts[ids[0]].copy()
        far = max(max((part.verts[i] - start_at).length for i in ids), 0.001)
        bright, warm = rng.uniform(0.86, 1.0), rng.uniform(-0.09, 0.09)
        for i in ids:
            v = part.verts[i]
            mat = mats.get(i, "")
            if mat in ("bark", "stem"):
                t = min(max(v.z / 0.9, 0.0), 1.0)
            elif thin:
                t = (v - start_at).length / far
            else:
                t = (v.z - low) / tall
            if i in part.cards:
                t = part.cards[i][1]
            light = bright * (1 - shade * (1 - t) ** 1.3) * (1 + 0.16 * noise.noise(v * 2.3 + shift))
            light = min(max(light, 0.2), 1.0)
            part.shades[i] = (min(light * (1 + warm), 1), light, max(light * (1 - warm), 0),
                              1.0)

    for i, v in enumerate(part.verts):
        rough = small.get(mats.get(i, ""), 0.0)
        grow = min(max(v.z, 0.0) / 1.5, 1.0)  # przy ziemi nic się nie przesuwa
        move = noise.noise_vector(v * 0.45 + shift) * big * grow
        move += noise.noise_vector(v * 1.7 - shift) * rough
        part.verts[i] = v + move + slope * max(v.z, 0.0) ** 1.3
    return part


def plant(name, variants=1, **look):
    """Dekorator: buduje roślinę w kilku wariantach (name, name_b, name_c)."""
    def run(shape):
        for v in range(variants):
            seed = f"{name}{v}"
            slots = PLANT_SLOTS
            for _ in range(2):  # drugi raz już tylko z materiałami, których roślina używa
                start(slots)
                part = Part(name.capitalize(), empty("Root"))
                shape(part, random.Random(seed))
                slots = [slots[i] for i in sorted(set(part.mats))]
            natural(part, seed, **look)
            part.build()
            export(MODELS / f"{name}{('', '_b', '_c')[v]}.glb")
        return shape
    return run


def skirt(part, z, r, h, rng, snow=False):
    """Piętro świerku: wąski stożek i odstające gałęzie z igłami, na życzenie z czapą śniegu."""
    x, y = rng.uniform(-0.08, 0.08) * r, rng.uniform(-0.08, 0.08) * r
    part.tube([(x, y, z + up, r * w, r * w) for up, w in ((0.12, 0.2), (0.05, 0.72), (h * 0.5, 0.4), (h, 0.015))],
              sides=6, steps=1, mat="leaves", around=2)
    for k in range(12):
        a, low = 2 * pi * (k + rng.uniform(-0.3, 0.3)) / 12, k % 2 == 0
        out = Vector((cos(a), sin(a), 0))
        long = r * (1.05 if low else 0.75) * rng.uniform(0.8, 1.15)
        root = Vector((x, y, z + h * (0.2 if low else 0.5))) + out * r * 0.08
        along = (out + Vector((0, 0, -rng.uniform(0.2, 0.5)))).normalized() * long
        part.card(root, along, Vector((-sin(a), cos(a), rng.uniform(-0.3, 0.3))) * long * 0.42,
                  out + Vector((0, 0, 0.8)), 0.45 if low else 0.85, needles=True)
    if snow:
        sides, base = 9, len(part.verts)
        rings = ((h * 0.22, 0.45), (h * 0.2, 0.74), (h * 0.55, 0.45), (h * 1.06, 0.03))
        part.tube([(x, y, z + up, r * w, r * w) for up, w in rings], sides=sides, steps=1, mat="frost", around=1)
        for k in range(sides):  # postrzępiony brzeg śniegu
            pull, drop = rng.uniform(0.7, 1.25), rng.uniform(-0.2, 0.05) * r
            for ring in (0, 1):
                v = part.verts[base + ring * sides + k]
                v.x, v.y, v.z = x + (v.x - x) * pull, y + (v.y - y) * pull, v.z + drop


def leafy_tube(part, rings, sides, count, size, rng):
    """Wysoka, wąska korona (topola, jałowiec): rdzeń i gałązki skierowane w górę."""
    part.tube([(x, y, z, r * 0.8, r * 0.8) for x, y, z, r in rings], sides=sides, steps=1, mat="leaves", around=2)
    for k in range(count):
        t = (k + rng.random()) / count * (len(rings) - 1.35)
        i = int(t)
        x, y, z, r = (rings[i][q] + (rings[i + 1][q] - rings[i][q]) * (t - i) for q in range(4))
        a = 2.39996 * k
        out = Vector((cos(a), sin(a), 0))
        along = (out * rng.uniform(0.2, 0.5) + Vector((0, 0, 1))).normalized()
        long = size * rng.uniform(0.8, 1.25)
        part.card(Vector((x, y, z)) + out * r * 0.62 - along * long * 0.4, along * long,
                  Vector((-sin(a), cos(a), 0)) * long * 0.45, out + Vector((0, 0, 0.3)), 0.35 + 0.65 * k / count)
