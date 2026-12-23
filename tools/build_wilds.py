#!/usr/bin/env python3
"""Turns the Luminous Wilds art into transparent game images. Needs Pillow.

Made at 2 pixels per game pixel, like Kelvin.
Run from the project folder: python3 tools/build_wilds.py
"""
import os

from PIL import Image

from build_sprites import shrink

PLANT_CELL = (128, 128)


def cut_magenta(path):
    """Remove the magenta background, and pink spill along the outline."""
    image = Image.open(path).convert("RGBA")
    pixels = []
    for r, g, b, a in image.getdata():
        if r > 130 and b > 130 and g < 100 and abs(r - b) < 80 and min(r, b) - g > 110 and r > 0.8 * b:
            pixels.append((0, 0, 0, 0))
        else:
            pixels.append((r, g, b, a))
    image.putdata(pixels)
    return image


def plants():
    """One row of eight cells. The first six stand on the cell's bottom; vines hang from its top."""
    art = cut_magenta("art/source/wilds_plants_v01.png")
    sheet = Image.new("RGBA", (PLANT_CELL[0] * 8, PLANT_CELL[1]))
    tall = (76, 64, 52, 84, 66, 68, 96, 96)
    for i in range(8):
        left, top = (i % 4) * 362, (i // 4) * 543
        cell = art.crop((left, top, left + 362, top + 543))
        piece = cell.crop(cell.getbbox())
        piece = shrink(piece, tall[i] / piece.height)
        y = 0 if i >= 6 else PLANT_CELL[1] - piece.height
        sheet.alpha_composite(piece, (i * PLANT_CELL[0] + (PLANT_CELL[0] - piece.width) // 2, y))
    sheet.save("art/sprites/wilds_decor.png")


def more_plants():
    """The second sheet. Skipped until its art exists."""
    from build_worlds import DECOR2_HEIGHT, decorate
    if os.path.exists("art/source/wilds_decor_v02.png"):
        decorate(cut_magenta("art/source/wilds_decor_v02.png"), DECOR2_HEIGHT["wilds"], "wilds", "decor2")


def forest():
    """Keeps the full width, because the left and right edges join up when it repeats."""
    art = cut_magenta("art/source/wilds_forest_v01.png")
    art.crop((0, art.getbbox()[1], art.width, art.height)).save("art/sprites/wilds_middle.png")


# Stone parts: name -> (box in the source sheet, position in the game sheet, size there).
# Sizes and positions match the regions in scripts/level/scenery_stone.gd.
STONE = {
    "ground": ((541, 77, 998, 303), (0, 0), (256, 128)),
    "ground_left": ((53, 77, 137, 303), (256, 0), (48, 128)),
    "ground_right": ((1400, 77, 1484, 303), (304, 0), (48, 128)),
    "fill": ((195, 503, 493, 685), (352, 0), (160, 96)),
    "block_top": ((195, 402, 493, 503), (352, 96), (160, 56)),
    "pillar_top": ((1167, 402, 1267, 500), (512, 0), (64, 56)),
    "pillar": ((1172, 504, 1264, 644), (512, 56), (64, 80)),
    "pillar_base": ((1167, 646, 1270, 688), (512, 136), (64, 24)),
    "ledge": ((676, 809, 1218, 935), (0, 128), (304, 72)),
}


def stone():
    art = cut_magenta("art/source/wilds_stone_v01.png")
    sheet = Image.new("RGBA", (576, 200))
    for box, at, size in STONE.values():
        piece = art.crop(box).convert("RGBa").resize(size, Image.BOX).convert("RGBA")
        piece.putalpha(piece.getchannel("A").point(lambda v: 255 if v > 110 else 0))
        sheet.paste(piece, at)
    sheet.save("art/sprites/wilds_stone.png")


def trees():
    """Three separate images: a branch, a trunk and a curtain of vines."""
    art = cut_magenta("art/source/wilds_trees_v01.png")
    keep_out = Image.new("RGBA", (70, 330))
    branch = art.crop((0, 140, 850, 500))
    branch.paste(keep_out, (775, 220))  # the trunk's root tips reach into this corner
    trunk = art.crop((776, 0, 1456, 724))
    trunk.paste(keep_out, (0, 100))  # the branch's leaves reach into this corner
    for name, piece in {"reach": branch, "center": trunk, "hang": art.crop((1630, 0, 2150, 660))}.items():
        piece.crop(piece.getbbox()).save("art/sprites/wilds_%s.png" % name)


def foreground():
    """Four clumps in equal cells, all standing on the bottom edge."""
    art = cut_magenta("art/source/wilds_foreground_v01.png")
    box = art.getbbox()
    art.crop((0, box[1], art.width, box[3])).save("art/sprites/wilds_front.png")


if __name__ == "__main__":
    foreground()
    trees()
    stone()
    plants()
    more_plants()
    forest()
