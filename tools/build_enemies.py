#!/usr/bin/env python3
"""Cuts the approved enemy and boss pictures into game sprites, each with a second sheet of only its neon parts,
which the game brightens on the beat. Needs Pillow.

Run from the project folder: python3 tools/build_enemies.py
"""
import colorsys
import os

from PIL import Image, ImageFilter

from build_sprites import cut_out, shrink


def is_neon(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if v < 0.8:
        return False
    if 175 <= h <= 205:  # The blue of eyes and cracks, but not pale ice.
        return s > 0.72
    if h <= 52:  # Lava and gold light.
        return s > 0.6 and v > 0.93
    return 270 <= h <= 335 and s > 0.35


def neon(sheet):
    glow = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    glow.putdata([p if p[3] and is_neon(*p[:3]) else (p[0], p[1], p[2], 0) for p in sheet.getdata()])
    soft = glow.convert("RGBa").filter(ImageFilter.GaussianBlur(7)).convert("RGBA")
    soft.putalpha(soft.getchannel("A").point(lambda v: min(255, int(v * 1.5))))
    soft.alpha_composite(glow)
    return soft


def sheet(name, frames, cell, foot, scale, light=1.0):
    """frames: (source picture, crop box, middle x, foot or middle y). `foot` is where that point goes in each cell.
    `light` is how strong its neon is: big bright shapes need less, or their color washes out."""
    out = Image.new("RGBA", (cell[0] * len(frames), cell[1]))
    for i, (source, box, x, y) in enumerate(frames):
        piece = shrink(load(source).crop(box), scale)
        place = Image.new("RGBA", cell)
        place.paste(piece, (foot[0] - round((x - box[0]) * scale), foot[1] - round((y - box[1]) * scale)))
        out.alpha_composite(place, (cell[0] * i, 0))
    out.save("art/sprites/%s.png" % name)
    glow = neon(out)
    if light < 1.0:
        glow.putalpha(glow.getchannel("A").point(lambda v: int(v * light)))
    glow.save("art/sprites/%s_glow.png" % name)


ART = {}


def load(source):
    if ART.get(source) is None:
        ART[source] = cut_out("art/source/" + source)
    return ART[source]


def grid(source, columns, rows, middle=None, ground=None, only=None):
    """Even cells. `ground` gives the foot line of each row, or the middle of the cell is used."""
    art = load(source)
    wide, tall = art.width // columns, art.height // rows
    found = []
    for i in range(columns * rows):
        if only is not None and i not in only:
            continue
        x, y = i % columns * wide, i // columns * tall
        found.append((source, (x, y, x + wide, y + tall), x + (middle or wide / 2), ground[i // columns] if ground else y + tall / 2))
    return found


def poses(source, middles, feet):
    """Two by two poses, each with its own middle and foot line, counted from the corner of its cell."""
    found = []
    for i in range(4):
        x, y = i % 2 * 768, i // 2 * 512
        found.append((source, (x, y, x + 768, y + 512), x + middles[i], y + feet[i]))
    return found


def lines_out(source, feet):
    """Clears the thin ground line drawn between a figure's feet: dark, a few pixels thick, with nothing on top of it."""
    art = load(source)
    dots = art.load()
    for i, foot in enumerate(feet):
        left, top = i % 2 * 768, i // 2 * 512
        for x in range(left, left + 768):
            y = top + foot + 6
            while y > top + foot - 16 and not dots[x, y][3]:
                y -= 1
            low = y
            while y > low - 14 and dots[x, y][3] and max(dots[x, y][:3]) < 90:
                y -= 1
            if low > top + foot - 16 and not dots[x, y][3]:
                for k in range(y, low + 1):
                    dots[x, k] = (0, 0, 0, 0)


def bosses():
    """The bosses with a drawing for every move. The frames are: rest, wind-up, strike, then one of its own."""
    size, foot = (640, 404), (320, 394)
    sheet("rootmother", poses("rootmother_v02.png", (408, 383, 403, 385), (462, 462, 469, 470)), size, foot, 0.84, 0.55)
    sheet("rootmother_between", poses("rootmother_between_v02.png", (409, 381, 403, 379), (462, 461, 470, 470)), size, foot, 0.84, 0.55)
    size, foot = (576, 336), (288, 326)
    sheet("lockjaw", poses("lockjaw_purple_v02.png", (394, 402, 405, 394), (441, 443, 448, 448)), size, foot, 0.715, 0.3)
    sheet("lockjaw_blue", poses("lockjaw_blue_v02.png", (399, 401, 400, 399), (439, 439, 439, 438)), size, foot, 0.715, 0.3)
    sheet("lockjaw_orange", poses("lockjaw_orange_v02.png", (398, 399, 399, 399), (439, 439, 439, 439)), size, foot, 0.715, 0.3)
    size, foot = (500, 350), (250, 342)
    # Rest, breath in, blast, stamp. Then crouched, in the air, fire from the grate, beaten.
    sheet("bellows", poses("bellows_v02.png", (398, 376, 399, 373), (467, 467, 472, 472)), size, foot, 0.686, 0.4)
    sheet("bellows_more", poses("bellows_more_v02.png", (391, 378, 394, 378), (474, 432, 466, 467)), size, foot, 0.686, 0.4)
    size, foot = (600, 460), (390, 450)
    # Rest, wind-up, strike, roar. Then rearing up, diving, hurt, beaten. He turns around the middle of his coil.
    sheet("wyrm", poses("wyrm_v02.png", (392, 373, 404, 371), (413, 413, 428, 428)), size, foot, 1.0, 0.4)
    sheet("wyrm_more", poses("wyrm_more_v02.png", (393, 464, 393, 385), (457, 457, 438, 438)), size, foot, 1.0, 0.4)
    size, foot = (560, 330), (290, 322)
    # Guard, sword back, sword down, winded. Then aiming a lunge, lunging, calling stars, beaten.
    lines_out("knight_v02.png", (477, 476, 475, 472))
    lines_out("knight_more_v02.png", (423, 423, 474, 475))
    sheet("mirror_knight", poses("knight_v02.png", (365, 373, 378, 357), (475, 475, 473, 470)), size, foot, 0.56, 0.2)
    more = "knight_more_v02.png"
    # Two swords reach into the cells next to them.
    sheet("mirror_knight_more", [(more, (0, 0, 734, 440), 333, 421), (more, (734, 0, 1536, 512), 768 + 415, 421),
                                 (more, (0, 442, 734, 1024), 352, 512 + 472), (more, (734, 512, 1536, 1024), 768 + 335, 512 + 473)], size, foot, 0.56, 0.2)
    size, foot = (560, 370), (280, 362)
    # Rest, star drawn in, sky open, leaning into an order. Then breath, looking down, spinning, beaten.
    sheet("astronomer", poses("astronomer_v02.png", (403, 386, 403, 440), (452, 452, 470, 471)), size, foot, 0.76, 0.2)
    sheet("astronomer_more", poses("astronomer_more_v02.png", (402, 385, 402, 393), (453, 454, 470, 470)), size, foot, 0.76, 0.2)
    # Rest, wind-up, burst or strike, beaten.
    sheet("imbalance", poses("imbalance_v02.png", (407, 386, 398, 386), (489, 485, 485, 486)), (680, 500), (340, 490), 1.0, 0.4)
    sheet("ice_half", poses("ice_half_v02.png", (383, 349, 342, 350), (488, 488, 483, 482)), (540, 450), (260, 440), 0.91, 0.5)
    sheet("fire_half", poses("fire_half_v02.png", (386, 363, 358, 340), (488, 488, 484, 483)), (600, 440), (255, 430), 0.89, 0.4)


def build():
    sheet("hopper", grid("snow_hopper_v01.png", 4, 2, ground=[436, 942]), (104, 120), (52, 112), 0.25)
    # The hull's lens is the middle, so the shot leaves along one line.
    lancer = [("frost_lancer_v01.png", (i % 4 * 384, i // 4 * 512, i % 4 * 384 + 384, i // 4 * 512 + 512), i % 4 * 384 + 264, 248 if i < 4 else 762) for i in range(8)]
    sheet("lancer", lancer, (128, 112), (80, 56), 0.28)
    keeper = grid("gatekeeper_v01.png", 3, 2)
    if os.path.exists("art/source/gatekeeper_attack_v01.png"):
        keeper += grid("gatekeeper_attack_v01.png", 3, 2)
    sheet("gatekeeper", keeper, (256, 256), (128, 128), 0.5)
    bull = []
    for name, ground in (("attack", [468, 976]), ("body", [468, 976]), ("damage", [468, 976]), ("rage_attack", [468, 976]), ("rage_body", [468, 976]),
                         ("walk", [468, 976]), ("blizzard_between", [468, 976]), ("body_between", [468, 976])):
        if os.path.exists("art/source/minotaur_%s_v01.png" % name):
            sheet("minotaur_" + name, grid("minotaur_%s_v01.png" % name, 3, 2, ground=ground), (512, 512), (256, 500), 0.96)
    w, e, a = "wilds_enemies_v01.png", "ember_enemies_v01.png", "astral_enemies_v01.png"
    # The Astronomer's hands move on their own.
    sheet("hand", [(a, (788, 730, 945, 835), 866, 782)], (80, 64), (40, 32), 0.42)
    sheet("snail", [(w, (80, 10, 720, 490), 400, 470)], (152, 116), (76, 112), 0.22)
    sheet("puppet", [(w, (940, 0, 1360, 506), 1150, 0)], (104, 124), (52, 0), 0.24)
    bosses()
    sheet("bat", [(e, (120, 20, 650, 460), 385, 230)], (120, 104), (60, 52), 0.22)
    sheet("crab", [(e, (860, 10, 1440, 490), 1152, 476)], (136, 116), (68, 112), 0.22)
    sheet("star_turret", [(a, (120, 8, 650, 482), 386, 242)], (120, 112), (60, 56), 0.22)
    sheet("twin", [(a, (776, 70, 1066, 470), 930, 270)], (88, 112), (44, 56), 0.26)
    traps = "frost_traps_v01.png"
    sheet("icicle", [(traps, (870, 100, 1050, 436), 960, 112)], (72, 96), (36, 4), 0.26)
    sheet("icicle_stuck", [(traps, (1224, 100, 1464, 436), 1344, 424)], (72, 96), (36, 92), 0.26)
    sheet("mirror", [(traps, (50, 616, 338, 904), 194, 760)], (72, 72), (36, 36), 0.24)
    sheet("crack", [(traps, (430, 616, 726, 904), 578, 760)], (72, 72), (36, 36), 0.24)
    sheet("lantern", [(traps, (844, 556, 1076, 950), 960, 753), (traps, (1228, 556, 1460, 950), 1344, 753)], (72, 112), (36, 56), 0.26)


if __name__ == "__main__":
    build()
