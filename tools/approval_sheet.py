"""One picture with every art decision waiting on SpankyMcCracken.
Run: python3 tools/approval_sheet.py <explorations folder> <out.png> <4 world screenshots...>"""
import sys
from PIL import Image, ImageDraw, ImageFont

FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
BACK, PANEL, TEXT, SOFT, GOLD = "#130d24", "#241a3d", "#fbf6ff", "#c3b4e6", "#ffd36b"
WORLDS = ["Luminous Wilds", "Ember Sanctum", "Frost Citadel", "Astral Ruins"]
# number, question, file, background to remove, (columns, rows), Claude's pick
CHOICES = [
    (5, "Rebound target: pick one", "rebound_targets_v01", (0, 255, 0), (3, 2), "C"),
    (6, "Kelvin's rebound poses: OK?", "kelvin_rebound_poses_v01", (0, 255, 0), (4, 1), ""),
    (7, "First drone enemy: pick one", "drone_designs_v01", (0, 255, 0), (4, 1), "A"),
    (8, "Wilds creatures: pick any", "wilds_creatures_v01", (255, 0, 255), (4, 1), "C and D"),
]


def font(size):
    return ImageFont.truetype(FONT, size)


def cut_out(path, key):
    art = Image.open(path).convert("RGB")
    art.thumbnail((1100, 740), Image.NEAREST)
    out = art.convert("RGBA")
    out.putdata([(0, 0, 0, 0) if sum(abs(a - b) for a, b in zip(p, key)) < 190 else (*p, 255) for p in art.getdata()])
    return out


folder, target, shots = sys.argv[1], sys.argv[2], sys.argv[3:7]
sheet = Image.new("RGB", (1920, 1990), BACK)
draw = ImageDraw.Draw(sheet)
draw.text((40, 28), "ART WAITING FOR YOUR OK", font=font(52), fill=TEXT)
draw.text((40, 94), 'Reply in chat, for example:  "1-4 yes, 5C, 6 yes, 7A, 8 C and D"', font=font(30), fill=GOLD)
for i, name in enumerate(WORLDS):
    x, y = 40 + i % 2 * 930, 160 + i // 2 * 500
    shot = Image.open(shots[i]).convert("RGB").resize((910, 512)).crop((0, 40, 910, 470))
    draw.text((x, y), f"{i + 1}", font=font(38), fill=GOLD)
    draw.text((x + 40, y + 6), f"{name}: is this the look?", font=font(30), fill=TEXT)
    sheet.paste(shot, (x, y + 52))
for i, (number, question, file, key, (cols, rows), pick) in enumerate(CHOICES):
    x, y = 40 + i % 2 * 930, 1170 + i // 2 * 405
    draw.text((x, y), str(number), font=font(38), fill=GOLD)
    draw.text((x + 40, y + 6), question, font=font(30), fill=TEXT)
    if pick:
        draw.text((x + 910, y + 10), f"Claude's pick: {pick}", font=font(24), fill=SOFT, anchor="ra")
    draw.rounded_rectangle((x, y + 52, x + 910, y + 385), 14, fill=PANEL)
    art = cut_out(f"{folder}/{file}.png", key)
    for n in range(cols * rows):
        w, h = art.width // cols, art.height // rows
        # Kelvin's scarf reaches into the space on his left, so his boxes start a little earlier.
        left = n % cols * w - (w // 24 if number == 6 else 0)
        cell = art.crop((left, n // cols * h, left + w, (n // cols + 1) * h))
        cell = cell.crop(cell.getbbox())
        across = cols * rows
        room = 910 // across
        cell.thumbnail((room - 24, 240), Image.NEAREST)
        cx = x + room * n + room // 2
        sheet.paste(cell, (cx - cell.width // 2, y + 195 - cell.height // 2), cell)
        draw.text((cx, y + 350), "ABCDEF"[n], font=font(34), fill=GOLD, anchor="mm")
sheet.save(target)
print(target.split("/")[-1], sheet.size)
