#!/usr/bin/env python3
"""Cuts the rounded wall pieces for all four worlds into game images. Needs Pillow.

Each world gets one row of five 80 x 48 cells, at 2 pixels per game pixel, placed in the cell's top left:
top left corner, two stones for the left side, and two pieces for the underside.
Run from the project folder: python3 tools/build_edges.py
"""
from PIL import Image

from build_sprites import shrink
from build_wilds import cut_magenta

CELL = (80, 48)
SCALE = 0.25
WORLDS = {"wilds": 73, "ember": 311, "frost": 545, "astral": 784}
# Left, top (from the world's row), right, bottom, and how much of the right end fades into the wall behind it.
PIECES = [(64, 0, 286, 180, 60), (398, 28, 484, 156, 30), (672, 8, 756, 180, 24), (930, 50, 1118, 176, 0), (1190, 50, 1480, 176, 0)]


def main():
    art = cut_magenta("art/source/wall_edges_v01.png")
    for world, top in WORLDS.items():
        sheet = Image.new("RGBA", (CELL[0] * len(PIECES), CELL[1]))
        for i, (left, above, right, below, fade) in enumerate(PIECES):
            piece = shrink(art.crop((left, top + above, right, top + below)), SCALE)
            soft = round(fade * SCALE)
            alpha = piece.getchannel("A")
            for x in range(piece.width - soft, piece.width):
                for y in range(piece.height):
                    alpha.putpixel((x, y), alpha.getpixel((x, y)) * (piece.width - x) // (soft + 1))
            piece.putalpha(alpha)
            box = piece.getbbox()
            piece = piece.crop(box)
            sheet.paste(piece, (i * CELL[0], 0))
            print(world, i, piece.size)
        sheet.save(f"art/sprites/{world}_edges.png")


if __name__ == "__main__":
    main()
