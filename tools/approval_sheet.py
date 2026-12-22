"""One picture with every art decision waiting on SpankyMcCracken. Edit ITEMS each round.
Run: python3 tools/approval_sheet.py <out.png> <picture for each item, in order...>"""
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
EXAMPLE = '"1 yes, 2 yes, 3 no drone"'
ITEMS = [
    "Ice State and Fire State Kelvin, and how he changes: OK?",
    "Frost Citadel without the tree: is this icy enough for now?",
    "You picked the moth for the Wilds. Do you also want a drone? If so, which?",
]


def font(size):
    return ImageFont.truetype(FONT, size)


pictures = [Image.open(p).convert("RGB") for p in sys.argv[2:]]
pictures = [p.resize((1840, round(p.height * 1840 / p.width)), Image.NEAREST) for p in pictures]
sheet = Image.new("RGB", (1920, 170 + sum(p.height + 90 for p in pictures)), "#130d24")
draw = ImageDraw.Draw(sheet)
draw.text((40, 28), "ART WAITING FOR YOUR OK", font=font(52), fill="#fbf6ff")
draw.text((40, 94), "Reply in chat, for example:  " + EXAMPLE, font=font(30), fill="#ffd36b")
y = 160
for i, (question, picture) in enumerate(zip(ITEMS, pictures, strict=True)):
    draw.text((40, y), str(i + 1), font=font(38), fill="#ffd36b")
    draw.text((84, y + 5), question, font=font(32), fill="#fbf6ff")
    sheet.paste(picture, (40, y + 56))
    y += picture.height + 90
sheet.save(sys.argv[1])
print(sheet.size)
