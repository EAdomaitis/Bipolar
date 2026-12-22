#!/usr/bin/env python3
"""Makes the Ice and Fire versions of Kelvin and the other temperature art. Needs Pillow.

Kelvin's Ice and Fire sheets are recolored from his approved Flow State sheets, so his shape,
size and animation always match. Run after build_sprites.py, from the project folder:
python3 tools/build_states.py
"""
import colorsys
import math
import random

from PIL import Image, ImageDraw

from build_sprites import cut_out, shrink

# Color ramps from dark to light: (brightness, color).
ICE = ((0.0, "070b1c"), (0.16, "121c3c"), (0.30, "1d3f86"), (0.48, "2f86e6"), (0.68, "6cc8ff"), (0.86, "c4efff"), (1.0, "ffffff"))
FIRE = ((0.0, "140606"), (0.16, "33100f"), (0.30, "8c1a12"), (0.46, "e2401a"), (0.64, "ff8420"), (0.84, "ffc043"), (1.0, "fff3b8"))


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def ramp(colors, amount):
    for (low, a), (high, b) in zip(colors, colors[1:]):
        if amount <= high:
            part = (amount - low) / (high - low)
            return tuple(round(x + (y - x) * part) for x, y in zip(rgb(a), rgb(b)))
    return rgb(colors[-1][1])


def recolor(image, colors, hues):
    """Moves every color inside `hues` (degrees) onto the ramp. Skin and grays stay."""
    result = image.convert("RGBA")
    pixels = []
    for r, g, b, a in result.getdata():
        hue, strength, _ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if a and strength > 0.06 and hues[0] <= hue * 360 <= hues[1]:
            light = (0.30 * r + 0.45 * g + 0.25 * b) / 255
            pixels.append(ramp(colors, light) + (a,))
        else:
            pixels.append((r, g, b, a))
    result.putdata(pixels)
    return result


def kelvin():
    for sheet in ("run", "idle", "rebound"):
        art = Image.open("art/sprites/kelvin_%s.png" % sheet)
        recolor(art, ICE, (225, 345)).save("art/sprites/kelvin_%s_ice.png" % sheet)
        recolor(art, FIRE, (225, 345)).save("art/sprites/kelvin_%s_fire.png" % sheet)


def targets():
    gold = Image.open("art/sprites/rebound_target.png")
    recolor(gold, ICE, (15, 65)).save("art/sprites/rebound_target_ice.png")
    recolor(gold, FIRE, (15, 65)).save("art/sprites/rebound_target_fire.png")


def moth():
    """The flying Luminous Wilds creature, in its own colors, ice and fire. Faces left."""
    art = Image.open("art/source/wilds_creatures_v01.png").convert("RGBA").crop((560, 120, 1060, 600))
    art.putdata([(0, 0, 0, 0) if r > 150 and b > 150 and g < 110 and abs(r - b) < 90 else (r, g, b, a)
                 for r, g, b, a in art.getdata()])
    art = art.crop(art.getbbox())
    small = shrink(art, 76 / art.width)
    small.save("art/sprites/moth.png")
    recolor(small, ICE, (150, 345)).save("art/sprites/moth_ice.png")
    recolor(small, FIRE, (150, 345)).save("art/sprites/moth_fire.png")


def meter():
    art = Image.open("art/source/thermal_meter_v01.png").convert("RGBA")
    art = art.crop(art.getbbox())
    print("meter", art.size)
    art.convert("RGBa").resize((640, round(art.height * 640 / art.width)), Image.LANCZOS).convert("RGBA").save("art/sprites/thermal_meter.png")


def shard(draw, foot, tip, half, shades):
    """One faceted ice crystal, lit from the left."""
    fx, fy = foot
    tx, ty = tip
    long = math.hypot(tx - fx, ty - fy)
    ux, uy = (tx - fx) / long, (ty - fy) / long
    nx, ny = -uy, ux
    neck = 1 - half * 1.7 / long
    at = lambda along, side: (fx + ux * long * along + nx * half * side, fy + uy * long * along + ny * half * side)
    left, right, mid = at(neck, -1), at(neck, 1), at(neck * 0.94, 0.15)
    base_left, base_right, base_mid = at(0, -1), at(0, 1), at(0, 0.15)
    if left[0] > right[0]:
        left, right, base_left, base_right = right, left, base_right, base_left
    draw.polygon([base_left, left, mid, base_mid], fill=shades[2])
    draw.polygon([base_mid, mid, right, base_right], fill=shades[0])
    draw.polygon([left, tip, mid], fill=shades[4])
    draw.polygon([mid, tip, right], fill=shades[1])
    draw.line([left, (left[0] + (base_left[0] - left[0]) * 0.7, left[1] + (base_left[1] - left[1]) * 0.7)], fill=shades[3], width=2)
    draw.line([base_left, left, tip, right, base_right], fill=rgb("0b1533") + (255,), width=1)


SHADES = [rgb(c) + (255,) for c in ("1c3a78", "2c5fae", "4a90dc", "8fd0fa", "d8f4ff")]
PINK = [rgb(c) + (255,) for c in ("453a7c", "6a5cb0", "9a90dc", "d0b8f4", "ffe4f4")]


def frost():
    """Frost Citadel's centerpiece and side piece: giant ice instead of trees."""
    rng = random.Random(8)
    wide, tall = 212, 236
    art = Image.new("RGBA", (wide, tall))
    draw = ImageDraw.Draw(art)
    foot = tall - 14
    back = [(-58, 128, 11), (62, 142, 12), (-32, 178, 14), (36, 188, 14), (0, 214, 19)]
    front = [(-80, 62, 10), (84, 70, 10), (-50, 92, 13), (54, 98, 13), (-22, 112, 13), (22, 84, 13), (-66, 38, 9), (68, 40, 9), (0, 58, 13)]
    for i, (x, height, half) in enumerate(back + front):
        shades = PINK if i in (2, 8, 10) else SHADES
        shard(draw, (wide / 2 + x * 0.72, foot + 6), (wide / 2 + x * 1.12, foot - height), half, shades)
    # A snow bank covers the feet.
    for x in range(wide):
        across = abs(x - wide / 2) / (wide / 2)
        bank = foot + 10 - (1 - across ** 2) * 15 + math.sin(x * 0.21) * 2 + math.sin(x * 0.07 + 1) * 2
        draw.line([(x, bank), (x, tall)], fill=rgb("4a78b8") + (255,))
        draw.line([(x, bank), (x, bank + 4)], fill=rgb("d4ecff") + (255,))
        draw.line([(x, bank + 5), (x, bank + 8)], fill=rgb("8ab8e6") + (255,))
    big = art.resize((wide * 3, tall * 3), Image.NEAREST)
    big.save("art/sprites/frost_center.png")

    # A shelf of ice reaching in from the left edge, heavy with icicles.
    wide, tall = 270, 124
    art = Image.new("RGBA", (wide, tall))
    draw = ImageDraw.Draw(art)
    under = []
    for x in range(wide):
        part = x / wide
        top = 16 + part ** 1.6 * 26 + math.sin(x * 0.06) * 3 + math.sin(x * 0.19) * 1.5
        low = top + 46 * (1 - part) ** 0.8 + 4 + (x // 9 * 7 % 5)
        under.append(low)
        draw.line([(x, top), (x, low)], fill=SHADES[(x // 9 * 5 + x // 23) % 3])
        draw.line([(x, top), (x, top + 7 + math.sin(x * 0.3) * 2)], fill=rgb("d4ecff") + (255,))
        draw.line([(x, top + 8), (x, top + 11)], fill=rgb("8ab8e6") + (255,))
        draw.point((x, low), fill=rgb("0b1533") + (255,))
    x = 4
    while x < wide - 34:
        half = rng.choice((3, 4, 5, 6))
        drop = rng.uniform(10, 46) * (1 - 0.45 * x / wide)
        y = under[x] - 4
        draw.polygon([(x - half, y), (x, y), (x, y + drop)], fill=SHADES[4 if half > 4 else 3])
        draw.polygon([(x, y), (x + half, y), (x, y + drop)], fill=SHADES[1])
        draw.line([(x - half, y), (x, y + drop), (x + half, y)], fill=rgb("0b1533") + (255,))
        x += half * 2 + rng.randint(1, 9)
    art.resize((wide * 3, tall * 3), Image.NEAREST).save("art/sprites/frost_reach.png")


def ice_wall():
    """A frozen barrier that Fire can burn through."""
    rng = random.Random(3)
    wide, tall = 40, 84
    art = Image.new("RGBA", (wide, tall))
    draw = ImageDraw.Draw(art)
    for x, height, half in ((9, 62, 8), (31, 68, 8), (20, 82, 10), (6, 34, 6), (35, 38, 6), (14, 44, 7), (27, 48, 7), (20, 28, 7)):
        shard(draw, (x, tall + 2), (x + rng.uniform(-3, 3), tall - height), half, SHADES)
    art.resize((wide * 2, tall * 2), Image.NEAREST).save("art/sprites/ice_wall.png")


if __name__ == "__main__":
    kelvin()
    targets()
    moth()
    meter()
    frost()
    ice_wall()
