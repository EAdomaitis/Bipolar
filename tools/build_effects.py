#!/usr/bin/env python3
"""Makes the soft flame puffs, the snowflakes and the drone. Needs Pillow.

Run from the project folder: python3 tools/build_effects.py
"""
import math
import random

from PIL import Image, ImageDraw, ImageFilter

from build_sprites import cut_out, shrink

FLAKE = 48
FLAKES = 12
PUFF = 64
PUFFS = 8


def snowflake(rng):
    """Six matching arms with random branches, so every design is different."""
    big = FLAKE * 8
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)
    middle, reach = big / 2, big * 0.46
    wide = big * 0.032
    branches = [(rng.uniform(0.28, 0.9), rng.uniform(0.14, 0.36), rng.choice((45, 60, 60, 75))) for _ in range(rng.randint(2, 4))]
    ring = rng.choice((0.0, 0.0, 0.16, 0.24, 0.34))
    tip = rng.choice(("plain", "dot", "fork", "gem"))
    core = rng.choice(("open", "star", "plate"))

    def at(angle, far, turn=0.0, out=0.0):
        x, y = far * math.cos(angle), far * math.sin(angle)
        return (middle + reach * (x + out * math.cos(angle + turn)), middle + reach * (y + out * math.sin(angle + turn)))

    def line(a, b, w):
        draw.line([a, b], fill=255, width=round(w))
        for x, y in (a, b):
            draw.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=255)

    for arm in range(6):
        angle = math.tau * arm / 6 - math.pi / 2
        line(at(angle, 0), at(angle, 0.93), wide * 1.25)
        for far, size, turn in branches:
            size = min(size, 1.0 - far + 0.12)
            for side in (-1, 1):
                line(at(angle, far), at(angle, far, side * math.radians(turn), size), wide)
        if tip == "dot":
            x, y = at(angle, 0.93)
            r = wide * 1.5
            draw.ellipse([x - r, y - r, x + r, y + r], fill=255)
        elif tip == "fork":
            for side in (-1, 1):
                line(at(angle, 0.82), at(angle, 0.82, side * 0.7, 0.2), wide)
        elif tip == "gem":
            draw.polygon([at(angle, 0.74), at(angle, 0.86, 1.57, 0.07), at(angle, 1.0), at(angle, 0.86, -1.57, 0.07)], fill=255)
        if ring:
            line(at(angle, ring), at(angle + math.tau / 6, ring), wide)
    if core == "plate":
        draw.polygon([at(math.tau * i / 6 - math.pi / 2, 0.17) for i in range(6)], fill=255)
    elif core == "star":
        draw.polygon([at(math.tau * i / 12 - math.pi / 2, 0.24 if i % 2 else 0.1) for i in range(12)], fill=255)
    return image.resize((FLAKE, FLAKE), Image.LANCZOS)


def puff(rng):
    """A soft lick of flame, brightest low in the middle and ragged above. No outline anywhere."""
    noise = [Image.new("L", (n, n)) for n in (5, 9, 17)]
    for image in noise:
        image.putdata([rng.randrange(256) for _ in range(image.width ** 2)])
    layers = [n.resize((PUFF, PUFF), Image.BICUBIC).load() for n in noise]
    image = Image.new("L", (PUFF, PUFF))
    out = image.load()
    for y in range(PUFF):
        for x in range(PUFF):
            u, v = (x + 0.5) / PUFF * 2 - 1, (y + 0.5) / PUFF * 2 - 1
            n = (layers[0][x, y] * 0.5 + layers[1][x, y] * 0.32 + layers[2][x, y] * 0.18) / 255
            u += (layers[0][y, x] / 255 - 0.5) * 0.5 * (1 - v) * 0.6
            pinch = 0.62 + 0.38 * v  # narrower toward the top
            far = math.hypot(u / max(pinch, 0.12), (v - 0.25) / (0.75 if v > 0.25 else 1.2))
            heat = max(0.0, 1 - far) ** 0.8 * (0.45 + n * 0.95)
            edge = max(0.0, 1 - max(abs((x + 0.5) / PUFF * 2 - 1), abs(v))) * 5
            out[x, y] = round(255 * min(1.0, heat * min(edge, 1.0)))
    return image.filter(ImageFilter.GaussianBlur(0.8))


def white(mask):
    image = Image.new("RGBA", mask.size, (255, 255, 255, 0))
    image.putalpha(mask)
    return image


def main():
    rng = random.Random(12)
    flakes = Image.new("RGBA", (FLAKE * FLAKES, FLAKE))
    for i in range(FLAKES):
        flakes.paste(white(snowflake(rng)), (i * FLAKE, 0))
    flakes.save("art/sprites/snowflakes.png")
    puffs = Image.new("RGBA", (PUFF * PUFFS, PUFF))
    for i in range(PUFFS):
        puffs.paste(white(puff(rng)), (i * PUFF, 0))
    puffs.save("art/sprites/flame_puffs.png")
    # Design D, chosen by SpankyMcCracken. It faces left, with the heat vent in front.
    # The drone: hover 2, warming 2, firing 2, damaged, dead. Its middle is the middle of each 112 x 96 cell.
    art = cut_out("art/source/drone_flame_v01.png")
    sheet = Image.new("RGBA", (112 * 8, 96))
    scale = 92 / 326
    for i in range(8):
        left, top = i % 4 * 384, (248, 760)[i // 4] - 170
        cell = shrink(art.crop((left, top, left + 384, top + 340)), scale)
        sheet.alpha_composite(cell, (i * 112 + 56 - round(196 * scale), 0))
    sheet.save("art/sprites/drone.png")


if __name__ == "__main__":
    main()
