#!/usr/bin/env python3
"""Turns approved green-screen art into transparent game sprites. Needs Pillow.

Sprites are made at 2 pixels per game pixel, so they are sharp in a 1280x720 window.
Run from the project folder: python3 tools/build_sprites.py
"""
from PIL import Image, ImageFilter

CELL = (128, 112)   # Kelvin's frame size; his feet are at x 64, y 104
FOOT = (64, 104)
RIM = (122, 92, 196)  # thin light edge that keeps Kelvin's dark suit visible


def cut_out(path):
    """Remove the green background, and green spill along the outline."""
    image = Image.open(path).convert("RGBA")
    pixels = []
    for r, g, b, a in image.getdata():
        if g > 110 and g > r * 1.4 and g > b * 1.4:
            pixels.append((0, 0, 0, 0))
        else:
            pixels.append((r, min(g, max(r, b)) if g > r and g > b * 1.15 else g, b, a))
    image.putdata(pixels)
    return image


def shrink(image, scale):
    """Average down with alpha handled properly, then make edges hard again."""
    size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
    small = image.convert("RGBa").resize(size, Image.BOX).convert("RGBA")
    small.putalpha(small.getchannel("A").point(lambda v: 255 if v > 110 else 0))
    return small


def strip(source, target, frames, scale):
    """frames: a list of (crop box, foot x, foot y) in source pixels, and a scale of its own if it needs one."""
    art = cut_out("art/source/" + source)
    sheet = Image.new("RGBA", (CELL[0] * len(frames), CELL[1]))
    usual = scale
    for i, (box, foot_x, foot_y, *own) in enumerate(frames):
        scale = own[0] if own else usual
        frame = shrink(art.crop(box), scale)
        at = (i * CELL[0] + FOOT[0] - round((foot_x - box[0]) * scale), FOOT[1] - round((foot_y - box[1]) * scale))
        clipped = frame.getbbox()
        assert at[0] + clipped[0] >= i * CELL[0] and at[0] + clipped[2] <= (i + 1) * CELL[0], "frame too wide"
        assert at[1] + clipped[1] >= 0, "frame too tall"
        sheet.alpha_composite(frame, (max(at[0], 0), max(at[1], 0)), (max(-at[0], 0), max(-at[1], 0)))
    outlined(sheet).save("art/sprites/" + target)


def outlined(sheet):
    rim = Image.new("RGBA", sheet.size, RIM)
    rim.putalpha(sheet.getchannel("A").filter(ImageFilter.MaxFilter(3)))
    rim.alpha_composite(sheet)
    return rim


# Poses that do not sit at the usual spot in their cell: the pixel that goes on his feet.
# Wall poses are moved so his hand and boot touch the wall, which is 8 game pixels from his middle.
SPOTS = {
    "dash_wall": {0: (190, 421), 1: (188, 421), 2: (188, 421), 3: (228, 421), 4: (254, 944), 5: (254, 944), 6: (180, 944), 7: (188, 944)},
    "slide": {0: (198, 413), 1: (173, 413), 2: (173, 413), 3: (173, 413), 4: (230, 914), 5: (230, 914), 6: (188, 930), 7: (200, 930)},
    "shoot": {0: (194, 441), 1: (198, 441), 2: (196, 430), 3: (196, 444), 4: (190, 918), 5: (190, 918), 6: (106, 922), 7: (170, 922)},
}


# The shooting sheet was drawn a little small. These match each pose to the one it interrupts.
SIZES = {"shoot": {2: 1.10, 3: 1.06, 6: 1.04, 7: 1.12}}


def standing_shots():
    """Kelvin standing exactly as in his idle, with the shooting arm in place of the one at his side."""
    sheet = Image.open("art/sprites/kelvin_shoot.png").convert("RGBA")
    idle = Image.open("art/sprites/kelvin_idle.png").convert("RGBA")
    arm = bare(sheet.crop((72, 48, 98, 64)))
    for i, kick in enumerate((0, 3)):
        body = bare(idle.crop((0, 0, CELL[0], CELL[1])))
        body.paste((0, 0, 0, 0), (72, 53, 84, 79))
        body.alpha_composite(arm.crop((kick, 0, arm.width, arm.height)), (72, 40))
        sheet.paste(outlined(body), (i * CELL[0], 0))
    sheet.save("art/sprites/kelvin_shoot.png")


def bare(image):
    """Without its thin light edge."""
    image.putdata([(0, 0, 0, 0) if p[:3] == RIM else p for p in image.getdata()])
    return image


def moves(name):
    frames = []
    for i in range(8):
        left, top = (i % 4) * 384, i // 4 * 512
        x, y = SPOTS.get(name, {}).get(i, (188, (444, 952)[i // 4]))
        frames.append(((left, top, left + 384, top + 512), left + x, y, 80 / 396 * SIZES.get(name, {}).get(i, 1.0)))
    strip("kelvin_flow_%s_v01.png" % name, "kelvin_%s.png" % name, frames, 80 / 396)


def main():
    # Run: 8 frames, 4 per row. Each row keeps its own ground line.
    run = []
    for i in range(8):
        left, row = (i % 4) * 384, i // 4
        run.append(((left, row * 512, left + 384, row * 512 + 512), left + 188, (444, 952)[row]))
    strip("kelvin_balance_run_v02.png", "kelvin_run.png", run, 80 / 396)
    idle = [((i * 543, 0, i * 543 + 543, 724), i * 543 + x, 688) for i, x in enumerate((300, 302, 302, 300))]
    strip("kelvin_balance_idle_v01.png", "kelvin_idle.png", idle, 96 / 660)
    # Rebound: coil, then launch. Exploration art standing in until final poses are made.
    # Each is placed so its middle sits where Kelvin's body is in the game.
    poses = [((1040, 100, 1510, 600), 1275, 640), ((1570, 20, 2150, 650), 1850, 610)]
    strip("kelvin_rebound_poses_v01.png", "kelvin_rebound.png", poses, 96 / 588)
    # The Moves batch: every sheet has the run sheet's layout and size.
    for name in ("air", "dash_wall", "shoot", "run_shoot", "slide"):
        moves(name)
    standing_shots()
    # Crystals: columns violet, cyan, pink; rows small, large. Base touches the cell's bottom.
    art = cut_out("art/source/crystals_v01.png")
    sheet = Image.new("RGBA", (3 * 88, 2 * 80))
    for row, (top, bottom, height) in enumerate(((128, 372, 52), (564, 904, 74))):
        for column in range(3):
            cell = art.crop((column * 512, top, column * 512 + 512, bottom))
            piece = shrink(cell.crop(cell.getbbox()), height / (bottom - top))
            sheet.alpha_composite(piece, (column * 88 + 44 - piece.width // 2, row * 80 + 80 - piece.height))
    sheet.save("art/sprites/crystals.png")
    # Rebound target: design E, chosen by SpankyMcCracken.
    ring = cut_out("art/source/rebound_targets_v01.png").crop((576, 540, 976, 960))
    ring = ring.crop(ring.getbbox())
    shrink(ring, 56 / max(ring.size)).resize((56, 56), Image.NEAREST).save("art/sprites/rebound_target.png")


if __name__ == "__main__":
    main()
