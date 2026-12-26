#!/usr/bin/env python3
"""Turns The Equinox's art into game images. Needs Pillow.

The sheets copy the other worlds' layout, so build_worlds.py cuts most of them. This adds what only this world has: a moon
in two halves, a set of scales that tips, floating rubble, and the light in the stone's cracks, all kept apart so the game
can move them (scripts/level/equinox_scenery.gd).
Run from the project folder: python3 tools/build_equinox.py
"""
import os

from PIL import Image

from build_sprites import cut_out, shrink
from build_worlds import CRYSTALS, crystals, decorate, save, source, split_big, tidy

WORLD = "equinox"
CRYSTALS[WORLD] = ("6fd0ff", "b06bff", "ff8a3c")
# How tall each decoration is, at 2 pixels per game pixel. The last two of each sheet hang.
DECOR = {"decor": (72, 60, 68, 92, 64, 44, 96, 88), "decor2": (76, 56, 72, 84, 52, 66, 92, 84)}

# Stone parts: (box in the source sheet, position in the game sheet, size there), as in build_wilds.py.
STONE = [
    ((541, 80, 996, 308), (0, 0), (256, 128)),
    ((45, 80, 131, 308), (256, 0), (48, 128)),
    ((1404, 80, 1490, 308), (304, 0), (48, 128)),
    ((195, 451, 489, 687), (352, 0), (160, 96)),
    ((195, 406, 489, 509), (352, 96), (160, 56)),
    ((1157, 406, 1276, 508), (512, 0), (64, 56)),
    ((1172, 512, 1260, 650), (512, 56), (64, 80)),
    ((1163, 650, 1272, 695), (512, 136), (64, 24)),
    ((667, 811, 1222, 937), (0, 128), (304, 72)),
]

# The moon in the sky picture: middle, radius, and the crack of light between its halves.
MOON, RADIUS, CRACK = (836, 300), 156, (827, 846)
ABOVE, BELOW = 125, 486


def sky():
    """The moon comes out of the picture, and plain sky goes where it was."""
    art = Image.open(source(WORLD, "sky")).convert("RGB")
    plain = art.copy()
    old, new = art.load(), plain.load()
    halves = Image.new("RGBA", (RADIUS * 2, RADIUS * 2))
    out = halves.load()
    for x in range(MOON[0] - RADIUS, MOON[0] + RADIUS):
        if CRACK[0] <= x < CRACK[1]:
            continue
        # Clouds touch the moon at both sides of these rows, so columns near its rim borrow from further in.
        column = min(max(x, 725), 960)
        high, low = old[column, ABOVE], old[column, BELOW]
        for y in range(MOON[1] - RADIUS, MOON[1] + RADIUS):
            far = ((x - MOON[0]) ** 2 + (y - MOON[1]) ** 2) ** 0.5
            if far > RADIUS:
                continue
            part = (y - ABOVE) / (BELOW - ABOVE)
            there = tuple(round(a + (b - a) * part) for a, b in zip(high, low))
            spot = old[x, y]
            if far < RADIUS - 2 and (far < RADIUS - 14 or sum(abs(a - b) for a, b in zip(spot, there)) > 46):
                out[x - MOON[0] + RADIUS, y - MOON[1] + RADIUS] = spot + (255,)
            new[x, y] = there
    save(plain, WORLD, "sky")
    save(halves, WORLD, "moon")


def stone():
    art = cut_out(source(WORLD, "stone"))
    sheet = Image.new("RGBA", (576, 328))
    for box, at, size in STONE:
        piece = art.crop(box).convert("RGBa").resize(size, Image.BOX).convert("RGBA")
        piece.putalpha(piece.getchannel("A").point(lambda v: 255 if v > 110 else 0))
        sheet.paste(piece, at)
    sheet = quiet(sheet)
    save(sheet, WORLD, "stone")
    save(light(sheet), WORLD, "stone_glow")


def quiet(sheet):
    """Adds the ground without its emblem and the wall without its crack, below the rest. Used between the busy ones."""
    ground, wall = sheet.crop((0, 0, 256, 128)), sheet.crop((352, 0, 512, 96))
    clean = wall.copy()
    for box, x in (((0, 0, 44, 23), 88), ((109, 23, 152, 50), 67), ((92, 50, 156, 78), 37), ((93, 78, 141, 96), 26)):
        clean.paste(wall.crop(box), (x, box[1]))
    plain = ground.copy()
    for box, to in (((0, 24, 68, 50), (91, 20, 164, 52)), ((92, 50, 156, 78), (92, 52, 165, 90)), ((0, 50, 56, 78), (74, 90, 164, 125))):
        piece = wall.crop(box).resize((to[2] - to[0], to[3] - to[1]), Image.NEAREST)
        plain.paste(piece, to[:2])
    mortar(clean, (0, 0) + clean.size)
    mortar(plain, (74, 20, 165, 125))
    sheet.paste(plain, (0, 200))
    sheet.paste(clean, (256, 200))
    return sheet


def mortar(art, box):
    """Darkens what is left of a crack's light inside `box`, so it reads as a gap between stones."""
    spots = art.load()
    for x in range(box[0], box[2]):
        for y in range(box[1], box[3]):
            r, g, b, a = spots[x, y]
            if min(r, b) - g > 30:
                spots[x, y] = (46, 30, 54, a)


def light(art):
    """Only the parts that shine: violet cracks, and ember lines more faintly."""
    out = Image.new("RGBA", art.size)
    pixels = []
    for r, g, b, a in art.convert("RGBA").getdata():
        violet = min(r, b) - g
        ember = r - b
        if a and violet > 46 and b > 120:
            pixels.append((r, g, b, min(255, violet * 3)))
        elif a and ember > 105 and r > 170:
            pixels.append((r, g, b, min(210, ember)))
        else:
            pixels.append((0, 0, 0, 0))
    out.putdata(pixels)
    return out


def big():
    pieces = split_big(cut_out(source(WORLD, "big")))
    center = pieces["center"]
    # The crystal hovers on its own, so it leaves the fork.
    gem = flood(center, (center.width // 2, 90))
    save(tidy(gem), WORLD, "gem")
    center.paste((0, 0, 0, 0), (0, 0), gem.getchannel("A"))
    save(center, WORLD, "center")
    save(pieces["reach"], WORLD, "reach")
    save(pieces["hang"], WORLD, "hang")


def flood(art, start):
    """The piece that holds `start`, alone in a picture of the same size."""
    alpha = art.getchannel("A").load()
    out = Image.new("RGBA", art.size)
    seen, todo, src, dst = {start}, [start], art.load(), out.load()
    while todo:
        x, y = todo.pop()
        dst[x, y] = src[x, y]
        for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if near not in seen and 0 <= near[0] < art.width and 0 <= near[1] < art.height and alpha[near] > 0:
                seen.add(near)
                todo.append(near)
    return out


def scales():
    """The beam, both pans and five loose stones."""
    art = cut_out(source(WORLD, "scales"))
    w, h = art.size
    for name, box, scale in (("beam", (0, 0, w, 240), 0.66), ("ice_pan", (0, 245, 738, 790), 0.62), ("fire_pan", (740, 245, w, 790), 0.62)):
        piece = shrink(tidy(art.crop(box)), scale)
        save(piece, WORLD, name)
        print(name, piece.size)
    cell = (176, 140)
    sheet = Image.new("RGBA", (cell[0] * 5, cell[1]))
    row = art.crop((0, 800, w, h))
    for i, (left, right) in enumerate(((100, 380), (400, 660), (670, 920), (930, 1210), (1220, 1440))):
        piece = shrink(tidy(row.crop((left, 0, right, row.height))), 0.8)
        sheet.alpha_composite(piece, (i * cell[0] + (cell[0] - piece.width) // 2, (cell[1] - piece.height) // 2))
    save(sheet, WORLD, "rubble")


def edges():
    """Five pieces for the walls' rounded sides, in one row. See build_edges.py."""
    path = source(WORLD, "edges")
    if not os.path.exists(path):
        return
    art = cut_out(path)
    alpha = art.getchannel("A")
    runs, start = [], None
    for x in range(art.width + 1):
        full = x < art.width and alpha.crop((x, 0, x + 1, art.height)).getbbox() is not None
        if full and start is None:
            start = x
        elif not full and start is not None:
            if x - start > 30:
                runs.append((start, x))
            start = None
    assert len(runs) == 5, runs
    # The most each may be, at 2 pixels per game pixel, and how much of its inner end fades into the wall.
    limits = [(60, 46, 15), (24, 34, 8), (22, 42, 6), (48, 32, 0), (74, 32, 0)]
    sheet = Image.new("RGBA", (400, 48))
    for i, ((left, right), (wide, tall, soft)) in enumerate(zip(runs, limits)):
        piece = tidy(art.crop((left, 0, right, art.height)))
        piece = shrink(piece, min(wide / piece.width, tall / piece.height))
        fade = piece.getchannel("A")
        for x in range(piece.width - soft, piece.width):
            for y in range(piece.height):
                fade.putpixel((x, y), fade.getpixel((x, y)) * (piece.width - x) // (soft + 1))
        piece.putalpha(fade)
        sheet.paste(piece, (i * 80, 0))
        print("edge", i, piece.size)
    save(sheet, WORLD, "edges")


def middle():
    art = cut_out(source(WORLD, "middle"))
    save(art.crop((0, art.getbbox()[1], art.width, art.height)), WORLD, "middle")


if __name__ == "__main__":
    sky()
    middle()
    stone()
    big()
    scales()
    edges()
    for part, version in (("decor", "v01"), ("decor2", "v02")):
        path = source(WORLD, "decor").replace("v01", version)
        if os.path.exists(path):
            decorate(cut_out(path), DECOR[part], WORLD, part)
    save(crystals(CRYSTALS[WORLD]), WORLD, "crystals")
