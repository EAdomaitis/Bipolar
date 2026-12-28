"""Draws the magma: a hot floor of cracked crust, a molten lake, and bubbles. Every row is a loop of frames.

Run from the project folder: python3 tools/build_magma.py
"""
import numpy as np
from PIL import Image

W, FRAMES = 96, 12
COLORS = np.array([(28, 9, 10), (58, 16, 14), (104, 26, 14), (166, 42, 14), (224, 78, 18), (255, 132, 34), (255, 190, 66), (255, 238, 158)], float)
rng = np.random.default_rng(4)


def waves(x, y, t, seed, count=7):
    """Smooth noise that repeats across the tile and over the loop."""
    r = np.random.default_rng(seed)
    total = np.zeros(np.broadcast(x, y).shape)
    for _ in range(count):
        across, turns = r.integers(1, 5), r.integers(-2, 3)
        total += np.sin(2 * np.pi * (across * x / W + turns * t) + r.uniform(-0.28, 0.28) * y + r.uniform(0, 6.3)) / count ** 0.5
    return total


def cells(x, y, height, count):
    """Distance to the nearest crack between plates of crust."""
    px, py = rng.uniform(0, W, count), rng.uniform(4, height + 4, count)
    dx = np.abs(x[..., None] - px)
    d = np.sort(np.hypot(np.minimum(dx, W - dx), (y[..., None] - py) * 1.5), axis=-1)
    return d[..., 1] - d[..., 0]


def paint(heat, seen):
    art = np.zeros(heat.shape + (4,), np.uint8)
    art[..., :3] = COLORS[np.clip(np.round(heat), 0, 7).astype(int)]
    art[..., 3] = seen * 255
    return Image.fromarray(art)


def sheet(height, molten):
    y, x = np.mgrid[0:height, 0:W].astype(float)
    crack = cells(x, y, height, 9 if molten else 13)
    out = Image.new("RGBA", (W * FRAMES, height))
    for i in range(FRAMES):
        t = i / FRAMES
        flow = waves(x + 2 * waves(x, y, t, 3), y, t, 5)
        top = 3 + np.round(1.6 * waves(x, 0 * y, t, 8, 4))
        if molten:  # A bright skin, islands of crust drifting under it, darker the deeper it gets.
            heat = 5.0 + flow * 1.0 - np.clip((y - 8) / height, 0, 1) * 4.6 - (crack > 5.5) * 1.6
        else:  # Plates of black crust with fire showing through the cracks.
            glow = np.clip(3.0 - crack, 0, 3) / 3
            heat = 0.5 + (crack < 5) * 0.8 + glow * (5.4 + flow * 1.3) + np.clip(flow - 0.9, 0, 1) * 2.0 - np.clip((y - height * 0.6) / height, 0, 1) * 5 * glow
        heat = np.where(y < top + 5, np.maximum(heat, 5.2 + flow * 0.6), heat)
        heat = np.where(y < top + 2, 7, heat)
        out.paste(paint(heat, y >= top), (i * W, 0))
    return out


LAVA = np.array([(26, 6, 14), (48, 10, 18), (80, 16, 20), (118, 24, 18), (158, 36, 16), (198, 56, 16), (230, 84, 20), (248, 120, 32), (255, 160, 56), (255, 200, 98), (255, 234, 160)], float)


def lake(height):
    """Molten rock: thin bright rivers winding between dark skins that drift and tear, under a rolling bright edge."""
    y, x = np.mgrid[0:height, 0:W].astype(float)
    down = y * (56 / height)
    out = Image.new("RGBA", (W * FRAMES, height))
    for i in range(FRAMES):
        t = i / FRAMES
        bent = x + 5 * waves(x, down * 1.4, t, 21, 5)
        rivers = 1 - np.abs(waves(bent, down * 2.2, t, 22, 6)) * 1.5
        fine = 1 - np.abs(waves(bent + 11, down * 3.4, t, 23, 8)) * 1.7
        deep = np.clip(down / 56, 0, 1)
        heat = 3.6 + np.clip(rivers, 0, 1) ** 2 * 4.6 + np.clip(fine, 0, 1) ** 3 * 1.8 - deep * 4.2
        top = 2 + np.round(1.5 * waves(x, 0 * y, t, 24, 4))
        skin = waves(bent * 1.0, 0 * y, t, 25, 4) > 0.75
        # The edge: one bright line, a hot band under it, and plates of cooled rock riding on it.
        under = y - top
        heat = np.where(under < 5, np.maximum(heat, 7.6 - under * 0.6), heat)
        heat = np.where(skin & (under >= 1) & (under < 4), 1.6, heat)
        heat = np.where(under < 1, np.where(skin, 6.4, 10), heat)
        art = np.zeros(heat.shape + (4,), np.uint8)
        # A checker between two colors keeps the steps soft.
        art[..., :3] = LAVA[np.clip(np.floor(heat + 0.25 + 0.5 * ((x + y) % 2)), 0, 10).astype(int)]
        art[..., 3] = (y >= top) * 255
        out.paste(Image.fromarray(art), (i * W, 0))
    return out


def bubbles(size=16, count=8):
    """One bubble swells, shines and bursts."""
    out = Image.new("RGBA", (size * count, size))
    y, x = np.mgrid[0:size, 0:size].astype(float)
    for i in range(count):
        part = i / (count - 1)
        if part < 0.7:
            r = 1.5 + part * 7.5
            d = np.hypot(x - 7.5, y - (size - 1))
            heat = np.where(d > r - 1.6, 7, 5 - (y - size + r) * 0.1)
            shine = np.hypot(x - 7.5 + r * 0.35, y - (size - 1) + r * 0.5) < r * 0.24
            art = paint(np.where(shine, 7, heat), d <= r)
        else:
            r = 4 + (part - 0.7) * 16
            seen = np.zeros((size, size))
            for angle in np.linspace(0.25, np.pi - 0.25, 6):
                a, b = int(round(7.5 + np.cos(angle) * r)), int(round(size - 2 - np.sin(angle) * r))
                if 0 <= a < size - 1 and 0 <= b < size - 1:
                    seen[b:b + 2, a:a + 2] = 1
            art = paint(np.full((size, size), 6.4 - part), seen > 0)
        out.paste(art, (i * size, 0))
    return out


sheet(28, False).save("art/sprites/magma_floor.png")
lake(56).save("art/sprites/magma_lake.png")
lake(18).save("art/sprites/magma_pool.png")  # For shallow pits: the same colors in less depth.
bubbles().save("art/sprites/magma_bubble.png")
