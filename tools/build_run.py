#!/usr/bin/env python3
"""Makes Kelvin's 24-step run from the approved 8-step art. Needs Pillow.

His head, arms and scarf are the drawn ones. His legs are his own boots, on thighs and shins that move
smoothly between the positions in the drawings, so his feet no longer jump between eight poses.
Run from the project folder, then tools/build_states.py for the other colors: python3 tools/build_run.py
"""
import math
from PIL import Image, ImageDraw

from build_sprites import CELL, FOOT, cut_out, outlined, shrink

STEPS = 24
KEYS = 8
SCALE = 80 / 396
WIDE, TALL, PAD = 384, 512, 60
MIDDLE = 188
GROUND = 444
ROWS = (0, 508)             # the second row of the art stands this much lower
HIP_X = 190
HIP_Y = (295, 300, 300, 270)

# One leg through a whole stride: knee and ankle from the hip, and which way the toes point (degrees, 0 ahead).
# The other leg is half a stride behind.
LEG = (
    ((65, 40), (88, 108), -6),
    ((42, 45), (8, 104), 0),
    ((-4, 56), (-52, 112), 6),
    ((-60, 75), (-110, 102), 104),
    ((-32, 67), (-116, 68), 105),
    ((-14, 54), (-68, 58), 104),
    ((50, 42), (-38, 74), 96),
    ((80, 18), (38, 78), 62),
)
FILL = {"near": (92, 46, 110), "far": (66, 32, 82)}
LINE = (26, 8, 32)


def curve(points, t):
    """A smooth loop through all the points."""
    i, part = int(t) % len(points), t - int(t)
    a, b, c, d = (points[(i + k) % len(points)] for k in (-1, 0, 1, 2))
    return 0.5 * (2 * b + (c - a) * part + (2 * a - 5 * b + 4 * c - d) * part ** 2 + (3 * b - a - 3 * c + d) * part ** 3)


def straight(points, t):
    i, part = int(t) % len(points), t - int(t)
    return points[i] + (points[(i + 1) % len(points)] - points[i]) * part


def limb(draw, a, b, wide_a, wide_b, color):
    ra, rb = wide_a / 2, wide_b / 2
    turn = math.atan2(b[1] - a[1], b[0] - a[0]) + math.pi / 2
    x, y = math.cos(turn), math.sin(turn)
    draw.polygon([(a[0] + x * ra, a[1] + y * ra), (b[0] + x * rb, b[1] + y * rb), (b[0] - x * rb, b[1] - y * rb), (a[0] - x * ra, a[1] - y * ra)], fill=color)
    for (cx, cy), r in ((a, ra), (b, rb)):
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)


def place(canvas, part, pivot, at, degrees, shade):
    """Pastes a part turned around its pivot."""
    size = 2 * max(part.size)
    big = Image.new("RGBA", (size, size))
    big.paste(part, (size // 2 - pivot[0], size // 2 - pivot[1]))
    big = big.rotate(-degrees, Image.NEAREST)
    if shade < 1.0:
        r, g, b, a = big.split()
        big = Image.merge("RGBA", [c.point(lambda v: int(v * shade)) for c in (r, g, b)] + [a])
    canvas.alpha_composite(big, (round(at[0]) - size // 2, round(at[1]) - size // 2))


def leg(canvas, hip, t, side, boot, foot):
    knee, ankle = (tuple(hip[k] + curve([p[j][k] for p in LEG], t) for k in (0, 1)) for j in (0, 1))
    toes = straight([p[2] for p in LEG], t)
    draw = ImageDraw.Draw(canvas)
    # All of the outline first, so none shows across his knee.
    for grow, color in ((14, LINE), (0, FILL[side])):
        limb(draw, hip, knee, 54 + grow, 40 + grow, color)
        limb(draw, knee, ankle, 40 + grow, 30 + grow, color)
    shade = 1.0 if side == "near" else 0.78
    shin = math.degrees(math.atan2(ankle[1] - knee[1], ankle[0] - knee[0]))
    place(canvas, foot, (30, 12), ankle, toes + 6, shade)
    place(canvas, boot, (44, 66), ankle, shin - 72, shade)


def upper(art, i):
    """His body from the belt up, with both arms."""
    left, top = i % 4 * WIDE, ROWS[i // 4]
    body = art.crop((left, top, left + WIDE, top + 500))
    keep = {0: (292, 318, 138), 1: (290, 320, 156), 2: (296, 304, 156), 3: (266, 298, 142)}[i % 4]
    pixels = body.load()
    for y in range(body.height):
        for x in range(WIDE):
            low = keep[1] if x < keep[2] else keep[0]
            if i % 4 == 3 and x > 222:
                low = 256
            if y > low:
                pixels[x, y] = (0, 0, 0, 0)
    return body


def sheet(source, target):
    art = cut_out("art/source/" + source)
    legs = cut_out("art/source/kelvin_balance_run_v02.png")
    boot = legs.crop((234, 340, 306, 412))   # shaft and crest of the leading boot, ankle at 278, 406
    foot = legs.crop((248, 392, 346, 446))   # and its foot
    result = Image.new("RGBA", (CELL[0] * STEPS, CELL[1]))
    for step in range(STEPS):
        t = step * KEYS / STEPS
        key = int(t + 0.34) % KEYS
        hip_y = curve([HIP_Y[k % 4] for k in range(KEYS)], t)
        canvas = Image.new("RGBA", (WIDE + PAD * 2, TALL + PAD * 2))
        hip = (HIP_X + PAD, hip_y + 6 + PAD)
        leg(canvas, (hip[0] - 6, hip[1]), (t + KEYS / 2) % KEYS, "far", boot, foot)
        leg(canvas, hip, t, "near", boot, foot)
        canvas.alpha_composite(upper(art, key), (PAD, PAD + round(hip_y - HIP_Y[key % 4])))
        small = shrink(canvas, SCALE)
        x = step * CELL[0] + FOOT[0] - round((MIDDLE + PAD) * SCALE)
        y = FOOT[1] - round((GROUND + PAD) * SCALE)
        result.alpha_composite(small, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0)))
    outlined(result).save("art/sprites/" + target)


if __name__ == "__main__":
    sheet("kelvin_balance_run_v02.png", "kelvin_run.png")
    sheet("kelvin_flow_run_shoot_v01.png", "kelvin_run_shoot.png")
