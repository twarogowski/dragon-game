"""Ciągła skóra ze szkieletem: kształt z miękko łączonych brył, jedna siatka i wagi kości (Blender).

Kształt (Shape) to pole odległości: ujemne w środku, dodatnie na zewnątrz. Skin zamienia je na
siatkę, upraszcza do podanej liczby trójkątów, a normalne liczy z dokładnego kształtu, więc model
wygląda gładko mimo małej liczby trójkątów.
"""

from math import pi

import bpy
import numpy as np

from mesh_parts import MATERIALS, TILE, catmull

EMPTY = 9.0  # odległość wpisywana tam, gdzie bryła na pewno nie sięga


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def frame(axis):
    """Kierunki w bok i w górę dla odcinka, takie same jak w Part.tube."""
    ref = np.array((0, 0, 1.0)) if abs(axis[2]) < 0.9 else np.array((0, 1.0, 0))
    side = unit(np.cross(axis, ref))
    return side, unit(np.cross(side, axis))


class Tube:
    """Rura przez punkty (x, y, z, promień_w_bok, promień_w_górę) z okrągłymi końcami."""

    def __init__(self, points, steps=4):
        self.rings = np.array(catmull(points, steps))
        r = self.rings
        self.low = (r[:, :3] - r[:, 3:].max(1)[:, None]).min(0)
        self.high = (r[:, :3] + r[:, 3:].max(1)[:, None]).max(0)
        self.frames = []
        for a, b in zip(r, r[1:]):
            axis = unit(b[:3] - a[:3])
            self.frames.append((axis, *frame(axis)))
        steps_long = np.linalg.norm(np.diff(r[:, :3], axis=0), axis=1)
        self.along = np.concatenate([[0], np.cumsum(steps_long)])

    def _segments(self, p):
        for i, (axis, side, up) in enumerate(self.frames):
            a, b = self.rings[i], self.rings[i + 1]
            long = max(self.along[i + 1] - self.along[i], 1e-6)
            t = np.clip((p - a[:3]) @ axis / long, 0, 1)
            v = p - (a[:3] + t[:, None] * (b[:3] - a[:3]))
            wide, tall = a[3] + t * (b[3] - a[3]), a[4] + t * (b[4] - a[4])
            local = np.stack([v @ side, v @ up, v @ axis], 1)
            radii = np.stack([wide, tall, np.minimum(wide, tall)], 1)
            yield i, t, local, ellipsoid(local, radii)

    def __call__(self, p):
        return np.min([d for *_, d in self._segments(p)], axis=0)

    def rows(self, along, around):
        """Ile powtórzeń tekstury mija do danego miejsca, gdy wzór ma stałe proporcje."""
        size = 2 * pi * np.maximum(self.rings[:, 3:].mean(1), 0.1) / around
        each = np.diff(self.along) * 2 / (size[1:] + size[:-1])
        return np.interp(along, self.along, np.concatenate([[0], np.cumsum(each)]))

    def wrap(self, p):
        """Długość wzdłuż rury i kąt dookoła niej, do układania tekstury."""
        best, along, angle = np.full(len(p), np.inf), np.zeros(len(p)), np.zeros(len(p))
        for i, t, local, d in self._segments(p):
            closer = d < best
            best = np.where(closer, d, best)
            along = np.where(closer, self.along[i] + t * (self.along[i + 1] - self.along[i]), along)
            angle = np.where(closer, np.arctan2(local[:, 0], local[:, 1]), angle)
        return along, angle


class Ball:
    """Elipsoida; tilt obraca ją wokół osi X (w radianach)."""

    def __init__(self, at, radii, tilt=0.0):
        self.at, self.radii = np.array(at, float), np.array(radii, float)
        c, s = np.cos(tilt), np.sin(tilt)
        self.turn = np.array([[1, 0, 0], [0, c, s], [0, -s, c]])
        reach = self.radii.max() if tilt else self.radii
        self.low, self.high = self.at - reach, self.at + reach

    def __call__(self, p):
        return ellipsoid((p - self.at) @ self.turn.T, self.radii)


class Placed:
    """Bryła zbudowana w układzie kończyny; place zamienia ten układ na świat, back odwrotnie."""

    def __init__(self, solid, place, back):
        self.solid, self.back = solid, back
        ends = np.array([solid.low, solid.high])
        corners = place(np.array([(ends[i][0], ends[j][1], ends[k][2]) for i in (0, 1) for j in (0, 1) for k in (0, 1)]))
        self.low, self.high = corners.min(0), corners.max(0)

    def __call__(self, p):
        return self.solid(self.back(p))

    def wrap(self, p):
        return self.solid.wrap(self.back(p))


class Below:
    """Wszystko poniżej danej wysokości; odejmowane daje równo ucięty brzeg ubrania."""

    def __init__(self, z):
        self.z, self.low, self.high = z, np.full(3, -np.inf), np.full(3, np.inf)

    def __call__(self, p):
        return p[:, 2] - self.z


class Mirror:
    """Ta sama bryła po lewej stronie."""

    def __init__(self, solid):
        self.solid = solid
        self.low, self.high = solid.low * (-1, 1, 1), solid.high * (-1, 1, 1)
        self.low[0], self.high[0] = self.high[0], self.low[0]

    def __call__(self, p):
        return self.solid(p * (-1, 1, 1))

    def wrap(self, p):
        return self.solid.wrap(p * (-1, 1, 1))

    def rows(self, along, around):
        return self.solid.rows(along, around)


def ellipsoid(p, radii):
    k0 = np.linalg.norm(p / radii, axis=1)
    k1 = np.linalg.norm(p / radii**2, axis=1)
    return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -np.min(radii, axis=-1))


class Shape:
    """Bryły dodawane i odejmowane po kolei; blend mówi, jak szeroko się zlewają."""

    def __init__(self):
        self.steps = []

    def add(self, solid, blend=0.03, both=False, cut=False):
        for one in (solid, Mirror(solid)) if both else (solid,):
            self.steps.append((one, blend, cut))
        return self

    def tube(self, points, blend=0.03, both=False, steps=4, cut=False):
        return self.add(Tube(points, steps), blend, both, cut)

    def ball(self, at, radii, blend=0.03, both=False, cut=False, tilt=0.0):
        return self.add(Ball(at, radii, tilt), blend, both, cut)

    def __call__(self, p):
        total = np.full(len(p), EMPTY)
        for solid, blend, cut in self.steps:
            pad = blend + 0.1
            near = np.all((p > solid.low - pad) & (p < solid.high + pad), axis=1)
            if not near.any():
                continue
            d, old = solid(p[near]), total[near]
            sign = -1 if cut else 1
            h = np.maximum(blend - np.abs(old - sign * d), 0) / blend
            total[near] = (np.maximum(old, -d) + h * h * blend / 4 if cut
                           else np.minimum(old, d) - h * h * blend / 4)
        return total

    def slope(self, p, e=0.002):
        return np.stack([self(p + step) - self(p - step) for step in np.eye(3) * e], 1) / (2 * e)

    def bounds(self):
        solids = [s for s, _, cut in self.steps if not cut]
        return np.min([s.low for s in solids], 0), np.max([s.high for s in solids], 0)


def surface(shape, cell):
    """Siatka czworokątów na powierzchni kształtu (naive surface nets)."""
    low, high = shape.bounds()
    low, count = low - 2.5 * cell, np.ceil((high - low) / cell).astype(int) + 6
    axes = [low[i] + cell * np.arange(count[i]) for i in range(3)]
    field = np.empty(count)
    for i, x in enumerate(axes[0]):
        y, z = np.meshgrid(axes[1], axes[2], indexing="ij")
        field[i] = shape(np.stack([np.full(y.size, x), y.ravel(), z.ravel()], 1)).reshape(y.shape)
    inside = field < 0
    cells = tuple(count - 1)
    total, hits = np.zeros((*cells, 3)), np.zeros(cells)
    for axis in range(3):
        others = [a for a in range(3) if a != axis]
        for da in (0, 1):
            for db in (0, 1):
                at = np.zeros(3, int)
                at[others[0]], at[others[1]] = da, db
                to = at.copy()
                to[axis] = 1
                a = field[tuple(slice(at[k], at[k] + cells[k]) for k in range(3))]
                b = field[tuple(slice(to[k], to[k] + cells[k]) for k in range(3))]
                cross = (a < 0) != (b < 0)
                t = np.where(cross, a / np.where(cross, a - b, 1), 0)
                spot = np.broadcast_to(at.astype(float), (*cells, 3)).copy()
                spot[..., axis] = t
                total += spot * cross[..., None]
                hits += cross
    used = hits > 0
    ids = np.full(cells, -1)
    ids[used] = np.arange(used.sum())
    verts = low + cell * (np.argwhere(used) + total[used] / hits[used][:, None])
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        a = np.take(inside, range(count[axis] - 1), axis)
        b = np.take(inside, range(1, count[axis]), axis)
        spots = np.argwhere(a != b)
        spots = spots[(spots[:, u] > 0) & (spots[:, v] > 0) & (spots[:, u] < cells[u]) & (spots[:, v] < cells[v])]
        out = a[tuple(spots.T)]
        ring = []
        for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
            c = spots.copy()
            c[:, u] -= du
            c[:, v] -= dv
            ring.append(ids[tuple(c.T)])
        ring = np.stack(ring, 1)
        faces.append(np.where(out[:, None], ring, ring[:, ::-1]))
    return verts, np.concatenate(faces)


def settle(shape, verts, most):
    """Dosuwa wierzchołki dokładnie do powierzchni kształtu."""
    for _ in range(3):
        slope = shape.slope(verts)
        step = shape(verts)[:, None] * slope / np.maximum((slope**2).sum(1), 0.2)[:, None]
        verts = verts - np.clip(step, -most, most)
    return verts


def simplify(verts, faces, budgets):
    """Upraszcza siatkę; budgets to pary (funkcja wybierająca obszar, liczba trójkątów)."""
    mesh = bpy.data.meshes.new("tmp")
    mesh.from_pydata(verts.tolist(), [], faces.tolist())
    obj = bpy.data.objects.new("tmp", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    for area, target in budgets:
        points = np.array([v.co for v in mesh.vertices])
        chosen = area(points)
        inside = [all(chosen[i] for i in p.vertices) for p in mesh.polygons]
        now = sum(len(p.vertices) - 2 for p, yes in zip(mesh.polygons, inside) if yes)
        for part in (mesh.vertices, mesh.edges, mesh.polygons):
            part.foreach_set("select", np.zeros(len(part), bool))
        mesh.polygons.foreach_set("select", np.array(inside))
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_mode(type="FACE")
        bpy.ops.mesh.decimate(ratio=min(target / max(now, 1), 1.0))
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.quads_convert_to_tris()
        bpy.ops.object.mode_set(mode="OBJECT")
    verts = np.array([v.co for v in mesh.vertices])
    faces = np.array([p.vertices[:] for p in mesh.polygons])
    bpy.data.objects.remove(obj)
    return verts, faces


def split(verts, faces, field):
    """Tnie trójkąty wzdłuż linii field == 0, żeby granica dwóch materiałów była równa.

    Zwraca też, które trójkąty leżą po ujemnej stronie.
    """
    value = field(verts)
    value = np.where(np.abs(value) < 1e-4, 1e-4, value)
    verts, made, out, below = list(verts), {}, [], []

    def cut(a, b):
        key = (min(a, b), max(a, b))
        if key not in made:
            t = value[a] / (value[a] - value[b])
            made[key] = len(verts)
            verts.append(verts[a] + t * (verts[b] - verts[a]))
        return made[key]

    for face in faces:
        up = [value[i] > 0 for i in face]
        if all(up) or not any(up):
            out.append(face)
            below.append(not up[0])
            continue
        alone = next(k for k in range(3) if up.count(up[k]) == 1)
        a, b, c = (face[(alone + k) % 3] for k in range(3))
        ab, ac = cut(a, b), cut(a, c)
        out += [(a, ab, ac), (ab, b, c), (ab, c, ac)]
        below += [not up[alone], up[alone], up[alone]]
    return np.array(verts), np.array(out), np.array(below)


class Skin:
    """Zbiera wszystkie warstwy postaci w jedną siatkę i przypina ją do kości."""

    def __init__(self, name, bones):
        self.name = name
        self.bones = bones  # nazwa: (rodzic, punkt obrotu)
        self.order = list(bones)
        self.chunks = []
        self.starts = []  # (nazwa, pierwsza warstwa) wymiennych części, np. różnych rogów
        self.folded = False  # drugie UV: miejsce na ciele, od którego zależą paski i plamy
        self.warp = None  # funkcja, która na koniec zmienia proporcje gotowej postaci razem z kośćmi

    def variant(self, name):
        """Następne warstwy trafią do osobnej siatki, którą gra może schować."""
        self.starts.append((name, len(self.chunks)))

    def shape(self, shape, mat, weigh, budgets, cell, charts, hidden_by=(), field=None, other=None,
              tint=None, around=2, hide=0.03, even=False):
        """Warstwa z kształtu. charts: rury, wokół których układa się tekstura.

        around: ile razy tekstura mieści się dookoła (liczba albo lista dla kolejnych rur);
        even: wzór zmniejsza się razem z rurą, zamiast rozciągać się na cienkich kończynach.
        """
        verts, faces = surface(shape, cell)
        for cover in hidden_by:  # tego, co głęboko pod ubraniem, nikt nie zobaczy
            deep = cover(verts) < -hide
            faces = faces[~deep[faces].all(1)]
        used, faces = np.unique(faces, return_inverse=True)
        verts, faces = simplify(verts[used], faces.reshape(-1, 4), budgets)
        verts = settle(shape, verts, cell)
        mats = np.full(len(faces), MATERIALS.index(mat))
        if field:
            verts, faces, under = split(verts, faces, field)
            verts = settle(shape, verts, cell / 2)
            mats = np.where(under, MATERIALS.index(other), MATERIALS.index(mat))
        normals = unit(shape.slope(verts))
        colors = np.ones((len(verts), 4))
        for reach in (0.03, 0.09):  # ciemniej w zagłębieniach
            open_space = np.clip(shape(verts + normals * reach) / reach, 0, 1)
            colors[:, :3] *= (0.72 + 0.28 * open_space)[:, None]
        if tint:
            colors[:, :3] *= tint(verts)
        uvs = self._unwrap(verts, faces, charts, around, even)
        self.chunks.append((verts, normals, faces.tolist(), uvs, mats.tolist(), colors, weigh(verts)))
        return self

    def _unwrap(self, verts, faces, charts, around, even):
        centre = verts[faces].mean(1)
        distance = np.stack([chart(centre) for chart in charts])
        best = distance.argmin(0)
        uvs = np.zeros((len(faces), 3, 2))
        for i, chart in enumerate(charts):
            mine = best == i
            if not mine.any():
                continue
            _, middle = chart.wrap(centre[mine])
            times = around[i] if isinstance(around, (list, tuple)) else around
            for k in range(3):
                along, angle = chart.wrap(verts[faces[mine, k]])
                turn = (angle - middle + pi) % (2 * pi) - pi
                rows = chart.rows(along, times) if even else along / TILE
                uvs[mine, k] = np.stack([(middle + turn) / (2 * pi) * times, rows], 1)
        return uvs.reshape(-1, 2)

    def part(self, part, weigh, place=None):
        """Dokłada zwykłe bryły z Part, np. rogi, oczy i broń."""
        verts = np.array([tuple(v) for v in part.verts], float)
        if place:
            verts = place(verts)
        normals = np.zeros_like(verts)
        for face in part.faces:
            p = verts[list(face)]
            flat = np.cross(p - np.roll(p, 1, 0), np.roll(p, -1, 0) - p).sum(0)
            normals[list(face)] += flat
        weights = weigh(verts) if callable(weigh) else np.tile(self.only(weigh), (len(verts), 1))
        self.chunks.append((verts, unit(normals), [list(f) for f in part.faces], np.array(part.uvs),
                            list(part.mats), np.ones((len(verts), 4)), weights))
        return self

    def mirrored(self, bone, keep=True):
        """Lustrzana kopia ostatniej warstwy, przypięta do podanej kości; keep=False zastępuje oryginał."""
        verts, normals, faces, uvs, mats, colors, _ = self.chunks[-1]
        order, base = [], 0
        for face in faces:
            order += range(base + len(face) - 1, base - 1, -1)
            base += len(face)
        flip = np.array((-1, 1, 1))
        copy = (verts * flip, normals * flip, [face[::-1] for face in faces], uvs[order], mats, colors,
                np.tile(self.only(bone), (len(verts), 1)))
        self.chunks[-1 if not keep else len(self.chunks) :] = [copy]
        return self

    def only(self, bone):
        return np.eye(len(self.order))[self.order.index(bone)]

    def blank(self, verts):
        return {bone: np.zeros(len(verts)) for bone in self.order}

    def pack(self, weights):
        return np.stack([weights[bone] for bone in self.order], 1)

    def _reshape(self, verts, normals):
        """Zmienia proporcje i poprawia normalne tak, żeby dalej stały prosto na powierzchni."""
        step = 1e-4
        slopes = np.stack([(self.warp(verts + step * axis) - self.warp(verts - step * axis)) / (2 * step) for axis in np.eye(3)], 1)
        turned = np.linalg.solve(slopes, normals[:, :, None])[:, :, 0]
        return self.warp(verts), unit(turned)

    def build(self, still=None):
        """Tworzy siatkę, szkielet i wagi. Kości mają osie świata, więc obrót zero to poza z modelu.

        still: rodzic dla modelu bez kości, który gra porusza tylko w całości.
        """
        joints = {bone: np.array(at, float) for bone, (_, at) in self.bones.items()}
        if self.warp:
            joints = {bone: self.warp(at[None])[0] for bone, at in joints.items()}
        if still:
            obj = bpy.data.objects.new(self.name, self._mesh(self.name + "Skin", self.chunks)[0])
            bpy.context.scene.collection.objects.link(obj)
            obj.parent = still
            return obj

        data = bpy.data.armatures.new(self.name)
        rig = bpy.data.objects.new(self.name, data)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for bone, (parent, _) in self.bones.items():
            at = joints[bone]
            made = data.edit_bones.new(bone)
            made.head, made.tail = at, (at[0], at[1], at[2] + 0.1)  # w górę, czyli bez obrotu w Godocie
            made.roll = 0
            if parent:
                made.parent = data.edit_bones[parent]
        bpy.ops.object.mode_set(mode="OBJECT")

        starts = [(self.name + "Skin", 0), *self.starts, ("", len(self.chunks))]
        for (name, first), (_, last) in zip(starts, starts[1:]):
            mesh, weights = self._mesh(name, self.chunks[first:last])
            self._pin(name, mesh, weights, rig)
        return rig

    def _mesh(self, name, chunks):
        """Jedna siatka z podanych warstw i wagi jej wierzchołków."""
        verts, normals, faces, uvs, mats, colors, weights = [], [], [], [], [], [], []
        base = 0
        for v, n, f, uv, m, c, w in chunks:
            verts.append(v)
            normals.append(n)
            faces += [[i + base for i in face] for face in f]
            uvs.append(uv)
            mats += m
            colors.append(c)
            weights.append(w)
            base += len(v)
        verts, normals, uvs, colors, weights = map(np.concatenate, (verts, normals, uvs, colors, weights))
        if self.warp:
            verts, normals = self._reshape(verts, normals)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts.tolist(), [], faces)
        mesh.uv_layers.new().data.foreach_set("uv", uvs.ravel())
        if self.folded:
            corners = verts[[i for face in faces for i in face]]
            spots = np.stack([corners[:, 1], corners[:, 2] - np.abs(corners[:, 0])], 1)
            mesh.uv_layers.new(name="Spot").data.foreach_set("uv", spots.ravel())
        mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", colors.ravel())
        for m in MATERIALS:
            mesh.materials.append(bpy.data.materials[m])
        mesh.polygons.foreach_set("material_index", mats)
        mesh.polygons.foreach_set("use_smooth", [True] * len(faces))
        mesh.normals_split_custom_set_from_vertices(normals.tolist())
        return mesh, weights

    def _pin(self, name, mesh, weights, rig):
        """Przypina siatkę do kości szkieletu."""
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = rig
        obj.modifiers.new("Armature", "ARMATURE").object = rig
        fourth = np.sort(weights, 1)[:, -4][:, None]
        weights = np.where((weights >= fourth) & (weights > 0.01), weights, 0)
        weights /= weights.sum(1, keepdims=True)
        for k, bone in enumerate(self.order):
            group = obj.vertex_groups.new(name=bone)
            for i in np.nonzero(weights[:, k])[0]:
                group.add([int(i)], float(weights[i, k]), "REPLACE")
