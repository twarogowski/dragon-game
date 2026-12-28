"""Wspólne narzędzia do budowania modeli z ruchomych części (Blender)."""

from math import cos, pi, sin

import bpy
from mathutils import Vector

TILE = 2.2  # ile metrów zajmuje jedno powtórzenie tekstury
MATERIALS = []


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
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True)
    meshes = [o.data for o in bpy.data.objects if o.type == "MESH"]
    print(path.name, "trójkąty:", sum(len(p.vertices) - 2 for m in meshes for p in m.polygons))


class Part:
    """Jedna ruchoma część: zbiera siatkę, a potem tworzy obiekt."""

    def __init__(self, name, parent=None, at=(0, 0, 0)):
        self.name, self.parent, self.at = name, parent, at
        self.verts, self.faces, self.uvs, self.mats = [], [], [], []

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
        for start, order in ((base, range(sides)),
                             (base + (len(rings) - 1) * sides, reversed(range(sides)))):
            # Zaślepki też potrzebują sensownych UV, inaczej mapa normalnych daje czarne plamy.
            uv = [(0.05 * cos(2 * pi * k / sides), 0.05 * sin(2 * pi * k / sides)) for k in range(sides)]
            order = list(order)
            self.face([start + k for k in order], [uv[k] for k in order], mat)
        return self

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
        for m in MATERIALS:
            mesh.materials.append(bpy.data.materials[m])
        for poly, m in zip(mesh.polygons, self.mats):
            poly.material_index, poly.use_smooth = m, True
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
    """Nierówna bryła liści lub skały."""
    x, y, z = at
    rings = []
    for i in range(6):
        a = pi * i / 5
        w = max(r * sin(a), 0.02) * rng.uniform(0.88, 1.14)
        rings.append((x + rng.uniform(-0.08, 0.08) * r, y + rng.uniform(-0.08, 0.08) * r,
                      z - r * squash * cos(a), w, w * rng.uniform(0.9, 1.1)))
    part.tube(rings, sides=9, steps=1, mat=mat, around=2)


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
