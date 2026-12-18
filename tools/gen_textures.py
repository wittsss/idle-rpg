"""Generates Hearthmoor's tileable hand-painted textures into assets/textures/.

Run:  python3 tools/gen_textures.py

Textures are mostly luminance with gentle warm/cool shifts, so the game can
tint them per zone (Art.mat colours, terrain vertex colours) and keep one set
of brushwork everywhere. Everything tiles: noise is made in Fourier space and
brush strokes wrap around the edges.
"""
import math
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1234)


def fnoise(n, scale, power=2.0):
    """Tileable fractal noise in 0..1. scale ~ feature size in pixels."""
    f = np.fft.fftfreq(n)
    fx, fy = np.meshgrid(f, f)
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1.0
    amp = 1.0 / (r ** power) * np.exp(-(r * scale) ** 2 * 0.5) if False else 1.0 / (1.0 + (r * scale) ** power)
    amp[0, 0] = 0
    ph = rng.uniform(0, 2 * np.pi, (n, n))
    img = np.real(np.fft.ifft2(amp * np.exp(1j * ph)))
    img -= img.min()
    img /= img.max()
    return img


def stroke(canvas, cx, cy, length, width, angle, value, soft=1.0):
    """Adds a soft brush stroke (wrapping) to a 2-D (or 3-D, last axis = channels) canvas."""
    n = canvas.shape[0]
    rad = int(max(length, width) + 3)
    ys, xs = np.mgrid[-rad:rad + 1, -rad:rad + 1]
    c, s = math.cos(angle), math.sin(angle)
    u = (xs * c + ys * s) / max(length, 0.5)
    v = (-xs * s + ys * c) / max(width, 0.5)
    d = u * u + v * v
    a = np.clip(1.0 - d, 0, 1) ** soft
    ix = (np.arange(-rad, rad + 1) + int(cx)) % n
    iy = (np.arange(-rad, rad + 1) + int(cy)) % n
    if canvas.ndim == 2:
        sub = canvas[np.ix_(iy, ix)]
        canvas[np.ix_(iy, ix)] = sub * (1 - a) + value * a
    else:
        sub = canvas[np.ix_(iy, ix)]
        canvas[np.ix_(iy, ix)] = sub * (1 - a[..., None]) + np.asarray(value)[None, None, :] * a[..., None]


def tint(lum, warm=0.04, cool=0.04, n=None):
    """Luminance -> RGB with slow hue drift so it doesn't look like flat grey."""
    size = lum.shape[0]
    h = fnoise(size, 40) - 0.5
    r = lum * (1 + warm * h * 2)
    g = lum
    b = lum * (1 - cool * h * 2)
    return np.clip(np.stack([r, g, b], -1), 0, 1)


def save(name, rgb, alpha=None):
    img = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
    if alpha is not None:
        a = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
        img = np.concatenate([img, a[..., None]], -1)
        Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"))
    else:
        Image.fromarray(img, "RGB").save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def wrap_voronoi(n, count, jitter=1.0):
    """Tileable voronoi: returns (F1, F2, cell id) arrays."""
    pts = rng.uniform(0, n, (count, 2))
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    f1 = np.full((n, n), 1e9, np.float32)
    f2 = np.full((n, n), 1e9, np.float32)
    cid = np.zeros((n, n), np.int32)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(xs - px)
        dx = np.minimum(dx, n - dx)
        dy = np.abs(ys - py)
        dy = np.minimum(dy, n - dy)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < f1
        f2 = np.where(closer, f1, np.minimum(f2, d))
        cid = np.where(closer, i, cid)
        f1 = np.where(closer, d, f1)
    return f1, f2, cid, pts


# ---------------------------------------------------------------- general paint
def paint(n=512):
    lum = 0.82 + (fnoise(n, 60) - 0.5) * 0.25 + (fnoise(n, 12) - 0.5) * 0.08
    for _ in range(1800):
        x, y = rng.uniform(0, n, 2)
        v = lum[int(y) % n, int(x) % n] * rng.uniform(0.86, 1.12)
        stroke(lum, x, y, rng.uniform(10, 30), rng.uniform(4, 9), rng.uniform(0, math.pi), v, 2.0)
    lum = lum * 0.6 + (lum * 0.4) * (0.9 + 0.2 * fnoise(n, 6))
    save("paint", tint(lum))


# ---------------------------------------------------------------- ground (grass / earth)
def ground(n=512):
    lum = 0.78 + (fnoise(n, 80) - 0.5) * 0.5 + (fnoise(n, 20) - 0.5) * 0.15
    # tufts: clusters of short strokes fanning out
    for _ in range(1300):
        cx, cy = rng.uniform(0, n, 2)
        base = lum[int(cy) % n, int(cx) % n] * rng.uniform(0.85, 1.12)
        for k in range(rng.integers(3, 7)):
            a = -math.pi / 2 + rng.uniform(-0.9, 0.9)
            ln = rng.uniform(8, 18)
            stroke(lum, cx + math.cos(a) * ln * 0.6, cy + math.sin(a) * ln * 0.6, ln, rng.uniform(2.0, 3.5), a,
                   base * rng.uniform(0.82, 1.2), 1.6)
    # darker soil patches
    soil = fnoise(n, 50)
    lum = np.where(soil > 0.72, lum * (0.78 + (1 - soil) * 0.4), lum)
    for _ in range(500):  # pebbles / specks
        stroke(lum, rng.uniform(0, n), rng.uniform(0, n), rng.uniform(1.5, 3), rng.uniform(1.2, 2.5),
               rng.uniform(0, math.pi), rng.uniform(0.55, 1.15), 1.0)
    rgb = tint(lum, 0.08, 0.06)
    save("ground", rgb)


# ---------------------------------------------------------------- rock
def rock(n=512):
    f1, f2, cid, pts = wrap_voronoi(n, 26)
    ids = rng.uniform(0.7, 1.05, len(pts))
    lum = ids[cid]
    ys, xs = np.mgrid[0:n, 0:n]
    # painted light: lighter toward the top of each facet
    dy = ys - pts[cid][:, :, 1] if False else (ys - pts[cid, 1])
    dy = (dy + n / 2) % n - n / 2
    lum = lum * (1.0 - np.clip(dy / 70.0, -0.6, 0.6) * 0.25)
    edge = f2 - f1
    lum = np.where(edge < 2.2, lum * 0.45, lum)                      # dark cracks
    lum = np.where((edge >= 2.2) & (edge < 6) & (dy < 0), lum * 1.22, lum)  # lit rims
    lum = lum * (0.85 + 0.3 * fnoise(n, 18)) * (0.92 + 0.16 * fnoise(n, 4))
    for _ in range(500):
        x, y = rng.uniform(0, n, 2)
        stroke(lum, x, y, rng.uniform(8, 20), rng.uniform(3, 7), rng.uniform(0, math.pi),
               lum[int(y) % n, int(x) % n] * rng.uniform(0.9, 1.08), 2.0)
    save("rock", tint(np.clip(lum, 0, 1.2) / 1.1, 0.03, 0.05))


# ---------------------------------------------------------------- bark
def bark(n=512):
    lum = 0.75 + (fnoise(n, 40) - 0.5) * 0.2
    for _ in range(900):
        x = rng.uniform(0, n)
        y = rng.uniform(0, n)
        stroke(lum, x, y, rng.uniform(25, 70), rng.uniform(2.5, 6), math.pi / 2 + rng.uniform(-0.12, 0.12),
               rng.uniform(0.45, 1.05), 1.3)
    # deep vertical furrows
    for _ in range(40):
        x = rng.uniform(0, n)
        for y in range(0, n, 12):
            stroke(lum, x + math.sin(y * 0.05) * 6, y, 14, 2.0, math.pi / 2, 0.3, 1.0)
            x += rng.uniform(-1.5, 1.5)
    save("bark", tint(lum, 0.06, 0.02))


# ---------------------------------------------------------------- planks
def planks(n=512):
    lum = np.zeros((n, n))
    rows = 4
    h = n // rows
    for r in range(rows):
        base = rng.uniform(0.72, 0.95)
        grain = fnoise(n, 6)
        lum[r * h:(r + 1) * h] = base * (0.88 + 0.2 * np.roll(grain, rng.integers(0, n), 1)[r * h:(r + 1) * h])
        # long grain strokes
        for _ in range(120):
            stroke(lum, rng.uniform(0, n), rng.uniform(r * h + 4, (r + 1) * h - 4), rng.uniform(30, 90), rng.uniform(1, 2),
                   rng.uniform(-0.03, 0.03), base * rng.uniform(0.7, 1.12), 1.0)
        lum[r * h:r * h + 3] *= 0.35          # gaps
        lum[r * h + 3:r * h + 6] *= 1.15      # lit edge
        # knots and butt joints
        jx = rng.integers(0, n)
        lum[r * h:(r + 1) * h, jx:jx + 3] *= 0.4
        for _ in range(2):
            stroke(lum, rng.uniform(0, n), rng.uniform(r * h + 10, (r + 1) * h - 10), 7, 4, 0, 0.45, 1.0)
    save("planks", tint(np.clip(lum, 0, 1), 0.08, 0.03))


# ---------------------------------------------------------------- flagstones
def flagstone(n=512):
    f1, f2, cid, pts = wrap_voronoi(n, 18)
    ids = rng.uniform(0.72, 1.0, len(pts))
    lum = ids[cid] * (0.88 + 0.22 * fnoise(n, 16))
    edge = f2 - f1
    lum = np.where(edge < 5, lum * (0.3 + edge / 5 * 0.5), lum)  # mortar
    lum = np.where((edge >= 5) & (edge < 9), lum * 1.12, lum)     # bevelled rims
    for _ in range(400):
        x, y = rng.uniform(0, n, 2)
        stroke(lum, x, y, rng.uniform(8, 20), rng.uniform(3, 7), rng.uniform(0, math.pi),
               lum[int(y) % n, int(x) % n] * rng.uniform(0.9, 1.08), 2.0)
    save("flagstone", tint(np.clip(lum, 0, 1), 0.03, 0.05))


# ---------------------------------------------------------------- foliage (opaque canopy / needles)
def foliage(n=512):
    lum = 0.6 + (fnoise(n, 30) - 0.5) * 0.3
    for _ in range(4200):
        a = rng.uniform(0, math.pi)
        stroke(lum, rng.uniform(0, n), rng.uniform(0, n), rng.uniform(5, 10), rng.uniform(2.5, 4), a,
               rng.uniform(0.5, 1.05), 1.4)
    save("foliage", tint(lum, 0.1, 0.04))


# ---------------------------------------------------------------- leaf card (RGBA)
def leaves(n=256):
    rgb = np.zeros((n, n, 3))
    alpha = np.zeros((n, n))
    ys, xs = np.mgrid[0:n, 0:n]
    c = n / 2
    for k in range(340):
        # leaves clustered in a soft blob, bigger and lighter toward the top
        r = c * 0.82 * math.sqrt(rng.uniform(0, 1))
        a = rng.uniform(0, 2 * math.pi)
        x = c + math.cos(a) * r
        y = c + math.sin(a) * r * 0.9
        top = 1.0 - y / n
        ang = rng.uniform(0, math.pi)
        ln = rng.uniform(9, 15)
        wd = ln * rng.uniform(0.38, 0.5)
        v = rng.uniform(0.4, 0.72) + top * 0.3 + (1 - r / (c * 0.82)) * -0.1
        cc, ss = math.cos(ang), math.sin(ang)
        u = ((xs - x) * cc + (ys - y) * ss) / ln
        w = (-(xs - x) * ss + (ys - y) * cc) / wd
        # pointed leaf: width shrinks toward both tips
        inside = (w * w) < np.clip(1 - u * u, 0, 1) ** 1.6
        inside &= np.abs(u) < 1
        shade = v * (0.85 + 0.25 * (w * 0.5 + 0.5))  # each leaf lit on one side
        rgb[inside] = np.stack([shade * 0.95, shade, shade * 0.9], -1)[inside]
        alpha[inside] = 1.0
        vein = inside & (np.abs(w) < 0.12)
        rgb[vein] *= 0.8
    save("leaves", rgb, alpha)


paint()
ground()
rock()
bark()
planks()
flagstone()
foliage()
leaves()
