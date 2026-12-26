#!/usr/bin/env python3
"""Bakes the biome tilesets in Ressources/Biomes (needs numpy + Pillow).

Per biome:
  <biome>_floor.png  256x256 seamless flagstones (8x8 tiles)
  <biome>_wall.png   512x512, one 32px tile per 8-bit "neighbour is floor" mask
  *_n.png            matching normal maps for the 2D lights
Shared:
  shade.png          floor contact shadows (4-bit mask: N, W, E, NW)
  edge.png           wall fading into the abyss (4-bit mask: N, E, S, W)
"""
import os
import numpy as np
from PIL import Image

T = 32
OUT = os.path.join(os.path.dirname(__file__), "..", "Ressources", "Biomes")
BIOMES = {  # floor, wall top, wall face, accent (moss / algae / ember)
    "dungeon": ((86, 66, 92), (150, 112, 104), (118, 84, 92), (92, 112, 70)),
    "crypt": ((58, 88, 98), (112, 150, 146), (78, 112, 122), (70, 160, 120)),
    "forge": ((88, 64, 64), (140, 98, 88), (112, 66, 62), (255, 120, 30)),
}
N, NE, E, SE, S, SW, W, NW = (1 << i for i in range(8))


def ramp(base, level):
    """Quantised shade of a base colour with hue shift: cold shadows, warm highlights."""
    level = np.clip(np.round(level * 7) / 7, 0.0, 1.9)[..., None]
    shift = (level - 1.0) * np.array([14, 2, -12])
    return np.clip(np.array(base) * level + shift, 0, 255)


def normal_map(h, strength=2.0, wrap=False):
    if wrap:
        dx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
        dy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    else:
        p = np.pad(h, 1, mode="edge")
        dx = p[1:-1, 2:] - p[1:-1, :-2]
        dy = p[2:, 1:-1] - p[:-2, 1:-1]
    n = np.dstack([-dx * strength, dy * strength, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def crack(rng, level, height, length):
    y, x = rng.integers(0, level.shape[0]), rng.integers(0, level.shape[1])
    d = rng.uniform(0, 2 * np.pi)
    pts = []
    for _ in range(length):
        yy, xx = int(y) % level.shape[0], int(x) % level.shape[1]
        pts.append((yy, xx))
        d += rng.normal(0, 0.5)
        y, x = y + np.sin(d), x + np.cos(d)
    for yy, xx in pts:
        level[yy, xx] = 0.55
        height[yy, xx] = 0.0
    return pts


def floor(name, rng):
    size, (base, _, _, accent) = 256, BIOMES[name]
    level, height = np.ones((size, size)), np.ones((size, size))
    rows = [32, 28, 36, 32, 24, 40, 32, 32]
    y = 0
    for rh in rows:
        x, off, left = 0, int(rng.integers(0, 40)), size
        while left > 0:
            w = min(left, int(rng.integers(26, 58)))
            if left - w < 20:
                w = left
            ys, xs = slice(y, y + rh), (np.arange(x, x + w) + off) % size
            level[ys, xs] = 1.0 + rng.uniform(-0.12, 0.10)
            level[y + 1, xs] += 0.14
            level[ys, xs[1]] += 0.08
            level[y + rh - 2, xs] -= 0.12
            level[y + rh - 1, xs] = 0.52
            level[ys, xs[-1]] = 0.52
            height[y + rh - 1, xs] = 0
            height[ys, xs[-1]] = 0
            x, left = x + w, left - w
        y += rh
    grain = rng.random((size // 2, size // 2)).repeat(2, 0).repeat(2, 1)
    level += np.where(grain > 0.93, -0.13, 0) + np.where(grain < 0.05, 0.1, 0)
    cracks = [crack(rng, level, height, int(rng.integers(14, 34))) for _ in range(9)]
    img = ramp(base, level)
    if name == "forge":  # two of the cracks still glow
        for pts in cracks[:3]:
            for yy, xx in pts:
                img[yy, xx] = accent
    else:
        for _ in range(26):  # moss grows in the joints
            jy, jx = np.argwhere(height == 0)[rng.integers(0, int((height == 0).sum()))]
            for _ in range(12):
                a, b = (jy + rng.integers(-2, 3)) % size, (jx + rng.integers(-3, 4)) % size
                img[a, b] = ramp(accent, np.array([rng.uniform(0.6, 0.95)]))[0]
    return img, normal_map(height, 1.1, True)


def wall(name, rng):
    _, top, face, accent = BIOMES[name]
    # shared textures so that neighbouring tiles line up
    tl, th = np.ones((T, T)), np.ones((T, T)) * 2.0
    for (y0, x0, h, w) in [(0, 0, 16, 18), (0, 18, 16, 14), (16, 0, 16, 10), (16, 10, 16, 22)]:
        tl[y0:y0 + h, x0:x0 + w] = 0.80 + rng.uniform(-0.06, 0.06)
        tl[y0, x0:x0 + w] += 0.10
        tl[y0 + h - 1, x0:x0 + w] = 0.58
        tl[y0:y0 + h, x0 + w - 1] = 0.58
        th[y0 + h - 1, x0:x0 + w] = 1.6
        th[y0:y0 + h, x0 + w - 1] = 1.6
    fl, fh = np.ones((T, T)) * 0.4, np.zeros((T, T))
    for r, y0 in enumerate((10, 17, 24)):
        for x0 in range(-16, T + 16, 16):
            bx = np.arange(x0 + (r % 2) * 8, x0 + (r % 2) * 8 + 15)
            bx = bx[(bx >= 0) & (bx < T)]
            if not len(bx):
                continue
            tone = 1.02 - r * 0.12 + ((x0 // 16 * 7 + r * 5) % 4) * 0.035
            fl[y0:y0 + 6, bx] = tone
            fl[y0, bx] = tone + 0.18
            fl[y0 + 5, bx] = tone - 0.16
            fh[y0:y0 + 6, bx] = 1.0
    sheet, norm = np.zeros((512, 512, 4)), np.zeros((512, 512, 3), np.uint8)
    for m in range(256):
        lv, h, base = tl.copy(), th.copy(), np.zeros((T, T), int)
        south = bool(m & S)
        end = 10 if south else T
        if south:
            lv[10:], h[10:], base[10:] = fl[10:], fh[10:], 1
            lv[7:9], lv[9], h[9] = 1.35, 0.3, 1.0
            lv[31], h[31] = 0.25, 0
        if m & N:
            lv[0], lv[1:3], h[0] = 0.28, 1.3, 1.0
        if m & W:
            lv[:, 0], lv[1:end, 1:3], h[:, 0] = 0.28, 1.3, 1.0
        if m & E:
            lv[:, 31], lv[1:end, 29:31], h[:, 31] = 0.28, 1.15, 1.0
        for bit, ya, xa, a, b in ((NW, 0, 0, N, W), (NE, 0, 31, N, E), (SW, 31, 0, S, W), (SE, 31, 31, S, E)):
            if m & bit and not m & a and not m & b:
                ys = slice(0, 3) if ya == 0 else slice(29, 32)
                xs = slice(0, 3) if xa == 0 else slice(29, 32)
                lv[ys, xs] = 1.3
                lv[ya, xa] = 0.28
        rgb = np.where(base[..., None] == 1, ramp(face, lv), ramp(top, lv))
        if south:  # accents hanging from the ledge
            r2 = np.random.default_rng(m)
            for _ in range(2):
                x, l = int(r2.integers(2, 29)), int(r2.integers(2, 7))
                if name == "forge":
                    rgb[30, x:x + 2] = accent
                else:
                    rgb[9:9 + l, x:x + 2] = ramp(accent, np.array([0.75]))[0]
        yy, xx = (m // 16) * T, (m % 16) * T
        sheet[yy:yy + T, xx:xx + T, :3], sheet[yy:yy + T, xx:xx + T, 3] = rgb, 255
        norm[yy:yy + T, xx:xx + T] = normal_map(h, 1.3)
    return sheet, norm


def overlays():
    shade, edge = np.zeros((T, 512, 4)), np.zeros((T, 512, 4))
    d = np.arange(T, dtype=float)
    fall = lambda reach, a: np.clip(1 - d / reach, 0, 1) * a
    for m in range(16):
        a = np.zeros((T, T))
        if m & 1:
            a = np.maximum(a, fall(18, 0.62)[:, None])
        if m & 2:
            a = np.maximum(a, fall(8, 0.42)[None, :])
        if m & 4:
            a = np.maximum(a, fall(8, 0.42)[None, ::-1])
        if m & 8 and not m & 3:
            a = np.maximum(a, np.minimum(fall(18, 0.62)[:, None], fall(8, 0.6)[None, :]))
        shade[:, m * T:m * T + T, 3] = np.round(a * 8) / 8 * 255
        e = np.zeros((T, T))
        f = np.clip(1.15 - d / 22, 0, 1)
        if m & 1:
            e = np.maximum(e, f[:, None])
        if m & 2:
            e = np.maximum(e, f[None, ::-1])
        if m & 4:
            e = np.maximum(e, f[::-1, None])
        if m & 8:
            e = np.maximum(e, f[None, :])
        bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
        bayer = np.tile(bayer.repeat(2, 0).repeat(2, 1), (4, 4))
        edge[:, m * T:m * T + T, 3] = np.floor(e * 5 + bayer * 0.99) / 5 * 255
    return shade, edge


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i, b in enumerate(BIOMES):
        rng = np.random.default_rng(40 + i)
        for kind, fn in (("floor", floor), ("wall", wall)):
            img, nrm = fn(b, rng)
            save(img, f"{b}_{kind}.png")
            save(nrm, f"{b}_{kind}_n.png")
    s, e = overlays()
    save(s, "shade.png")
    save(e, "edge.png")
