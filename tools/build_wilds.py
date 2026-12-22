#!/usr/bin/env python3
"""Turns the Luminous Wilds art into transparent game images. Needs Pillow.

Made at 2 pixels per game pixel, like Kelvin.
Run from the project folder: python3 tools/build_wilds.py
"""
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
    sheet.save("art/sprites/wilds_plants.png")


if __name__ == "__main__":
    plants()
