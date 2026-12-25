#!/usr/bin/env python3
"""Draws the ice pillars the Minotaur's blizzards leave behind: art/sprites/ice_ledges.png.

One picture for each place in minotaur.gd (LOW_ICE and HIGH_ICE), two picture pixels to a game pixel, each in a cell
CELL big with its standing surface at TOP and its middle at the cell's middle. Run it again after changing a size.
"""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw

SIZES = [(58, 42), (54, 84), (54, 122), (60, 64), (56, 122)]
CELL, TOP = (184, 284), 24
# From light to dark, the same blues as the ice walls.
TONES = [(236, 250, 255), (178, 226, 255), (112, 186, 246), (66, 134, 222), (40, 90, 184), (27, 58, 134), (17, 34, 88)]
INK = (9, 14, 44)
OUT = Path(__file__).resolve().parent.parent / "art/sprites/ice_ledges.png"


def tone(value, x, y):
    """A flat tone from 0 (light) to 6 (dark), stepping along a slant so it never makes a level band."""
    return TONES[max(0, min(6, int(math.floor(value + 0.35 * math.sin((x * 0.9 + y) * 0.11) + 0.5))))]


def prism(pic, x0, x1, top, bottom, lean, dark, rng, tip=0):
    """One crystal: a light side, a front and a shaded side, with chiselled breaks across it. `tip` makes a point."""
    wide = x1 - x0
    a, b = rng.uniform(0.22, 0.34), rng.uniform(0.62, 0.76)
    peak = rng.uniform(0.35, 0.6)
    breaks = sorted(rng.uniform(0.15, 0.95) for _ in range(max(1, (bottom - top) // 60)))
    for y in range(top, bottom):
        down = (y - top) / max(1, bottom - top)
        slide = lean * (1.0 - down)
        for x in range(x0, x1):
            u = (x - x0 + 0.5) / wide
            if tip and y - top < tip * abs(u - peak) / max(peak, 1 - peak):
                continue
            value = dark + down * 1.7 + (0.2 if u < a else 1.35 if u < b else 2.7)
            if tip and y - top < tip * (0.35 + abs(u - peak)) and u < peak:
                value -= 1.0
            for at in breaks:
                # A slanting break: lit along its edge, darker just under it.
                d = y - (top + at * (bottom - top) + (u - 0.5) * wide * 0.7)
                if 0 <= d < 2:
                    value -= 1.4
                elif 2 <= d < 9:
                    value += 0.5
            if x == x0 + int(a * wide) or x == x0 + int(b * wide):
                value -= 0.9
            px = int(round(x + slide))
            if 0 <= px < pic.width and 0 <= y < pic.height:
                pic.putpixel((px, y), tone(value, px, y) + (255,))
    for y in range(top, bottom):
        slide = lean * (1.0 - (y - top) / max(1, bottom - top))
        for x in (x0 - 1, x1):
            px = int(round(x + slide))
            if y - top >= tip * 0.9 and 0 <= px < pic.width and pic.getpixel((px, y))[3] and dark < 1.5 and 0 < px < pic.width - 1:
                pic.putpixel((px, y), TONES[5] + (255,))


def pillar(size, seed):
    rng = random.Random(seed)
    pic = Image.new("RGBA", CELL, (0, 0, 0, 0))
    wide, tall = size[0] * 2, size[1] * 2
    left, right = CELL[0] // 2 - wide // 2, CELL[0] // 2 + wide // 2
    floor = TOP + tall
    # Shards behind it, leaning out.
    for side in (-1, 1):
        for k in range(2 if tall > 100 else 1):
            w = rng.randint(17, 24)
            high = int(tall * rng.uniform(0.38, 0.62) * (1 - k * 0.35))
            x = (left + 2 + k * 5 - w // 2) if side < 0 else (right - 2 - k * 5 - w // 2)
            prism(pic, x, x + w, floor - high, floor, side * rng.uniform(9, 17), 2.0 - k * 0.5, rng, tip=20)
    # The pillar: crystals side by side, bound under one cap.
    cuts = [left + 5]
    while right - 5 - cuts[-1] > 46:
        cuts.append(cuts[-1] + rng.randint(24, 38))
    cuts.append(right - 5)
    order = list(range(len(cuts) - 1))
    rng.shuffle(order)
    for i in order:
        prism(pic, cuts[i], cuts[i + 1], TOP + 6, floor, 0, rng.choice([0.4, 0.8, 1.2]), rng)
    # Pointed crystals grown up against its front, the tallest first.
    count = 5 if tall > 200 else 4 if tall > 110 else 2
    for k in range(count):
        w = rng.randint(20, 30)
        high = int((tall - 34) * (0.86 - 0.62 * k / max(1, count - 1)) * rng.uniform(0.9, 1.05))
        spot = left + 8 + (wide - 16 - w) * ((k * 2 + seed) % count) / max(1, count - 1)
        prism(pic, int(spot), int(spot) + w, floor - high, floor, rng.uniform(-5, 5), [0.1, 0.9, 0.5][k % 3], rng, tip=18)
    draw = ImageDraw.Draw(pic)
    # Air and light caught inside.
    for _ in range(tall // 14):
        x, y = rng.randint(left + 12, right - 12), rng.randint(TOP + 40, max(TOP + 41, floor - 14))
        long = rng.randint(3, 8)
        draw.line([(x, y), (x + long // 2, y - long)], fill=TONES[rng.choice([0, 1])] + (255,))
    # Snow and small crystals round its foot.
    for x, h, w, lean in [(left - 9, 26, 13, -6), (left + 7, 34, 15, -3), (right - 21, 30, 14, 3), (right - 5, 22, 13, 6), (left + wide // 2 - 13, 20, 12, -2), (left + wide // 2 + 3, 27, 14, 2)]:
        h = int(h * rng.uniform(0.8, 1.2))
        if tall > 100 or h < 30:
            prism(pic, x, x + w, floor - h, floor, lean, 0.2, rng, tip=11)
    for x in range(left - 16, right + 16):
        u = (x - left + 16) / (wide + 32)
        high = int(3 + 5 * math.sin(math.pi * u) + 2.2 * math.sin(x * 0.35 + seed) + 1.5 * math.sin(x * 0.13))
        for k in range(max(1, high)):
            pic.putpixel((x, floor - 1 - k), TONES[0 if k >= high - 2 else 1] + (255,))
    # The cap he stands on: packed snow over a lip of ice, with icicles.
    a, b = left - 3, right + 3
    for x in range(a, b):
        edge = min(x - a, b - 1 - x)
        lip = 11 + int(2.4 * math.sin(x * 0.22 + seed) + 1.8 * math.sin(x * 0.51 + seed * 2))
        for y in range(TOP + (2 if edge == 0 else 1 if edge == 1 else 0), TOP + lip + 5):
            d = y - TOP
            shade = 0 if d < lip - 5 else 1 if d < lip - 2 else 2 if d < lip else 4
            pic.putpixel((x, y), TONES[shade] + (255,))
    x = a + rng.randint(3, 8)
    while x < b - 9:
        w, long = rng.randint(5, 9), rng.choice([8, 12, 17, 25, 33] if tall > 100 else [6, 9, 13])
        for k in range(long):
            half = w * 0.5 * (1 - k / long) ** 0.8
            for px in range(int(x + w / 2 - half), int(x + w / 2 + half) + 1):
                pic.putpixel((px, TOP + 12 + k), TONES[0 if px < x + w * 0.42 else 1 if px < x + w * 0.66 else 3] + (255,))
        x += w + rng.randint(2, 13)
    # One dark line around it all.
    solid = pic.getchannel("A")
    out = pic.copy()
    for y in range(CELL[1]):
        for x in range(CELL[0]):
            if solid.getpixel((x, y)) == 0 and any(0 <= x + i < CELL[0] and 0 <= y + j < CELL[1] and solid.getpixel((x + i, y + j)) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2))):
                out.putpixel((x, y), INK + (255,))
    out.paste((0, 0, 0, 0), (0, floor, CELL[0], CELL[1]))
    return out


sheet = Image.new("RGBA", (CELL[0] * len(SIZES), CELL[1]), (0, 0, 0, 0))
for i, size in enumerate(SIZES):
    sheet.paste(pillar(size, 11 + i * 7), (CELL[0] * i, 0))
sheet.save(OUT, optimize=True)
print(OUT.name, sheet.size, OUT.stat().st_size // 1024, "KB")
