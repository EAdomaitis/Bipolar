#!/usr/bin/env python3
"""Turns the art for Ember Sanctum, Frost Citadel and Astral Ruins into game images. Needs Pillow.

The art copies the Luminous Wilds layout on a green background, so the same boxes cut it up.
Run from the project folder: python3 tools/build_worlds.py ember
"""
import os
import sys

from PIL import Image

from build_sprites import cut_out, shrink
from build_wilds import PLANT_CELL, STONE

# How tall each decoration is in the sheet, at 2 pixels per game pixel. The last two hang.
DECOR_HEIGHT = {
    "ember": (72, 72, 68, 68, 56, 60, 96, 88),
    "frost": (64, 64, 68, 68, 60, 96, 88, 96),
    "astral": (72, 72, 68, 68, 88, 64, 96, 88),
}

# The same for each world's second sheet.
DECOR2_HEIGHT = {
    "wilds": (52, 72, 60, 84, 64, 92, 88, 104),
    "ember": (60, 80, 88, 44, 72, 72, 88, 96),
    "frost": (72, 80, 88, 40, 84, 64, 88, 88),
    "astral": (84, 76, 72, 72, 76, 48, 80, 100),
}

# The music crystals reuse one drawing in each world's own three colors.
CRYSTALS = {
    "ember": ("ff7a2e", "ffb84d", "e8452c"),
    "frost": ("5aa8ff", "8ff0ff", "ff9ecb"),
    "astral": ("ffcf5a", "f08aa8", "ffa88a"),
}


def source(world, part):
    return "art/source/%s_%s_v01.png" % (world, part)


def save(image, world, part):
    image.save("art/sprites/%s_%s.png" % (world, part))


def tidy(image):
    return image.crop(image.getbbox())


def build(world):
    sky = Image.open(source(world, "sky")).convert("RGB")
    save(sky, world, "sky")

    middle = cut_out(source(world, "middle"))
    save(middle.crop((0, middle.getbbox()[1], middle.width, middle.height)), world, "middle")

    art = cut_out(source(world, "stone"))
    sheet = Image.new("RGBA", (576, 200))
    for box, at, size in STONE.values():
        piece = art.crop(box).convert("RGBa").resize(size, Image.BOX).convert("RGBA")
        piece.putalpha(piece.getchannel("A").point(lambda v: 255 if v > 110 else 0))
        sheet.paste(piece, at)
    save(sheet, world, "stone")

    # Frost Citadel's second version swaps its trees for ice.
    art = cut_out(source(world, "big") if world != "frost" else "art/source/frost_big_v02.png")
    pieces = split_big(art)
    if world == "astral":
        pieces["reach"] = lengthen_column(pieces["reach"], 720)
    for name, piece in pieces.items():
        save(piece, world, name)

    decorate(cut_out(source(world, "decor")), DECOR_HEIGHT[world], world, "decor")
    second = source(world, "decor").replace("v01", "v02")
    if os.path.exists(second):
        decorate(cut_out(second), DECOR2_HEIGHT[world], world, "decor2")

    save(crystals(CRYSTALS[world]), world, "crystals")


def gap(row, column):
    """The emptiest line near a cell's edge, so an item that pokes over it is not cut."""
    edge = column * row.width // 4
    if column in (0, 4):
        return edge
    alpha = row.getchannel("A")
    near = sorted(range(edge - 40, edge + 41), key=lambda x: abs(x - edge))
    return min(near, key=lambda x: sum(alpha.crop((x, 0, x + 1, row.height)).histogram()[128:]))


def decorate(art, heights, world, part):
    """One row of eight cells: six standing on the bottom, then two hanging from the top."""
    sheet = Image.new("RGBA", (PLANT_CELL[0] * 8, PLANT_CELL[1]))
    for i, tall in enumerate(heights):
        top = i // 4 * art.height // 2
        row = art.crop((0, top, art.width, top + art.height // 2))
        piece = tidy(row.crop((gap(row, i % 4), 0, gap(row, i % 4 + 1), row.height)))
        piece = shrink(piece, min(tall / piece.height, PLANT_CELL[0] / piece.width))
        y = 0 if i >= 6 else PLANT_CELL[1] - piece.height
        sheet.alpha_composite(piece, (i * PLANT_CELL[0] + (PLANT_CELL[0] - piece.width) // 2, y))
    save(sheet, world, part)


def crystals(colors):
    """Dark parts stay dark, middle tones take the new color, and highlights go pale."""
    art = Image.open("art/sprites/crystals.png").convert("RGBA")
    column = art.width // 3
    out = Image.new("RGBA", art.size)
    for i, code in enumerate(colors):
        color = tuple(int(code[j:j + 2], 16) for j in (0, 2, 4))
        piece = art.crop((i * column, 0, (i + 1) * column, art.height))
        light = piece.convert("RGB").convert("L")
        low, high = 20, 255
        pixels = []
        for value, alpha in zip(light.getdata(), piece.getchannel("A").getdata()):
            t = min(max((value - low) / (high - low), 0), 1)
            if t < 0.7:
                pixels.append(tuple(round(c * (0.2 + 1.14 * t)) for c in color) + (alpha,))
            else:
                pixels.append(tuple(round(c + (255 - c) * (t - 0.7) * 2.2) for c in color) + (alpha,))
        piece.putdata(pixels)
        out.paste(piece, (i * column, 0))
    return out


def lengthen_column(arch, height):
    """The drawn column stops short. Repeat its plain shaft until it reaches the ground."""
    top, bottom = arch.height - 56, arch.height - 8
    shaft = arch.crop((0, top, arch.width, bottom))
    tall = Image.new("RGBA", (arch.width, height))
    tall.paste(arch.crop((0, 0, arch.width, bottom)), (0, 0))
    y = bottom
    while y < height:
        shaft = shaft.transpose(Image.FLIP_TOP_BOTTOM)  # mirrored each time, so the joins match
        tall.paste(shaft, (0, y))
        y += shaft.height
    return tall


def split_big(art):
    """Finds the three separate pieces: reaching from the left, standing, and hanging."""
    step = 4
    small = art.getchannel("A").resize((art.width // step, art.height // step), Image.BOX)
    solid, owner, groups = small.load(), {}, []
    for y in range(small.height):
        for x in range(small.width):
            if solid[x, y] < 60 or (x, y) in owner:
                continue
            spots, todo = [], [(x, y)]
            owner[x, y] = len(groups)
            while todo:
                a, b = todo.pop()
                spots.append((a, b))
                for near in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if 0 <= near[0] < small.width and 0 <= near[1] < small.height and near not in owner and solid[near] >= 60:
                        owner[near] = len(groups)
                        todo.append(near)
            groups.append(spots)
    columns = {"reach": (0, 0.35), "center": (0.35, 0.68), "hang": (0.68, 1.01)}
    pieces = {}
    for name, (low, high) in columns.items():
        mask = Image.new("L", small.size)
        for spots in groups:
            middle = (min(s[0] for s in spots) + max(s[0] for s in spots)) / 2 / small.width
            if low <= middle < high:
                for spot in spots:
                    mask.putpixel(spot, 255)
        piece = Image.new("RGBA", art.size)
        piece.paste(art, (0, 0), mask.resize(art.size, Image.NEAREST))
        pieces[name] = tidy(piece)
    return pieces


if __name__ == "__main__":
    for name in sys.argv[1:] or [w for w in DECOR_HEIGHT if os.path.exists(source(w, "decor"))]:
        build(name)
        print("built", name)
