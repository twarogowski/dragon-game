"""Generuje bezszwowe tekstury gry: kolor (albedo) i mapę normalnych.

Użycie: uv run --with numpy --with pillow tools/textures/generate_textures.py [nazwa ...]
"""

import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets" / "textures"
SIZE = 1024  # rozmiar pliku
N = SIZE * 2  # liczymy w podwójnej rozdzielczości, żeby wygładzić krawędzie
V, U = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing="ij")


# --- narzędzia ---------------------------------------------------------------


def rgb(code: str) -> np.ndarray:
    return np.array([int(code[i : i + 2], 16) for i in (0, 2, 4)]) / 255


def ramp(t: np.ndarray, *codes: str) -> np.ndarray:
    """Płynne przejście przez podane kolory dla t w zakresie 0..1."""
    stops = np.linspace(0, 1, len(codes))
    cols = np.array([rgb(c) for c in codes])
    return np.stack([np.interp(t, stops, cols[:, k]) for k in range(3)], -1)


def mix(a: np.ndarray, b: np.ndarray, t: np.ndarray) -> np.ndarray:
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def smooth(lo: float, hi: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def _freq() -> tuple[np.ndarray, np.ndarray]:
    f = np.fft.fftfreq(N, 1 / N)
    return np.meshgrid(f, f[: N // 2 + 1].copy() * np.sign(f[: N // 2 + 1] + 0.5), indexing="ij")


def noise(seed: int, lo: float, hi: float, power: float = 1.6, stretch: float = 1.0) -> np.ndarray:
    """Okresowy szum 0..1 z pasma częstotliwości lo..hi (cykli na teksturę)."""
    fy, fx = _freq()
    f = np.hypot(fx, fy * stretch)
    amp = np.where((f >= lo) & (f <= hi), np.maximum(f, 1e-6) ** -power, 0)
    spec = np.fft.rfft2(np.random.default_rng(seed).normal(size=(N, N))) * amp
    out = np.fft.irfft2(spec, s=(N, N))
    return np.clip(0.5 + out / (out.std() * 5), 0, 1)


def blur(img: np.ndarray, radius: float) -> np.ndarray:
    """Okresowe rozmycie Gaussa; promień w pikselach N."""
    fy, fx = _freq()
    kernel = np.exp(-2 * (np.pi * radius / N) ** 2 * (fx**2 + fy**2))
    return np.fft.irfft2(np.fft.rfft2(img) * kernel, s=(N, N))


def voronoi(seed: int, nx: int, ny: int, u: np.ndarray, v: np.ndarray, jitter: float = 0.85):
    """Zwraca odległości F1 i F2, numer komórki oraz wektor do jej środka."""
    pts = 0.5 + (np.random.default_rng(seed).random((ny, nx, 2)) - 0.5) * jitter
    x, y = u * nx, v * ny
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    f1, f2 = np.full(x.shape, 9.0), np.full(x.shape, 9.0)
    cell = np.zeros(x.shape, int)
    ox, oy = np.zeros(x.shape), np.zeros(x.shape)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = (ix + dx) % nx, (iy + dy) % ny
            px = ix + dx + pts[cy, cx, 0] - x
            py = iy + dy + pts[cy, cx, 1] - y
            d = np.hypot(px, py)
            near = d < f1
            f2 = np.where(near, f1, np.minimum(f2, d))
            f1 = np.where(near, d, f1)
            cell = np.where(near, cy * nx + cx, cell)
            ox, oy = np.where(near, px, ox), np.where(near, py, oy)
    return f1, f2, cell, ox, oy


class Canvas:
    """Płótno, na którym wyższy element zasłania niższy, z zawijaniem krawędzi."""

    def __init__(self, base: np.ndarray, color: np.ndarray):
        self.h, self.c = base.copy(), color.copy()

    def stamp(self, x, y, angle, length, width, shape):
        """shape(s, t) -> (maska, wysokość, kolor); s wzdłuż, t w poprzek, -1..1."""
        r = int(np.hypot(length, width) * N) + 2
        cx, cy = int(x * N), int(y * N)
        rows, cols = np.arange(cy - r, cy + r), np.arange(cx - r, cx + r)
        dy, dx = np.meshgrid(rows / N - y, cols / N - x, indexing="ij")
        ca, sa = np.cos(angle), np.sin(angle)
        s, t = (dx * ca + dy * sa) / length, (dy * ca - dx * sa) / width
        mask, height, color = shape(s, t)
        idx = np.ix_(rows % N, cols % N)
        old = self.h[idx]
        win = mask & (height > old)
        self.h[idx] = np.where(win, height, old)
        self.c[idx] = np.where(win[..., None], color, self.c[idx])


def finish(name: str, color: np.ndarray, h: np.ndarray, depth: float, light=0.35, ao=1.2, only=None) -> str:
    """Dodaje miękkie światło i cienie, liczy normalne i zapisuje pliki."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2 * depth
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2 * depth
    inv = 1 / np.sqrt(gx**2 + gy**2 + 1)
    normal = np.stack([-gx * inv, gy * inv, inv], -1)  # Y w górę, jak w Godocie
    shade = 1 + light * (normal @ np.array([-0.5, 0.6, 0.0]))
    cavity = np.clip((h - blur(h, N / 90)) * ao, -0.45, 0.25)
    color = np.clip(color * (shade + cavity)[..., None], 0, 1)

    def small(a):
        return a.reshape(SIZE, 2, SIZE, 2, 3).mean((1, 3))

    n = small(normal)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for suffix, data, opts in (
        ("albedo", small(color), {"quality": 92}),
        ("normal", n * 0.5 + 0.5, {"lossless": True}),
    ):
        if only and suffix != only:
            continue
        img = Image.fromarray((data * 255 + 0.5).astype(np.uint8))
        img.save(OUT / f"{name}_{suffix}.webp", method=6, **opts)
    return name


# --- materiały ---------------------------------------------------------------


def _lawn(name: str, seed: int, roots: tuple, tips: tuple, blades: int, blooms: int) -> str:
    rng = np.random.default_rng(seed)
    patch = noise(seed + 1, 1, 9)
    canvas = Canvas(noise(seed + 2, 8, 60) * 0.1, ramp(patch, *roots) * 0.8)
    for i in range(blades):
        x, y = rng.random(2)
        z = i / blades * 0.55
        warm = patch[int(y * N), int(x * N)] * 0.6 + rng.random() * 0.4
        tip, root = ramp(np.array(warm), *tips), ramp(np.array(warm), *roots)
        bend = rng.normal(0, 1.4)

        def blade(s, t, z=z, tip=tip, root=root, bend=bend):
            k = np.clip((s + 1) / 2, 0, 1)
            t = t - bend * k**2
            w = (1 - k) ** 0.6 * 0.95
            col = root + (tip - root) * (k**0.8)[..., None]
            col = col * (1 + 0.1 * np.sign(t) * (np.abs(t) > 0.06))[..., None]
            return (np.abs(s) < 1) & (np.abs(t) < w), z + 0.35 * k - 0.08 * np.abs(t), col

        canvas.stamp(x, y, -np.pi / 2 + rng.normal(0, 0.9), rng.uniform(0.012, 0.026),
                     rng.uniform(0.0022, 0.004), blade)
    for _ in range(blooms):
        x, y = rng.random(2)
        petal = rgb(rng.choice(["fff6e0", "ffd9ec", "ffe98a"]))
        turn = rng.random() * 6.28

        def flower(s, t, petal=petal, turn=turn):
            r, a = np.hypot(s, t), np.arctan2(t, s) + turn
            edge = 0.62 + 0.36 * np.abs(np.cos(2.5 * a))
            col = petal * (0.8 + 0.2 * np.clip(r, 0, 1))[..., None]
            col = np.where((r < 0.27)[..., None], rgb("f5a623"), col)
            return r < edge, 1.05 + 0.1 * (1 - r), col

        size = rng.uniform(0.005, 0.008)
        canvas.stamp(x, y, 0, size, size, flower)
    return finish(name, canvas.c, canvas.h, 0.02, only="albedo")


def grass() -> str:
    return _lawn("grass", 11, ("22421f", "35592a"), ("5f9640", "86ad4c", "b9c869"), 15000, 14)


def meadow() -> str:
    """Suchsza trawa: słomkowa i oliwkowa, na plamy wśród zieleni."""
    return _lawn("meadow", 211, ("33471f", "4c5628"), ("7a9544", "9aa350", "c2b76c"), 14000, 0)


def rock() -> str:
    wu, wv = noise(21, 2, 14) - 0.5, noise(22, 2, 14) - 0.5
    u, v = U + wu * 0.09, V + wv * 0.09
    h, tone = np.zeros((N, N)), np.zeros((N, N))
    for seed, n, amp in ((23, 5, 1.0), (24, 11, 0.42), (25, 25, 0.14)):
        f1, f2, cell, ox, oy = voronoi(seed, n, n, u, v)
        rng = np.random.default_rng(seed + 100)
        tilt = rng.normal(0, 0.55, (n * n, 2))
        level = rng.random(n * n)
        crack = smooth(0, 0.09, f2 - f1)
        facet = level[cell] * 0.5 + tilt[cell, 0] * ox + tilt[cell, 1] * oy
        h += amp * (facet * 0.5 + crack * 0.22)
        tone += amp * (level[cell] - 0.5)
    h = (h - h.min()) / (h.max() - h.min())
    t = np.clip(0.12 + h * 0.75 + tone * 0.16 + (noise(26, 20, 300, 1.0) - 0.5) * 0.25, 0, 1)
    color = ramp(t, "3d4258", "666b80", "918f98", "bdb3a6", "e2d6bd")
    moss = smooth(0.54, 0.66, noise(27, 2, 60, 1.4) + (0.5 - h) * 0.12)
    tuft = noise(28, 40, 260, 0.6)
    color = mix(color, ramp(tuft, "2f5a35", "5f9440", "a9c65a"), moss * 0.92)
    h = h + moss * (0.05 + 0.07 * tuft)
    return finish("rock", color, h, 0.09, light=0.5)


def sand() -> str:
    warp = (noise(31, 1, 4, 1.8) - 0.5) * 0.09 + (noise(32, 4, 14) - 0.5) * 0.03
    phase = (V + warp) * 15
    wave = 0.5 + 0.5 * np.sin(2 * np.pi * phase + 0.6 * np.sin(2 * np.pi * phase))
    strength = 0.12 + 0.88 * smooth(0.3, 0.75, noise(33, 1, 6))
    grain = noise(34, 120, 900, 0.3)
    h = wave * strength * 0.5 + noise(37, 2, 16) * 0.3 + grain * 0.09
    t = np.clip(0.22 + wave * strength * 0.32 + noise(35, 2, 12) * 0.4 + (grain - 0.5) * 0.55, 0, 1)
    canvas = Canvas(h, ramp(t, "d39a5c", "eabf7d", "f8dda0", "fff0c9"))
    rng = np.random.default_rng(36)
    for _ in range(46):
        x, y = rng.random(2)
        tint = rgb(rng.choice(["f7e7d6", "e9a58c", "b9a79a", "8fa3a8", "fff8ec"]))
        base = h[int(y * N), int(x * N)]

        def pebble(s, t, tint=tint, base=base):
            r2 = s**2 + t**2
            dome = np.sqrt(np.clip(1 - r2, 0, 1))
            return r2 < 1, base - 0.05 + 0.4 * dome, tint * (0.72 + 0.33 * dome)[..., None]

        size = rng.uniform(0.003, 0.0085)
        canvas.stamp(x, y, rng.random() * 3.14, size, size * rng.uniform(0.6, 0.95), pebble)
    return finish("sand", canvas.c, canvas.h, 0.014)


def water() -> str:
    u = U + (noise(41, 1, 8) - 0.5) * 0.16
    v = V + (noise(42, 1, 8) - 0.5) * 0.16
    a1, a2, *_ = voronoi(43, 7, 7, u, v)
    b1, b2, *_ = voronoi(44, 13, 13, u + 0.3, v + 0.1)
    web = (1 - smooth(0, 0.22, a2 - a1)) ** 2 + 0.4 * (1 - smooth(0, 0.25, b2 - b1)) ** 2
    web = blur(web, 3)
    deep = noise(45, 1, 6)
    color = ramp(np.clip(deep * 0.85 + a1 * 0.25, 0, 1), "0a5c8f", "0f86ad", "22b3c1", "5fdccf")
    color = mix(color, np.broadcast_to(rgb("d8fff2"), color.shape), web * 0.62)
    h = 0.6 * noise(46, 2, 14, 1.8) + 0.3 * a1 + 0.1 * web
    return finish("water", color, blur(h, 5), 0.045, light=0.25, ao=0.4)


def ocean() -> str:
    """Zmarszczki na wodzie: ostre grzbiety o różnych rozmiarach, tylko mapa normalnych."""
    h = np.zeros((N, N))
    for seed, lo, hi, amp in ((141, 3, 9, 1.0), (142, 8, 22, 0.5), (143, 20, 60, 0.2), (144, 50, 150, 0.07)):
        wave = noise(seed, lo, hi, 1.0, stretch=1.7)
        h += amp * (1 - np.abs(2 * wave - 1)) ** 1.5
    h = blur(h, 2.5)
    flat = np.zeros((N, N, 3))
    return finish("ocean", flat, h, 0.02, only="normal")


def foam() -> str:
    """Piana: siatka pęcherzyków i postrzępione płaty, jasność w skali szarości."""
    u = U + (noise(151, 2, 16) - 0.5) * 0.10
    v = V + (noise(152, 2, 16) - 0.5) * 0.10
    lace = np.zeros((N, N))
    for seed, n, amp in ((153, 9, 0.55), (154, 21, 0.45), (155, 48, 0.32)):
        f1, f2, *_ = voronoi(seed, n, n, u, v, 0.95)
        lace = np.maximum(lace, amp * (1 - smooth(0.0, 0.34, f2 - f1)) + amp * 0.35 * (1 - f1))
    patch = smooth(0.35, 0.72, noise(156, 2, 24, 1.3))
    bubbles = noise(157, 60, 400, 0.4)
    t = np.clip(lace * (0.75 + 0.9 * patch) + (bubbles - 0.5) * 0.3 * patch, 0, 1)
    return finish("foam", np.repeat(t[..., None], 3, -1), t, 0.0, light=0, ao=0, only="albedo")


def thatch() -> str:
    """Strzecha: rzędy źdźbeł, każdy rząd przykrywa niższy."""
    rng = np.random.default_rng(161)
    canvas = Canvas(np.zeros((N, N)), np.broadcast_to(rgb("4a3418"), (N, N, 3)))
    rows = 10
    for row in range(rows):
        for _ in range(300):
            x, y = rng.random(), (row + rng.uniform(0.2, 0.8)) / rows
            tone = rng.random()
            tip, root = ramp(np.array(tone), "a37a38", "d9b060", "f2d58c"), ramp(np.array(tone), "6b4a20", "94692f")
            z = rng.uniform(0, 0.25)

            def straw(s, t, tip=tip, root=root, z=z):
                k = np.clip((s + 1) / 2, 0, 1)
                col = root + (tip - root) * k[..., None]
                return (np.abs(s) < 1) & (np.abs(t) < 1), k * 0.8 + z + 0.1 * (1 - t**2), col

            canvas.stamp(x, y, np.pi / 2 + rng.normal(0, 0.07), 0.75 / rows, rng.uniform(0.0022, 0.004), straw)
    return finish("thatch", canvas.c, canvas.h, 0.02, light=0.4, only="albedo")


def planks() -> str:
    """Deski z sękami i szparami."""
    count = 7
    board = np.floor(U * count).astype(int)
    rng = np.random.default_rng(171)
    shift, tone = rng.random(count), rng.random(count)
    grain = noise(172, 6, 260, 0.9, stretch=11)
    swirl = 0.5 + 0.5 * np.sin((U * count * 5 + noise(173, 1, 8) * 5 + shift[board] * 9) * 2 * np.pi / 2)
    gap = np.abs(U * count - np.round(U * count))
    joint = np.abs(((V + shift[board]) % 1) - 0.5)
    edge = smooth(0.0, 0.035, gap) * smooth(0.0, 0.004, joint)
    t = np.clip(0.18 + grain * 0.5 + swirl * 0.14 + tone[board] * 0.3, 0, 1)
    color = ramp(t, "4a2f1c", "7a5230", "a87a48", "cfa56c") * (0.25 + 0.75 * edge)[..., None]
    return finish("planks", color, edge * 0.6 + grain * 0.2, 0.02, only="albedo")


def tapa() -> str:
    """Geometryczny wzór polinezyjskiej tkaniny z kory."""
    n = 6
    x, y = (U * n) % 1 - 0.5, (V * n) % 1 - 0.5
    cell = (np.floor(U * n) + np.floor(V * n)).astype(int) % 2
    diamond = np.abs(x) + np.abs(y)
    rays = np.sin(np.arctan2(y, x) * 8)
    dark = np.where(cell == 0, (diamond < 0.42) & ((diamond > 0.32) | (diamond < 0.16)),
                    (np.hypot(x, y) < 0.4) & (rays > 0))
    zig = np.abs(((V * n * 4) % 1) - 0.5) < np.abs(((U * n * 2) % 1) - 0.5)
    dark = np.where(np.maximum(np.abs(x), np.abs(y)) > 0.44, zig, dark)
    fibre = noise(181, 20, 300, 0.7)
    color = mix(ramp(fibre, "d8bd8c", "f3e2bd"), ramp(fibre, "5c2c18", "7c3f22"), dark.astype(float))
    return finish("tapa", color, fibre * 0.1, 0.01, only="albedo")


def bark() -> str:
    u = U + (noise(51, 1, 10) - 0.5) * 0.11
    f1, f2, cell, ox, _ = voronoi(52, 11, 4, u, V + (noise(53, 2, 12) - 0.5) * 0.12, 0.95)
    level = np.random.default_rng(54).random(44)
    plate = smooth(0.0, 0.32, f2 - f1)
    fibre = noise(55, 14, 420, 0.9, stretch=9)
    h = plate * (0.62 + 0.2 * level[cell]) + fibre * 0.32
    t = np.clip(plate * 0.5 + (fibre - 0.5) * 0.75 + level[cell] * 0.22 + 0.06, 0, 1)
    color = ramp(t, "2f1c1c", "5b3527", "8a5836", "b98250", "dcae78")
    lichen = smooth(0.6, 0.74, noise(56, 3, 60, 1.3)) * plate
    color = mix(color, np.broadcast_to(rgb("8fae62"), color.shape), lichen * 0.55)
    return finish("bark", color, h, 0.035, light=0.45)


def leaves() -> str:
    return _foliage("leaves", 61, "16301f", ("2b5c33", "4a8a3f", "7dad4a", "b2c963"), 0.4)


def petals() -> str:
    """Korona kwitnącej wiśni; prawie biała, bo róż nadaje gra."""
    return _foliage("petals", 67, "8a7078", ("b9a0a8", "d9c6cc", "efe4e7", "ffffff"), 0.72)


def _foliage(name: str, seed: int, ground: str, body_colors: tuple, slim: float) -> str:
    rng = np.random.default_rng(seed)
    canvas = Canvas(np.zeros((N, N)), np.broadcast_to(rgb(ground), (N, N, 3)))
    count = 2600
    for i in range(count):
        x, y = rng.random(2)
        z = i / count
        hue = np.clip(z * 0.65 + rng.random() * 0.4, 0, 1)
        body = ramp(np.array(hue), *body_colors)

        def leaf(s, t, z=z, body=body):
            w = np.clip(1 - s**2, 0, 1) ** 0.75 * (1 - 0.3 * s)
            q = np.abs(t) / np.maximum(w, 1e-4)
            vein = np.abs(np.sin((s * 1.0 - np.abs(t) * 0.55) * 14)) < 0.13
            tone = 0.72 + 0.28 * (s + 1) / 2 + 0.1 * np.sign(t) + 0.14 * smooth(0.72, 1, q)
            tone = tone + 0.12 * vein + 0.3 * (np.abs(t) < 0.055)
            height = z + 0.13 * np.sqrt(np.clip(1 - q**2, 0, 1)) + 0.05 * s
            return (np.abs(s) < 1) & (q < 1), height, body * tone[..., None]

        length = rng.uniform(0.022, 0.04)
        canvas.stamp(x, y, rng.random() * 6.283, length, length * rng.uniform(slim, slim * 1.3), leaf)
    return finish(name, canvas.c, canvas.h, 0.022, only="albedo")


def sprigs() -> str:
    """Gałązki z przezroczystym tłem: po lewej liście, po prawej igły.

    Wiersze od góry: zwykłe owalne, drobne okrągłe (brzoza), klapowane (dąb), wąskie (wierzba).
    """
    kinds = [(54, 1.0, 0.27, 0.0), (120, 0.55, 0.42, 0.0), (44, 1.15, 0.30, 0.3), (90, 1.1, 0.10, 0.0)]
    rows = [_sprig_row(97 + i, *kind) for i, kind in enumerate(kinds)]
    Image.fromarray(np.vstack(rows)).save(OUT / "sprigs_albedo.webp", method=6, quality=90, exact=True)
    return "sprigs"


def _sprig_row(seed: int, count: int, size: float, width: float, lobes: float) -> np.ndarray:
    rng = np.random.default_rng(seed)
    big = 1024
    img = Image.new("RGBA", (big * 2, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    def color(t, light=1.0):
        return (*(np.clip(ramp(np.array(t), "2b5c33", "4a8a3f", "7dad4a", "b2c963") * light, 0, 1) * 255).astype(int), 255)

    for i in range(count):  # liście od ciemnych pod spodem do jasnych na wierzchu
        z = i / (count - 1)
        a, d = rng.random() * 2 * np.pi, 330 * rng.random() ** 0.6 * (1 - 0.25 * z)
        x, y = big / 2 + d * np.cos(a), big / 2 + d * np.sin(a)
        way, long = a + rng.normal(0, 0.6), rng.uniform(120, 175) * size
        along, side = np.array([np.cos(way), np.sin(way)]), np.array([-np.sin(way), np.cos(way)])
        s = np.linspace(0, 1, 25)
        wide = long * width * np.sin(np.pi * s**0.8) ** 0.8 * (1 - lobes * (0.5 + 0.5 * np.cos(s * 8 * np.pi)))
        middle = np.array([x, y]) + s[:, None] * along * long
        tone = 0.1 + 0.6 * z + 0.25 * rng.random()
        for sign, light in ((1, 0.95), (-1, 0.78)):
            edge = middle + (wide * sign)[:, None] * side
            draw.polygon([tuple(p) for p in np.vstack([middle, edge[::-1]])], fill=color(tone, light * (0.75 + 0.3 * z)))
        draw.line([tuple(p) for p in middle], fill=color(min(tone + 0.2, 1)), width=5)
    for i in range(7):  # gałązka świerku: pędy z igłami, nasada na dole
        way = -np.pi / 2 + (i - 3) * 0.27
        root = np.array([big * 1.5, big * 0.97])
        long = big * (0.9 - 0.075 * abs(i - 3))
        for k in range(46):
            s = k / 45
            spot = root + long * (0.1 + 0.88 * s) * np.array([np.cos(way), np.sin(way)])
            for sign in (-1, 1):
                needle = way + sign * rng.uniform(0.5, 0.85)
                tip = spot + (95 - 50 * s) * np.array([np.cos(needle), np.sin(needle)])
                draw.line([tuple(spot), tuple(tip)], fill=color(0.15 + 0.5 * s + 0.2 * rng.random(), 0.9), width=15)
    return np.asarray(img.resize((512, 256), Image.LANCZOS))


def gray(t: np.ndarray, lo: float = 0.45, hi: float = 1.0) -> np.ndarray:
    """Szarość, którą gra mnoży przez kolor zwierzęcia, ubrania albo skały."""
    return np.repeat((lo + (hi - lo) * np.clip(t, 0, 1))[..., None], 3, -1)


def fur() -> str:
    """Sierść: pasma włosów wzdłuż ciała, zbite w kępki."""
    warp = (noise(301, 3, 16) - 0.5) * 0.035
    y, x = (np.arange(N)[:, None], np.arange(N)[None, :])
    move = (warp * N).astype(int)
    hair = noise(302, 110, 900, 0.3, stretch=5)[y, (x + move) % N]
    clump = noise(303, 22, 160, 0.7, stretch=2.2)[y, (x + move) % N]
    tone = noise(304, 1, 6)
    t = 0.55 + (hair - 0.5) * 0.8 + (clump - 0.5) * 0.6 + (tone - 0.5) * 0.45
    return finish("fur", gray(t, 0.45, 1.0), hair * 0.4 + clump * 0.4, 0.008, light=0.3, only="albedo")


def _tiles(rows: int, cols: int, seed: int, shape):
    canvas, rng = Canvas(np.zeros((N, N)), np.full((N, N, 3), 0.35)), np.random.default_rng(seed)
    for row in range(rows):
        for col in range(cols):
            x = (col + 0.5 * (row % 2) + rng.uniform(-0.12, 0.12)) / cols
            y = (row + rng.uniform(-0.12, 0.12)) / rows
            tint, lift = rng.uniform(0.72, 1.0), rng.uniform(0, 0.08)
            canvas.stamp(x % 1, y % 1, np.pi / 2 + rng.normal(0, 0.09), 1.35 / rows, 0.62 / cols, shape(tint, lift))
    return canvas


def feathers() -> str:
    """Pióra zachodzące na siebie, z dutką i promieniami."""
    def one(tint, lift):
        def feather(s, t):
            w = np.sqrt(np.clip(1 - np.clip(s, 0, 1) ** 2.2, 0, 1)) * smooth(-1.05, -0.5, s)
            q = np.abs(t) / np.maximum(w, 1e-4)
            barbs = 0.5 + 0.5 * np.sin((s * 1.2 - np.abs(t) * 0.8) * 46)
            tone = tint * (0.74 + 0.2 * (s + 1) / 2 + 0.09 * barbs - 0.22 * smooth(0.75, 1, q))
            tone = tone + 0.18 * (np.abs(t) < 0.05)
            return (np.abs(s) < 1) & (q < 1), 0.5 - 0.35 * s + lift + 0.1 * (1 - np.minimum(q, 1)), gray(tone, 0, 1)
        return feather
    canvas = _tiles(16, 12, 311, one)
    return finish("feathers", canvas.c, canvas.h, 0.02, light=0.3, only="albedo")


def shell() -> str:
    """Skorupa żółwia: duże tarczki ze słojami."""
    u, v = U + (noise(321, 1, 6) - 0.5) * 0.05, V + (noise(322, 1, 6) - 0.5) * 0.05
    f1, f2, cell, *_ = voronoi(323, 5, 8, u, v, 0.35)
    level = np.random.default_rng(324).random(40)
    seam = smooth(0.0, 0.12, f2 - f1)
    rings = 0.5 + 0.5 * np.sin(f1 * 62 + noise(325, 4, 40) * 5)
    t = 0.30 + 0.32 * (1 - f1) + 0.14 * rings + 0.18 * level[cell] + (noise(326, 20, 300, 0.7) - 0.5) * 0.3
    return finish("shell", gray(t * (0.35 + 0.65 * seam), 0.2, 1.05), seam * 0.6 + rings * 0.08, 0.03, only="albedo")


def hide() -> str:
    """Gładka skóra foki, żółwia i wieloryba: plamki i drobne zmarszczki."""
    spots = smooth(0.56, 0.66, noise(331, 10, 60, 1.2))
    f1, f2, *_ = voronoi(332, 46, 46, U + (noise(333, 4, 30) - 0.5) * 0.03, V)
    crease = smooth(0.0, 0.22, f2 - f1)
    t = 0.74 + 0.08 * crease - 0.34 * spots + (noise(334, 2, 14) - 0.5) * 0.45 + (noise(335, 60, 500, 0.5) - 0.5) * 0.2
    return finish("hide", gray(t, 0.4, 1.0), crease * 0.08, 0.01, only="albedo")


def bark_birch() -> str:
    """Kora brzozy: biała, z poziomymi kreskami i ciemnymi bliznami."""
    dash = smooth(0.72, 0.79, noise(341, 14, 200, 0.9, stretch=0.16))
    thin = smooth(0.6, 0.8, noise(342, 40, 420, 0.6, stretch=0.1))
    scar = smooth(0.70, 0.78, noise(343, 3, 40, 1.2, stretch=0.45))
    tone = np.clip(0.62 + (noise(344, 1, 10) - 0.5) * 0.7 + (noise(345, 40, 500, 0.5, stretch=0.4) - 0.5) * 0.35, 0, 1)
    color = ramp(tone, "d2c9bc", "ece6dc", "fbf8f2")
    color = mix(color, np.broadcast_to(rgb("8d7c6d"), color.shape), thin * 0.15)
    dark = np.clip(dash * 0.85 + scar, 0, 1)
    color = mix(color, ramp(noise(346, 30, 300, 0.7), "1c1817", "4a403a"), dark)
    return finish("bark_birch", color, 0.5 - dark * 0.3, 0.02, only="albedo")


def bark_palm() -> str:
    """Pień palmy: pierścienie po opadłych liściach."""
    rows = 15
    level = V * rows + (noise(351, 2, 9) - 0.5) * 0.45
    k = level % 1
    fibre = noise(352, 30, 600, 0.7, stretch=5)
    ledge = smooth(0.0, 0.16, k)
    tone = np.random.default_rng(353).random(rows)[np.floor(level).astype(int) % rows]
    t = np.clip(0.14 + 0.42 * k + (fibre - 0.5) * 0.7 + 0.2 * tone, 0, 1)
    color = ramp(t, "4b3a2c", "7d674e", "a9906d", "cdb891") * (0.45 + 0.55 * ledge)[..., None]
    return finish("bark_palm", color, k * 0.5 + fibre * 0.2, 0.025, light=0.4, only="albedo")


def bark_pine() -> str:
    """Kora świerku: rudawe, łuszczące się płytki."""
    u, v = U + (noise(361, 2, 20) - 0.5) * 0.08, V + (noise(362, 2, 20) - 0.5) * 0.06
    f1, f2, cell, ox, oy = voronoi(363, 16, 13, u, v, 0.95)
    level = np.random.default_rng(364).random(16 * 13)
    plate = smooth(0.0, 0.2, f2 - f1)
    flake = noise(365, 20, 400, 0.8, stretch=2.5)
    t = np.clip(0.08 + plate * (0.3 + 0.32 * level[cell]) + (flake - 0.5) * 0.55 + oy * 0.25, 0, 1)
    color = ramp(t, "241a18", "53392e", "82604c", "a98a72")
    return finish("bark_pine", color, plate * (0.5 + 0.3 * level[cell]) + flake * 0.2, 0.04, light=0.45, only="albedo")


def needles() -> str:
    """Gęste igły świerku ułożone w pęczki."""
    rng = np.random.default_rng(371)
    canvas = Canvas(np.zeros((N, N)), np.broadcast_to(rgb("14281d"), (N, N, 3)))
    count = 1500
    for i in range(count):
        x, y, way, z = rng.random(), rng.random(), np.pi / 2 + rng.normal(0, 0.7), i / count
        tone = np.clip(z * 0.6 + rng.random() * 0.4, 0, 1)
        body = ramp(np.array(tone), "2c5a3a", "4d8450", "86ab62")
        for k in range(7):
            turn = way + (k - 3) * 0.24

            def needle(s, t, z=z, body=body):
                w = np.clip(1 - np.clip(s, -1, 1) ** 4, 0, 1)
                return (np.abs(s) < 1) & (np.abs(t) < w), z + 0.08 * s, body * (0.72 + 0.28 * (s + 1) / 2 - 0.1 * np.sign(t))[..., None]

            canvas.stamp((x + 0.017 * np.cos(turn)) % 1, (y + 0.017 * np.sin(turn)) % 1, turn, 0.018, 0.0017, needle)
    return finish("needles", canvas.c, canvas.h, 0.02, only="albedo")


def blade() -> str:
    """Długi liść palmy, paproci i trawy: nerw przez środek i skośne żyłki; V biegnie od nasady."""
    side = np.abs(U - 0.5) * 2
    veins = 0.5 + 0.5 * np.sin((V * 26 - side * 7) * 2 * np.pi)
    fibre = noise(381, 20, 500, 0.6, stretch=6)
    t = np.clip(0.30 + 0.22 * V + 0.13 * veins + (fibre - 0.5) * 0.45 + (noise(382, 1, 8) - 0.5) * 0.35, 0, 1)
    color = ramp(t, "2a5a30", "4a8a3e", "7fae4a", "b5c962")
    color = mix(color, np.broadcast_to(rgb("c3cf83"), color.shape), (1 - smooth(0.02, 0.06, side)) * 0.8)
    color = mix(color, np.broadcast_to(rgb("9a8a4a"), color.shape), smooth(0.9, 1.0, side + (fibre - 0.5) * 0.2) * 0.5)
    return finish("blade", color, veins * 0.15 + fibre * 0.1, 0.01, only="albedo")


def snow() -> str:
    """Śnieg: miękkie zaspy, drobne ziarno i iskierki."""
    drift = noise(391, 2, 16, 2.0, stretch=2.2)
    crust = noise(392, 16, 130, 1.3)
    grain = noise(393, 200, 1000, 0.2)
    t = np.clip(0.30 + (drift - 0.5) * 1.0 + 0.32 * crust + (grain - 0.5) * 0.3, 0, 1)
    color = ramp(t, "c3d2e6", "dfe8f3", "f3f7fc", "ffffff")
    color = np.clip(color + (smooth(0.80, 0.9, grain) * 0.25)[..., None], 0, 1)
    return finish("snow", color, drift * 0.6 + crust * 0.4, 0.03, light=0.3, ao=0.8, only="albedo")


def litter() -> str:
    """Ściółka leśna: zeschłe liście, igły i patyki na ziemi."""
    rng = np.random.default_rng(401)
    soil = noise(402, 3, 300, 1.0)
    canvas = Canvas(soil * 0.1, ramp(soil, "2b2016", "4d3a26"))
    for i in range(2300):
        x, y = rng.random(2)
        z = i / 2300 * 0.5
        body = ramp(np.array(rng.random()), "4a3320", "7a5228", "a8763a", "6f7038", "8f5a34")
        curl = rng.normal(0, 0.5)

        def leaf(s, t, z=z, body=body, curl=curl):
            t = t - curl * s**2
            w = np.clip(1 - s**2, 0, 1) ** 0.8
            q = np.abs(t) / np.maximum(w, 1e-4)
            tone = 0.7 + 0.25 * np.sign(t) * 0.5 + 0.2 * (np.abs(t) < 0.07) + 0.15 * smooth(0.6, 1, q)
            return (np.abs(s) < 1) & (q < 1), z + 0.12 * (1 - np.minimum(q, 1) ** 2), body * tone[..., None]

        length = rng.uniform(0.010, 0.024)
        canvas.stamp(x, y, rng.random() * 6.28, length, length * rng.uniform(0.3, 0.6), leaf)
    for _ in range(90):
        x, y = rng.random(2)
        wood = ramp(np.array(rng.random()), "3b2a1e", "80664a")
        canvas.stamp(x, y, rng.random() * 6.28, rng.uniform(0.03, 0.07), 0.0022,
                     lambda s, t, wood=wood: ((np.abs(s) < 1) & (np.abs(t) < 1), 0.62 - 0.1 * t**2, wood * (0.7 + 0.4 * (1 - t**2))[..., None]))
    return finish("litter", canvas.c, canvas.h, 0.02, light=0.4, only="albedo")


def cliff() -> str:
    """Urwisko: poziome warstwy skały, pionowe spękania i zacieki."""
    bend = (noise(411, 1, 6) - 0.5) * 0.16 + (noise(412, 5, 40) - 0.5) * 0.035
    rng = np.random.default_rng(413)
    edges = np.sort(rng.random(15))
    level = (V + bend) % 1
    layer = np.searchsorted(edges, level) % 15
    low = np.concatenate([[edges[-1] - 1], edges])[np.searchsorted(edges, level)]
    high = np.concatenate([edges, [edges[0] + 1]])[np.searchsorted(edges, level)]
    k = (level - low) / (high - low)
    hard, tone = rng.random(15)[layer], rng.random(15)[layer]
    f1, f2, cell, ox, oy = voronoi(414, 13, 6, U + (noise(415, 2, 30) - 0.5) * 0.09, V + bend, 0.95)
    crack = smooth(0.0, 0.10, f2 - f1)
    rough = noise(416, 8, 400, 1.1)
    h = 0.35 * hard + 0.22 * np.sqrt(np.clip(k * (1 - k) * 4, 0, 1)) + 0.18 * crack + 0.3 * rough + 0.12 * ox
    t = np.clip(0.02 + h * 0.62 + (tone - 0.5) * 0.28 + (rough - 0.5) * 0.35, 0, 1)
    color = ramp(t, "3f3d3d", "6c6762", "918a80", "b3a999", "d3c9b6")
    streak = smooth(0.56, 0.74, noise(417, 6, 80, 1.0, stretch=7))
    color = color * (1 - 0.28 * streak)[..., None]
    lichen = smooth(0.62, 0.72, noise(418, 6, 120, 1.1))
    color = mix(color, ramp(rough, "6f7a4e", "a5a56a"), lichen * 0.5)
    return finish("cliff", color, h, 0.07, light=0.55, only="albedo")


def basalt() -> str:
    """Zastygła lawa: ciemna, porowata, z rdzawymi nalotami."""
    flow = noise(421, 2, 26, 1.3, stretch=0.6)
    f1, *_ = voronoi(422, 60, 60, U + (noise(423, 6, 50) - 0.5) * 0.03, V, 0.95)
    size = noise(424, 4, 40)
    pore = (1 - smooth(0.10, 0.30, f1 / np.maximum(size * 1.7, 0.05))) * smooth(0.4, 0.6, size)
    rough = noise(425, 10, 500, 1.0)
    fold = noise(427, 5, 70, 1.2, stretch=0.4)
    h = 0.4 * flow + 0.2 * fold + 0.3 * rough - 0.35 * pore
    t = np.clip(0.18 + flow * 0.35 + (rough - 0.5) * 0.7 + fold * 0.12 - pore * 0.35, 0, 1)
    color = ramp(t, "3a3638", "625c5d", "8a8281", "aba19b")
    rust = smooth(0.58, 0.75, noise(426, 3, 70, 1.2))
    color = mix(color, ramp(rough, "6a4030", "a86a48"), rust * 0.5)
    return finish("basalt", color, h, 0.06, light=0.5, only="albedo")


def cloth() -> str:
    """Tkany materiał: osnowa, wątek i lekkie zagniecenia."""
    n = 110
    a, b = np.sin(U * n * 2 * np.pi), np.sin(V * n * 2 * np.pi)
    over = (np.floor(U * n * 2) + np.floor(V * n * 2)) % 2
    thread = np.where(over > 0, np.abs(a), np.abs(b))
    fold = noise(431, 1, 9, 1.7, stretch=0.5)
    t = 0.45 + 0.28 * thread + (fold - 0.5) * 0.9 + (noise(432, 60, 700, 0.4) - 0.5) * 0.3
    return finish("cloth", gray(t, 0.5, 1.0), thread * 0.2 + fold, 0.01, light=0.3, only="albedo")


def leather() -> str:
    """Skóra wyprawiona i drewno narzędzi: drobne bruzdy i przetarcia."""
    f1, f2, cell, *_ = voronoi(441, 70, 70, U + (noise(442, 5, 60) - 0.5) * 0.02, V)
    crease = smooth(0.0, 0.25, f2 - f1)
    worn = noise(443, 2, 30, 1.2)
    t = 0.52 + 0.10 * crease + (worn - 0.5) * 0.9
    return finish("leather", gray(t, 0.45, 1.0), crease * 0.1 + worn, 0.012, only="albedo")


def dragon(name: str, seed: int, dark: str, mid: str, bright: str, glow: str) -> str:
    rng = np.random.default_rng(seed)
    cols, rows = 12, 16
    drift = noise(seed + 1, 1, 5)
    canvas = Canvas(np.full((N, N), -1.0), np.broadcast_to(rgb(dark), (N, N, 3)))
    for row in range(rows):
        for col in range(cols):
            x = (col + 0.5 * (row % 2) + 0.25) / cols
            y = (row + 0.5) / rows
            tint = drift[int(y * N) % N, int(x * N) % N] * 0.75 + rng.random() * 0.25
            lift = rng.uniform(0, 0.07)

            def scale(s, t, tint=tint, lift=lift):
                k = np.clip((s + 1) / 2, 0, 1)
                w = np.clip(1 - np.clip(s, 0, 1) ** 2.1, 0, 1) ** 0.72
                q = np.abs(t) / np.maximum(w, 1e-4)
                base = ramp(np.clip(k * 0.72 + tint * 0.38, 0, 1), dark, mid, bright)
                ridge = np.exp(-((t / 0.1) ** 2)) * smooth(-0.6, 0.5, s) * (1 - smooth(0.6, 1, s))
                rim = smooth(0.8, 0.97, q) * smooth(-0.1, 0.5, s)
                out = mix(base, np.broadcast_to(rgb(glow), base.shape), rim * 0.8 + ridge * 0.35)
                dome = np.sqrt(np.clip(1 - np.minimum(q, 1) ** 2, 0, 1))
                height = k * 0.75 + 0.28 * dome + 0.07 * ridge + lift
                return (np.abs(s) < 1) & (q < 1), height, out

            canvas.stamp(x, y, np.pi / 2, 1.28 / rows, 0.56 / cols, scale)
    streak = (noise(seed + 2, 30, 400, 0.8) - 0.5) * 0.22
    color = np.clip(canvas.c * (1 + streak)[..., None], 0, 1)
    return finish(name, color, canvas.h + streak * 0.08, 0.035, light=0.45, only="albedo")


def dragon_scales() -> str:
    """Szare łuski: kolor cienia, środka i krawędzi dobiera w grze dragon_skin.gdshader."""
    return dragon("dragon_scales", 71, "2a2a2a", "7a7a7a", "b8b8b8", "f4f4f4")


def _stones(name: str, edge: np.ndarray, level: np.ndarray, seed: int, wide: float) -> str:
    """Kamienie rozdzielone zaprawą, w szarościach: kolor nadaje w grze styl lochu."""
    chips = noise(seed, 6, 90, 1.1)
    worn = edge + (chips - 0.5) * wide * 0.9
    stone = smooth(0, wide, worn)
    pits = smooth(0.62, 0.8, noise(seed + 1, 30, 200, 0.9))
    cracks = smooth(0.035, 0.0, np.abs(noise(seed + 2, 3, 40, 1.5) - 0.5)) * smooth(0.52, 0.7, noise(seed + 3, 1, 6))
    h = stone * (0.55 + level * 0.25 + (chips - 0.5) * 0.3) - pits * 0.06 - cracks * 0.12
    t = np.clip(0.16 + stone * (0.4 + level * 0.3) + (noise(seed + 4, 2, 120, 1.0) - 0.5) * 0.45 - cracks * 0.25 - pits * 0.1, 0, 1)
    color = ramp(t, "2f2e33", "6d6a6c", "a5a09b", "cfc8bb")
    return finish(name, color, h, 0.05, light=0.5, only="albedo")


def masonry() -> str:
    """Mur z nierównych bloków w rzędach, na ściany lochów."""
    rows, cols = 6, 3
    rng = np.random.default_rng(301)
    bent = V + (noise(302, 1, 5) - 0.5) * 0.02
    y = bent * rows
    row = np.floor(y).astype(int) % rows
    cuts = (np.arange(cols) + rng.uniform(-0.22, 0.22, (rows, cols))) / cols
    x = (U + (row % 2) / (2 * cols) + (noise(303, 1, 5) - 0.5) * 0.015) % 1
    edge, cell = np.full((N, N), 9.0), np.zeros((N, N), int)
    for k in range(cols):
        gap = np.abs((x - cuts[row, k] + 0.5) % 1 - 0.5)
        edge = np.minimum(edge, gap)
        cell = np.where((x - cuts[row, k]) % 1 < (x - cuts[row, cell]) % 1, k, cell)
    up = y - np.floor(y)
    edge = np.minimum(edge, np.minimum(up, 1 - up) / rows)
    return _stones("masonry", edge, rng.random((rows, cols))[row, cell], 304, 0.014)


def icewall() -> str:
    """Lity lód: gładkie tafle, białe pęknięcia i pęcherzyki powietrza."""
    u, v = U + (noise(321, 1, 5) - 0.5) * 0.12, V + (noise(322, 1, 5) - 0.5) * 0.12
    f1, f2, cell, _, _ = voronoi(323, 3, 3, u, v, 0.8)
    level = np.random.default_rng(324).random(9)[cell]
    rim = smooth(0.045, 0.0, (f2 - f1) / 6)
    veins = smooth(0.03, 0.0, np.abs(noise(325, 2, 30, 1.6) - 0.5)) * smooth(0.4, 0.65, noise(326, 1, 5))
    bubbles = smooth(0.72, 0.84, noise(327, 20, 120, 0.9)) * 0.5
    t = np.clip(0.28 + level * 0.3 + (noise(328, 1, 40, 1.4) - 0.5) * 0.7 + rim * 0.5 + veins * 0.4 + bubbles * 0.25, 0, 1)
    h = level * 0.3 - rim * 0.3 - veins * 0.1 + noise(329, 1, 12) * 0.3
    return finish("icewall", ramp(t, "25527a", "5b9cc4", "a5d6ea", "f2fcff"), h, 0.05, light=0.5, only="albedo")


def rootwall() -> str:
    """Stary mur świątyni porośnięty mchem; w szczelinach biegną korzenie."""
    rows, cols = 4, 3
    rng = np.random.default_rng(331)
    y = (V + (noise(332, 1, 5) - 0.5) * 0.03) * rows
    row = np.floor(y).astype(int) % rows
    x = ((U + (row % 2) / (2 * cols) + (noise(333, 1, 5) - 0.5) * 0.02) % 1) * cols
    side, up = np.abs(x - np.round(x)) / cols, np.abs(y - np.round(y)) / rows
    level = rng.random((rows, cols))[row, np.floor(x).astype(int) % cols]
    stone = smooth(0, 0.016, np.minimum(side, up) + (noise(334, 6, 90, 1.1) - 0.5) * 0.014)
    moss = smooth(0.46, 0.62, noise(335, 2, 60, 1.2) + (1 - stone) * 0.16)
    root = smooth(0.022, 0.006, np.abs(noise(336, 2, 14, 2.0) - 0.5)) * smooth(0.42, 0.55, noise(337, 1, 4))
    grain = (noise(338, 3, 120, 1.0) - 0.5) * 0.5
    color = ramp(np.clip(0.14 + stone * (0.4 + level * 0.3) + grain, 0, 1), "2b2a24", "6b6858", "a19c84", "cdc8ab")
    color = mix(color, ramp(np.clip(0.5 + grain * 1.6, 0, 1), "1f3512", "41621f", "7c9a3c"), moss * 0.85)
    color = mix(color, ramp(np.clip(0.5 + grain, 0, 1), "3a2616", "6a4a2c", "94714a"), root)
    h = stone * (0.55 + level * 0.25) + moss * 0.15 + root * 0.5 + grain * 0.1
    return finish("rootwall", color, h, 0.05, light=0.5, only="albedo")


def flagstone() -> str:
    """Posadzka z wydeptanych płyt o nieregularnych kształtach."""
    u, v = U + (noise(311, 1, 6) - 0.5) * 0.05, V + (noise(312, 1, 6) - 0.5) * 0.05
    f1, f2, cell, _, _ = voronoi(313, 4, 4, u, v, 0.7)
    return _stones("flagstone", (f2 - f1) / 8, np.random.default_rng(314).random(16)[cell], 315, 0.013)


# --- powietrzne miasto -------------------------------------------------------


class Boards:
    """Siedem desek wzdłuż V, ze słojami, sękami, gwoździami i pęknięciami. Każda ma jedno łączenie."""

    COUNT = 7

    def __init__(self, seed: int, gap: float = 0.035):
        rng = np.random.default_rng(seed)
        x = U * self.COUNT
        self.board = np.floor(x).astype(int)
        shift = rng.permutation(self.COUNT)[self.board] / self.COUNT + 0.07
        self.across = x - self.board  # 0..1 w poprzek deski
        self.along = (V + shift) % 1  # łączenie wypada w 0
        joint = np.minimum(self.along, 1 - self.along)
        side = np.minimum(self.across, 1 - self.across)
        self.edge = smooth(0.0, gap, side) * smooth(0.0, 0.005, joint)
        self.worn = smooth(0.25, 0.0, side) + smooth(0.03, 0.0, joint)  # brzegi wycierają się pierwsze
        self.tone = rng.random(self.COUNT)[self.board]
        # Sęki rozpychają słoje.
        self.knot, push = np.zeros((N, N)), np.zeros((N, N))
        for b in range(self.COUNT):
            for _ in range(rng.integers(1, 3)):
                at, long = rng.uniform(0.3, 0.7), rng.uniform(0.15, 0.85)
                near = np.hypot((self.across - at) * 1.3, (self.along - long) * 12) * (self.board == b)
                far = np.where(self.board == b, near, 9)
                self.knot = np.maximum(self.knot, smooth(0.17, 0.09, far))
                push += np.exp(-((far / 0.3) ** 2)) * 1.6
        wave = noise(seed + 1, 1, 9, 1.6, stretch=0.3)
        rings = np.sin((self.across * 3.5 + wave * 5 + push + self.tone * 7) * 2 * np.pi)
        self.grain = np.clip(noise(seed + 2, 6, 300, 0.9, stretch=12) * 0.72 + (0.5 + 0.5 * rings) * 0.28, 0, 1)
        self.crack = smooth(0.72, 0.8, noise(seed + 3, 5, 200, 1.0, stretch=26))
        nail = np.full((N, N), 9.0)
        for a in (0.2, 0.8):
            nail = np.minimum(nail, np.hypot((self.across - a) / self.COUNT, joint - 0.018))
        self.nail = smooth(0.0052, 0.004, nail)
        self.rust = np.exp(-((nail / 0.012) ** 2)) * (1 - self.nail)

    def save(self, name: str, color: np.ndarray, nail: str = "3a3634", depth: float = 0.02) -> str:
        color = mix(color, color * rgb("6b4a35"), self.rust * 0.7)
        color = mix(color, np.broadcast_to(rgb(nail), color.shape), self.nail)
        color = color * (0.22 + 0.78 * self.edge)[..., None]
        h = self.edge * 0.6 + self.grain * 0.2 - self.crack * 0.25 + self.nail * 0.15
        return finish(name, color, h, depth, only="albedo")


def deck_market() -> str:
    """Rynek: miodowe deski, wydeptane, z kilkoma nowszymi łatami."""
    b = Boards(501)
    t = np.clip(b.grain * 0.75 + b.tone * 0.3 - b.crack * 0.3, 0, 1)
    color = ramp(t, "56341a", "8f5f33", "bf8a4e", "e2b878")
    fresh = ramp(t, "7a4a22", "b98146", "dcae6c", "f2d49a")
    color = np.where(np.isin(b.board, (2, 5))[..., None], fresh, color)
    color = mix(color, np.broadcast_to(rgb("3c2212"), color.shape), b.knot * 0.75)
    return b.save("deck_market", mix(color, color * 0.72, smooth(0.55, 0.75, noise(505, 1, 14))))


def deck_homes() -> str:
    """Osiedle: deski z różnych łodzi, każda w innym, łuszczącym się kolorze."""
    b = Boards(511)
    paints = np.array([rgb(c) for c in ("4f8f93", "e0d2ae", "b9583f", "7ea08a", "d9a441", "5f7fa6", "d8c9b0")])
    wood = ramp(np.clip(b.grain * 0.8 + b.tone * 0.2, 0, 1), "5a4030", "8d6c50", "b8987a")
    coat = paints[b.board] * (0.8 + b.grain * 0.32)[..., None]
    flake = noise(515, 3, 160, 1.0, stretch=3) + b.worn * 0.14 + b.crack * 0.3 + b.knot * 0.2
    color = mix(coat, wood, smooth(0.56, 0.6, flake))
    return b.save("deck_homes", mix(color, color * 0.7, smooth(0.53, 0.56, flake) * smooth(0.62, 0.59, flake)))


def deck_mayor() -> str:
    """Taras burmistrza: lakierowany mahoń z jasnymi fugami i intarsją."""
    b = Boards(521, gap=0.02)
    t = np.clip(b.grain * 0.8 + b.tone * 0.25, 0, 1)
    color = ramp(t, "3a1c12", "653322", "8a5034", "b07a50")
    inlay = np.isin(b.board, (1, 4)) & (np.abs(b.across - 0.5) < 0.2)
    diamond = (np.abs(b.across - 0.5) * 2.5 + np.abs((b.along * 14) % 1 - 0.5)) < 0.42
    color = np.where((inlay & diamond)[..., None], ramp(t, "b98a4a", "e8c884"), color)
    b.edge = np.maximum(b.edge, 0.9)
    seam = smooth(0.045, 0.03, np.minimum(b.across, 1 - b.across))
    return b.save("deck_mayor", mix(color, ramp(b.grain, "c9b184", "e6d3a8"), seam), nail="d0a548", depth=0.01)


def deck_tower() -> str:
    """Wieża z lunetą: granatowa farba i złote gwiazdy."""
    b = Boards(531)
    wood = ramp(b.grain, "4b3a30", "87705a", "b49c80")
    color = ramp(np.clip(b.grain * 0.7 + b.tone * 0.4, 0, 1), "16213f", "24386a", "38548c")
    rng = np.random.default_rng(535)
    for col in range(Boards.COUNT):
        for row in range(3):
            x, y = (col + 0.5) / Boards.COUNT, (row + rng.uniform(0.2, 0.8)) / 3
            dx, dy = U - x, (V - y + 0.5) % 1 - 0.5
            size = rng.choice([0.02, 0.032, 0.046])
            wave = np.abs(((np.arctan2(dy, dx) / (2 * np.pi) * 5 + 0.25) % 1) - 0.5) * 2
            star = np.hypot(dx, dy) < size * (0.42 + 0.58 * wave**1.4)
            color = np.where(star[..., None], ramp(b.grain, "c08a2c", "f3cf6a"), color)
    flake = noise(536, 3, 160, 1.0, stretch=3) + b.worn * 0.1 + b.crack * 0.25
    return b.save("deck_tower", mix(color, wood, smooth(0.62, 0.66, flake)))


def deck_harbour() -> str:
    """Przystań: deski posrebrzone słońcem i deszczem, z zaciekami i mchem w szparach."""
    b = Boards(541, gap=0.05)
    t = np.clip(b.grain * 0.85 + b.tone * 0.25 - b.crack * 0.55, 0, 1)
    color = ramp(t, "3b3835", "6f6a62", "9d978a", "cbc5b4")
    color = mix(color, color * rgb("8f8a86"), smooth(0.52, 0.62, noise(545, 1, 12)))
    moss = smooth(0.7, 0.84, noise(546, 2, 90, 1.1) + b.worn * 0.2)
    color = mix(color, ramp(b.grain, "3c4a22", "7d8c48"), moss * 0.8)
    return b.save("deck_harbour", mix(color, color * 0.45, b.knot * 0.8), depth=0.03)


def deck_pier() -> str:
    """Pomosty: ciemne, smołowane deski porysowane smoczymi pazurami."""
    b = Boards(551, gap=0.045)
    t = np.clip(b.grain * 0.8 + b.tone * 0.35 - b.crack * 0.4, 0, 1)
    color = ramp(t, "2a211c", "54443a", "7c6654", "a58c72")
    rng, claw = np.random.default_rng(555), np.zeros((N, N))
    for _ in range(7):
        x, y, turn = rng.random(), rng.random(), rng.uniform(-0.6, 0.6)
        dx, dy = (U - x + 0.5) % 1 - 0.5, (V - y + 0.5) % 1 - 0.5
        s, r = dx * np.sin(turn) + dy * np.cos(turn), dx * np.cos(turn) - dy * np.sin(turn)
        for k in (-1, 0, 1):
            deep = np.clip(1 - (s / (0.1 - 0.02 * abs(k))) ** 2, 0, 1)
            claw = np.maximum(claw, smooth(0.0045, 0.002, np.abs(r - k * 0.022 - s * s * 0.8) / np.maximum(deep, 0.05)))
    return b.save("deck_pier", mix(color, ramp(b.grain, "b08d66", "dcbd92"), claw * 0.75), depth=0.03)


def timber() -> str:
    """Belki ciosane toporem: płaskie ślady ostrza, długie pęknięcia i słoje wzdłuż V."""
    f1, f2, cell, _, oy = voronoi(561, 9, 14, U + (noise(562, 1, 8) - 0.5) * 0.05, V, 0.9)
    cut = oy * 0.5 + np.random.default_rng(563).random(9 * 14)[cell] * 0.4
    grain = noise(564, 8, 320, 0.9, stretch=12)
    crack = smooth(0.7, 0.77, noise(565, 3, 200, 1.1, stretch=24))
    t = np.clip(0.18 + grain * 0.66 + cut * 0.14 - crack * 0.5, 0, 1)
    color = ramp(t, "2c1c14", "5c3d28", "8b6342", "b98e62")
    return finish("timber", color, cut * 0.12 + grain * 0.2 - crack * 0.4, 0.03, only="albedo")


def rope() -> str:
    """Lina skręcona z trzech pasm; U biegnie dookoła, V wzdłuż."""
    x = (U + V) * 3
    strand = np.sqrt(np.clip(1 - ((x % 1) * 2 - 1) ** 2, 0, 1))
    fibre = 0.5 + 0.5 * np.sin((U * 2 - V) * 34 * np.pi + noise(571, 2, 20) * 6)
    t = np.clip(strand * 0.62 + fibre * 0.16 + (noise(572, 20, 400, 0.6) - 0.5) * 0.4, 0, 1)
    return finish("rope", ramp(t, "3b2a1a", "87683f", "c4a26a", "ecd6a2"), strand, 0.05, only="albedo")


def _mark(name: str, wide: float, deep: float, seed: int, paint) -> str:
    """Znak malowany na deskach: przezroczyste tło, a farba starta. Wymiary w metrach."""
    img = Image.new("RGBA", (N, N), (240, 226, 190, 0))

    def spot(x, y):
        return ((x / wide + 0.5) * N, (y / deep + 0.5) * N)

    paint(ImageDraw.Draw(img), spot)
    data = np.asarray(img) / 255
    wear = noise(seed, 3, 260, 0.9)
    alpha = data[..., 3] * (0.9 - 0.75 * smooth(0.5, 0.72, wear))
    # Kolor bez tła przy krawędziach, żeby farba nie miała jasnej obwódki.
    out = np.dstack([data[..., :3], alpha]).reshape(SIZE, 2, SIZE, 2, 4)
    weight = out[..., 3:] + 1e-4
    flat = (out[..., :3] * weight).sum((1, 3)) / weight.sum((1, 3))
    done = np.dstack([flat, out[..., 3].mean((1, 3))])
    Image.fromarray((done * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}_albedo.webp", method=6, quality=92, exact=True)
    return name


WHITE, RED, NAVY = (240, 226, 190, 255), (176, 58, 42, 255), (38, 66, 110, 255)


def _ring(draw, spot, far: float, thick: float, color) -> None:
    turns = np.linspace(0, 2 * np.pi, 181)
    for a, b in zip(turns, turns[1:]):
        corners = [(far, a), (far, b), (far - thick, b), (far - thick, a)]
        draw.polygon([spot(r * np.cos(t), r * np.sin(t)) for r, t in corners], fill=color)


def mark_compass() -> str:
    """Róża wiatrów na środku rynku."""

    def paint(draw, spot):
        _ring(draw, spot, 12.6, 0.55, NAVY)
        _ring(draw, spot, 11.7, 0.22, WHITE)
        for i in range(48):
            t, w = i * np.pi / 24, 0.012 if i % 4 else 0.03
            draw.polygon([spot(r * np.cos(a), r * np.sin(a)) for r, a in ((13.9, t - w), (13.9, t + w), (13, t + w), (13, t - w))],
                         fill=WHITE)
        for step, far, near, colors in ((1, 7.4, 3.6, (NAVY, WHITE)), (0, 11.0, 3.6, (RED, WHITE))):
            for i in range(4):
                t = i * np.pi / 2 + step * np.pi / 4
                for sign, color in zip((-1, 1), colors):
                    side = t + sign * np.pi / 4
                    draw.polygon([spot(0, 0), spot(far * np.cos(t), far * np.sin(t)),
                                  spot(near * np.cos(side), near * np.sin(side))], fill=color)

    return _mark("mark_compass", 40, 40, 581, paint)


def mark_landing() -> str:
    """Lądowisko smoków: krąg ze śladem łapy i pasy na końcach pomostu."""

    def paint(draw, spot):
        _ring(draw, spot, 5.4, 0.5, WHITE)
        _ring(draw, spot, 4.6, 0.2, RED)
        turns = np.linspace(0, 2 * np.pi, 60)
        draw.polygon([spot(1.7 * np.cos(t), 1.9 + (1.0 if np.sin(t) > 0 else 1.35) * np.sin(t)) for t in turns], fill=WHITE)
        for lean in (-0.72, 0.0, 0.72):  # palce zakończone pazurami
            way, side = np.array([np.sin(lean), -np.cos(lean)]), np.array([np.cos(lean), np.sin(lean)])
            s = np.linspace(0, 1, 30)
            wide = 0.62 * np.sin(np.pi * s**0.45) ** 0.9
            line = np.array([0, 1.5]) + way * (1.75 + 3.2 * s)[:, None]
            draw.polygon([spot(*q) for q in np.vstack([line + side * wide[:, None], (line - side * wide[:, None])[::-1]])], fill=WHITE)
        for end in (-1, 1):
            for i in range(14):
                y = -6.5 + i * 13 / 14
                draw.polygon([spot(end * 13.6, y), spot(end * 12.5, y + 0.5), spot(end * 12.5, y + 1.43), spot(end * 13.6, y + 0.93)],
                             fill=RED if i % 2 else WHITE)
            for k in (0, 1):  # strzałki do kręgu
                x = end * (10.6 - k * 1.9)
                draw.polygon([spot(x, -2), spot(x - end * 1.6, 0), spot(x, 2), spot(x + end * 0.7, 2),
                              spot(x - end * 0.9, 0), spot(x + end * 0.7, -2)], fill=WHITE)

    return _mark("mark_landing", 29, 14, 591, paint)


MATERIALS = {
    f.__name__: f
    for f in (grass, meadow, rock, cliff, basalt, sand, snow, litter, water, ocean, foam, thatch, planks, tapa, cloth, leather,
              bark, bark_birch, bark_palm, bark_pine, leaves, petals, needles, blade, sprigs, masonry, flagstone, icewall, rootwall, fur, feathers, shell, hide,
              dragon_scales, deck_market, deck_homes, deck_mayor, deck_tower, deck_harbour, deck_pier, timber, rope,
              mark_compass, mark_landing)
}


def run(name: str) -> str:
    return MATERIALS[name]()


if __name__ == "__main__":
    names = sys.argv[1:] or list(MATERIALS)
    unknown = [n for n in names if n not in MATERIALS]
    if unknown:
        sys.exit(f"Nieznane: {', '.join(unknown)}. Dostępne: {', '.join(MATERIALS)}")
    with ProcessPoolExecutor(max_workers=4) as pool:
        for done in pool.map(run, names):
            print("gotowe:", done)
