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


def grass() -> str:
    rng = np.random.default_rng(11)
    patch = noise(12, 1, 7)
    canvas = Canvas(noise(13, 8, 60) * 0.1, ramp(patch, "1f4a26", "2c5f2b"))
    for i in range(9000):
        x, y = rng.random(2)
        z = i / 9000 * 0.55
        warm = patch[int(y * N), int(x * N)] * 0.7 + rng.random() * 0.3
        tip = ramp(np.array(warm), "4fae4a", "8fce4e", "d3e667")
        root = ramp(np.array(warm), "1d5a33", "2f7a34")
        bend = rng.normal(0, 1.1)

        def blade(s, t, z=z, tip=tip, root=root, bend=bend):
            k = np.clip((s + 1) / 2, 0, 1)
            t = t - bend * k**2
            w = (1 - k) ** 0.6 * 0.95
            col = root + (tip - root) * (k**0.8)[..., None]
            col = col * (1 + 0.16 * np.sign(t) * (np.abs(t) > 0.06))[..., None]
            return (np.abs(s) < 1) & (np.abs(t) < w), z + 0.35 * k - 0.08 * np.abs(t), col

        canvas.stamp(x, y, -np.pi / 2 + rng.normal(0, 0.55), rng.uniform(0.022, 0.04),
                     rng.uniform(0.0035, 0.0058), blade)
    for _ in range(26):
        x, y = rng.random(2)
        petal = rgb(rng.choice(["fff6e0", "ffd9ec", "ffe98a"]))
        turn = rng.random() * 6.28

        def flower(s, t, petal=petal, turn=turn):
            r, a = np.hypot(s, t), np.arctan2(t, s) + turn
            edge = 0.62 + 0.36 * np.abs(np.cos(2.5 * a))
            col = petal * (0.8 + 0.2 * np.clip(r, 0, 1))[..., None]
            col = np.where((r < 0.27)[..., None], rgb("f5a623"), col)
            return r < edge, 1.05 + 0.1 * (1 - r), col

        size = rng.uniform(0.008, 0.012)
        canvas.stamp(x, y, 0, size, size, flower)
    return finish("grass", canvas.c, canvas.h, 0.02)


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
    rng = np.random.default_rng(61)
    canvas = Canvas(np.zeros((N, N)), np.broadcast_to(rgb("123a2a"), (N, N, 3)))
    count = 1500
    for i in range(count):
        x, y = rng.random(2)
        z = i / count
        hue = np.clip(z * 0.65 + rng.random() * 0.4, 0, 1)
        body = ramp(np.array(hue), "1f6b3d", "3f9a45", "7cc24c", "bfe05f")

        def leaf(s, t, z=z, body=body):
            w = np.clip(1 - s**2, 0, 1) ** 0.75 * (1 - 0.3 * s)
            q = np.abs(t) / np.maximum(w, 1e-4)
            vein = np.abs(np.sin((s * 1.0 - np.abs(t) * 0.55) * 14)) < 0.13
            tone = 0.72 + 0.28 * (s + 1) / 2 + 0.1 * np.sign(t) + 0.14 * smooth(0.72, 1, q)
            tone = tone + 0.12 * vein + 0.3 * (np.abs(t) < 0.055)
            height = z + 0.13 * np.sqrt(np.clip(1 - q**2, 0, 1)) + 0.05 * s
            return (np.abs(s) < 1) & (q < 1), height, body * tone[..., None]

        length = rng.uniform(0.032, 0.052)
        canvas.stamp(x, y, rng.random() * 6.283, length, length * rng.uniform(0.4, 0.52), leaf)
    return finish("leaves", canvas.c, canvas.h, 0.022)


def sprigs() -> str:
    """Gałązki z przezroczystym tłem: po lewej liście, po prawej igły."""
    rng = np.random.default_rng(97)
    big = 1024
    img = Image.new("RGBA", (big * 2, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    def color(t, light=1.0):
        return (*(np.clip(ramp(np.array(t), "1f6b3d", "3f9a45", "7cc24c", "bfe05f") * light, 0, 1) * 255).astype(int), 255)

    for i in range(54):  # liście od ciemnych pod spodem do jasnych na wierzchu
        z = i / 53
        a, d = rng.random() * 2 * np.pi, 330 * rng.random() ** 0.6 * (1 - 0.25 * z)
        x, y = big / 2 + d * np.cos(a), big / 2 + d * np.sin(a)
        way, long = a + rng.normal(0, 0.6), rng.uniform(120, 175)
        along, side = np.array([np.cos(way), np.sin(way)]), np.array([-np.sin(way), np.cos(way)])
        s = np.linspace(0, 1, 12)
        wide = long * 0.27 * np.sin(np.pi * s**0.8) ** 0.8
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
    img.resize((512, 256), Image.LANCZOS).save(OUT / "sprigs_albedo.webp", method=6, quality=90, exact=True)
    return "sprigs"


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
    return finish(name, color, canvas.h + streak * 0.08, 0.035, light=0.45)


def dragon_red() -> str:
    return dragon("dragon_red", 71, "4a0d1c", "b3202a", "f0592b", "ffc857")


def dragon_blue() -> str:
    return dragon("dragon_blue", 81, "10194f", "1f52b5", "2fa4e0", "a8f5ff")


MATERIALS = {
    f.__name__: f
    for f in (grass, rock, sand, water, ocean, foam, thatch, planks, tapa, bark, leaves, sprigs, dragon_red, dragon_blue)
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
