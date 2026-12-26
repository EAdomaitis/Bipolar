#!/usr/bin/env python3
"""Makes everything that shows Kelvin breaking: the cracks a plain hit leaves on him, how he shatters like stained glass,
and how he freezes solid and bursts. Needs Pillow. Run after build_states.py, from the project folder:
python3 tools/build_breaks.py
"""
import math
import random
from collections import deque

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from build_sprites import CELL, FOOT, outlined
from build_states import FIRE, ICE, recolor

SHEETS = ("run", "idle", "rebound", "air", "dash_wall", "shoot", "run_shoot", "slide")
HUES = (225, 345)
# How big the painted Kelvin is made, so he is as tall as the one in the game.
ICE_SCALE, GLASS_SCALE = 0.286, 0.262
ICE_CELL, ICE_FOOT = (160, 144), (80, 136)
CHUNK, PIECE = 56, 40


def cut_out(path):
    """Removes the magenta behind it. White light that shines onto the magenta becomes half see-through white."""
    image = Image.open(path).convert("RGBA")
    wide, high = image.size
    px = image.load()
    behind = [[False] * wide for _ in range(high)]
    todo = deque()
    for y in range(high):
        for x in range(wide):
            r, g, b, _ = px[x, y]
            if g < 95 and r > 205 and b > 205:
                behind[y][x] = True
                px[x, y] = (0, 0, 0, 0)
                todo.append((x, y))
    while todo:
        x, y = todo.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < wide and 0 <= ny < high and not behind[ny][nx]:
                r, g, b, _ = px[nx, ny]
                if r > 222 and b > 222 and g < 243:
                    behind[ny][nx] = True
                    px[nx, ny] = (255, 255, 255, max(0, min(255, round((g - 40) * 255 / 215))))
                    todo.append((nx, ny))
    return image


def shrink(image, scale, hard=True):
    size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
    small = image.convert("RGBa").resize(size, Image.BOX).convert("RGBA")
    if hard:
        small.putalpha(small.getchannel("A").point(lambda v: 255 if v > 150 else v if v > 24 else 0))
    return small


def place(art, box, foot, scale, cell, at):
    """One frame, with the pixel `foot` of the painting standing on `at` of its cell."""
    frame = shrink(art.crop(box), scale)
    out = Image.new("RGBA", cell)
    out.alpha_composite(frame.crop((max(0, -(at[0] - round((foot[0] - box[0]) * scale))), 0, frame.width, frame.height)),
                        (max(0, at[0] - round((foot[0] - box[0]) * scale)), max(0, at[1] - round((foot[1] - box[1]) * scale))))
    return out


def islands(image, least):
    """Every separate thing in a picture: (box, picture of only it), largest first."""
    alpha = image.getchannel("A").point(lambda v: 255 if v > 200 else 0)
    wide, high = image.size
    solid = alpha.load()
    seen = [[False] * wide for _ in range(high)]
    found = []
    for sy in range(high):
        for sx in range(wide):
            if seen[sy][sx] or not solid[sx, sy]:
                continue
            spots, todo = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while todo:
                x, y = todo.popleft()
                spots.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1), (x + 1, y + 1), (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1)):
                    if 0 <= nx < wide and 0 <= ny < high and not seen[ny][nx] and solid[nx, ny]:
                        seen[ny][nx] = True
                        todo.append((nx, ny))
            if len(spots) >= least:
                box = (min(p[0] for p in spots), min(p[1] for p in spots), max(p[0] for p in spots) + 1, max(p[1] for p in spots) + 1)
                only = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
                source, target = image.load(), only.load()
                for x, y in spots:
                    target[x - box[0], y - box[1]] = source[x, y]
                found.append((len(spots), box, only))
    return [(box, only) for _, box, only in sorted(found, key=lambda f: -f[0])]


def put_out(image, middle):
    """Takes away the white star that joins the chunks. The game makes its own light."""
    px = image.load()
    todo, seen = deque([middle]), {middle}
    while todo:
        x, y = todo.popleft()
        px[x, y] = (0, 0, 0, 0)
        for spot in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if spot not in seen and math.dist(spot, middle) < 90 and 0 <= spot[0] < image.width and 0 <= spot[1] < image.height:
                r, g, b, a = px[spot]
                if a and (a < 255 or min(r, g, b) > 238):
                    seen.add(spot)
                    todo.append(spot)


def ice_death():
    """Seven frames, then what is left on the ground. His feet are at ICE_FOOT. The flying chunks are a sheet of their own."""
    art = cut_out("art/source/kelvin_ice_death_v01.png")
    wide, high = art.width / 4, art.height / 2
    sheet = Image.new("RGBA", (ICE_CELL[0] * 8, ICE_CELL[1]))
    middles = (194, 180, 180, 180, 179, 179, 177, 180)
    for i, middle in enumerate(middles):
        left, top = round(i % 4 * wide), round(i // 4 * high)
        box = (left, top, round(left + wide), round(top + high))
        if i == 7:
            whole = art.crop(box)
            put_out(whole, (178, 232))
            bits = islands(whole, 60)
            stump = Image.new("RGBA", whole.size)
            chunks = []
            for spot, only in bits:
                if spot[3] > 436:
                    stump.alpha_composite(only, spot[:2])
                else:
                    chunks.append((spot, only))
            holder = Image.new("RGBA", art.size)
            holder.paste(stump, (left, top))
            sheet.alpha_composite(place(holder, box, (left + middle, top + 446), ICE_SCALE, ICE_CELL, ICE_FOOT), (i * ICE_CELL[0], 0))
            loose(chunks, 16, (middle, 446), ICE_SCALE, CHUNK, "ice_chunks")
        else:
            sheet.alpha_composite(place(art, box, (left + middle, top + 445), ICE_SCALE, ICE_CELL, ICE_FOOT), (i * ICE_CELL[0], 0))
    sheet.save("art/sprites/kelvin_ice_death.png")


def loose(found, most, foot, scale, cell, name):
    """Packs separate pieces in one row, and prints where each one's middle was, measured from his feet."""
    sheet = Image.new("RGBA", (cell * most, cell))
    places = []
    for i, (box, only) in enumerate(found[:most]):
        small = shrink(only, scale)
        sheet.alpha_composite(small, (i * cell + (cell - small.width) // 2, (cell - small.height) // 2))
        places.append("Vector2(%d, %d)" % (round(((box[0] + box[2]) / 2 - foot[0]) * scale), round(((box[1] + box[3]) / 2 - foot[1]) * scale)))
    print(name, len(places), ", ".join(places))
    sheet.save("art/sprites/%s.png" % name)


def shatter():
    """Four frames in his usual cell, and eighteen loose pieces: rows of face, hair and so on, as painted."""
    art = cut_out("art/source/kelvin_shatter_v01.png")
    wide, high = art.width / 4, art.height / 2
    frames = Image.new("RGBA", (CELL[0] * 4, CELL[1]))
    for i, middle in enumerate((205, 205, 203, 193)):
        left = round(i * wide)
        one = place(art, (left, 0, round(left + wide), round(high)), (left + middle, 440), GLASS_SCALE, CELL, FOOT)
        frames.alpha_composite(outlined(one) if i < 3 else one, (i * CELL[0], 0))
    pieces = Image.new("RGBA", (PIECE * 18, PIECE))
    count = 0
    for cell in (1, 2, 3):
        left, top = round(cell * wide), round(high)
        found = islands(art.crop((left, top, round(left + wide), art.height)), 900)
        assert len(found) == 6, len(found)
        found.sort(key=lambda f: (round((f[0][1] + f[0][3]) / 2 / 140), f[0][0]))
        for _, only in found:
            small = outlined(padded(shrink(only, GLASS_SCALE * 0.8), 1))
            pieces.alpha_composite(small, (count * PIECE + (PIECE - small.width) // 2, (PIECE - small.height) // 2))
            count += 1
    for name, sheet in (("kelvin_shatter", frames), ("kelvin_pieces", pieces)):
        sheet.save("art/sprites/%s.png" % name)
        recolor(sheet, ICE, HUES).save("art/sprites/%s_ice.png" % name)
        recolor(sheet, FIRE, HUES).save("art/sprites/%s_fire.png" % name)


def padded(image, by):
    out = Image.new("RGBA", (image.width + by * 2, image.height + by * 2))
    out.paste(image, (by, by))
    return out


# The cracks, on a body standing straight: across from its middle (-1 to 1) and down from the hair (0) to the boots (1).
# Each is a jagged line that starts on another one, or at the star in his chest. The star is where he was struck.
STAR = (0.12, 0.44)
CRACKS = (
    (STAR, (0.02, 0.38), (0.10, 0.31), (-0.02, 0.26), (0.10, 0.19), (0.02, 0.12)),
    ((0.10, 0.19), (0.26, 0.21), (0.34, 0.26)),
    (STAR, (-0.12, 0.43), (-0.24, 0.47), (-0.40, 0.45), (-0.56, 0.51), (-0.66, 0.49)),
    ((-0.24, 0.47), (-0.30, 0.53), (-0.26, 0.58)),
    (STAR, (0.26, 0.40), (0.36, 0.44), (0.50, 0.41), (0.66, 0.45)),
    (STAR, (0.04, 0.50), (0.12, 0.56), (-0.02, 0.62), (-0.06, 0.69), (-0.20, 0.74), (-0.18, 0.82), (-0.30, 0.89), (-0.28, 0.97)),
    ((0.12, 0.56), (0.24, 0.61), (0.20, 0.69), (0.34, 0.76), (0.30, 0.85), (0.42, 0.93)),
    ((-0.02, 0.62), (0.08, 0.67), (0.04, 0.74)),
)


def body_line(frame):
    """Where the middle of his body is on each row: (x at the hair, x at the boots, top, bottom, half width)."""
    alpha = frame.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    left, top, right, bottom = alpha.getbbox()
    px = frame.load()
    xs, ys = [], []
    for y in range(top, bottom):
        # His suit is the darkest thing about him. The scarf and the hair are light.
        row = [x for x in range(left, right) if px[x, y][3] > 128 and sum(px[x, y][:3]) < 330]
        for x in row:
            xs.append(x)
            ys.append(y)
    n = len(xs)
    mx, my = sum(xs) / n, sum(ys) / n
    slope = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / max(sum((y - my) ** 2 for y in ys), 1)
    slope = max(-0.7, min(0.7, slope))
    return mx + slope * (top - my), mx + slope * (bottom - my), top, bottom, 24.0


def crack_frame(frame):
    """Red: when this part appears, spreading from the star. Green: how bright. Alpha: how solid."""
    out = Image.new("RGBA", CELL)
    if frame.getbbox() is None:
        return out
    at_top, at_bottom, top, bottom, half = body_line(frame)
    small = bottom - top < 74  # Curled up or low: the cracks would crowd.

    def spot(p):
        return (at_top + (at_bottom - at_top) * p[1] + p[0] * half, top + (bottom - top) * p[1])

    rows = {"rim": Image.new("L", CELL), "core": Image.new("L", CELL), "when": Image.new("L", CELL, 255)}
    rim, core, when = (ImageDraw.Draw(rows[k]) for k in ("rim", "core", "when"))
    star = spot(STAR)
    for number, line in enumerate(CRACKS):
        if small and number in (3, 7):
            continue
        points = [spot(p) for p in line]
        parts = len(points) - 1
        for i, (a, b) in enumerate(zip(points, points[1:])):
            near = math.dist(a, star) / 62
            late = max(0, min(250, round(near * 250)))
            fat = 2 if i == 0 and number in (0, 2, 4, 5) else 1
            rim.line([a, b], fill=255, width=3 if i < parts - 1 or fat == 2 else 2)
            core.line([a, b], fill=255, width=fat)
            when.line([a, b], fill=late, width=fat + 6)
    for k in range(8):
        way, long = math.tau * k / 8 + 0.35, 7 if k % 2 == 0 else 4
        tip = (star[0] + math.cos(way) * long, star[1] + math.sin(way) * long)
        rim.line([star, tip], fill=255, width=3)
        core.line([star, tip], fill=255, width=1)
        when.line([star, tip], fill=0, width=8)
    # Only on him, and never on his outline.
    inside = frame.getchannel("A").point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(5))
    alpha = ImageChops.multiply(rows["rim"], inside)
    return Image.merge("RGBA", (rows["when"], rows["core"], Image.new("L", CELL), alpha))


def cracks():
    for name in SHEETS:
        art = Image.open("art/sprites/kelvin_%s.png" % name).convert("RGBA")
        sheet = Image.new("RGBA", art.size)
        for i in range(art.width // CELL[0]):
            box = (i * CELL[0], 0, (i + 1) * CELL[0], CELL[1])
            sheet.paste(crack_frame(art.crop(box)), box[:2])
        sheet.save("art/sprites/kelvin_cracks_%s.png" % name)


if __name__ == "__main__":
    ice_death()
    shatter()
    cracks()
