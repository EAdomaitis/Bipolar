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
# Kelvin's own violet, for moths that change nothing.
FLOW = ((0.0, "12061f"), (0.16, "2a1048"), (0.30, "5a1fa0"), (0.48, "a03cf0"), (0.68, "d58cff"), (0.86, "f3d6ff"), (1.0, "ffffff"))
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
    for sheet in ("run", "idle", "rebound", "air", "dash_wall", "shoot", "run_shoot", "slide"):
        art = Image.open("art/sprites/kelvin_%s.png" % sheet)
        recolor(art, ICE, (225, 345)).save("art/sprites/kelvin_%s_ice.png" % sheet)
        recolor(art, FIRE, (225, 345)).save("art/sprites/kelvin_%s_fire.png" % sheet)


def targets():
    gold = Image.open("art/sprites/rebound_target.png")
    recolor(gold, ICE, (15, 65)).save("art/sprites/rebound_target_ice.png")
    recolor(gold, FIRE, (15, 65)).save("art/sprites/rebound_target_fire.png")


def moth():
    """The flying Luminous Wilds creature: violet for Flow, blue for ice, orange for fire. Faces left.
    Eight frames of one wingbeat. Its body is the middle of each 104 x 106 cell."""
    art = cut_out("art/source/moth_fly_v01.png")
    sheet = Image.new("RGBA", (104 * 8, 106))
    scale = 76 / 280
    for i in range(8):
        left, top = i % 4 * 384, (80, 585)[i // 4]
        cell = shrink(art.crop((left, top, left + 384, top + 390)), scale)
        sheet.alpha_composite(cell, (i * 104 + 52 - round(180 * scale), 0))
    recolor(sheet, FLOW, (150, 345)).save("art/sprites/moth.png")
    recolor(sheet, ICE, (150, 345)).save("art/sprites/moth_ice.png")
    recolor(sheet, FIRE, (150, 345)).save("art/sprites/moth_fire.png")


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
    ice_wall()
