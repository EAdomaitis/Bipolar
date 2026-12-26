"""One-Room Riddles: nine puzzles that each fit on one screen, 640 by 360.

PYTHONPATH=tools python3 tools/worlds/puzzles.py
The floor is at 0 and up is negative. A shot flies 20 above his feet. "/" sends a shot going right up, and one
going left down. A lean of "\\" does the opposite. How the bot solves them is in tools/level_bot.gd.
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIDE, TOP, LOW = 640, -300, 60


class Room:
    def __init__(self, id, name, theme, spawn=60, goal=600, floor=True):
        self.id = id
        self.data = {"name": name, "theme": theme, "spawn": [spawn, 0], "goal": [goal, 0], "bounds": [0, TOP, WIDE, LOW],
                     "solids": [[-16, TOP - 16, 16, 392], [WIDE, TOP - 16, 16, 392], [-16, TOP - 16, WIDE + 32, 16]],
                     "platforms": [], "ice_walls": [], "checkpoints": [[spawn, 0]], "targets": [], "enemies": [], "pieces": [],
                     "crystals": [], "signs": []}
        if floor:
            self.solid(0, 0, WIDE, LOW)

    def solid(self, x, y, w, h):
        self.data["solids"].append([x, y, w, h])

    def platform(self, x, y, w):
        self.data["platforms"].append([x, y, w])

    def piece(self, kind, **more):
        self.data["pieces"].append({"kind": kind, **more})

    def switch(self, x, y, stays=0, needs=""):
        self.piece("switch", at=[x, y], link="a", stays=stays, needs=needs)

    def door(self, x, high=130, floor=0, **more):
        """A gate with stone above it, all the way to the top."""
        self.piece("gate", box=[x, floor - high, 16, high], link="a", **more)
        self.solid(x - 8, TOP, 32, floor - high - TOP)

    def mirror(self, x, y, lean, hangs=False):
        self.piece("mirror", at=[x, y], lean=lean, **({"hangs": True} if hangs else {}))
        if hangs:
            self.solid(x - 20, TOP, 40, y - 20 - TOP)

    def moth(self, x, y, element):
        self.data["targets"].append({"type": "float", "at": [x, y], "element": element, "look": "moth"})

    def sign(self, x, y, text):
        self.data["signs"].append([x, y, text])

    def crystals(self, *spots):
        self.data["crystals"] += [[x, y, size] for x, y, size in spots]

    def write(self):
        data = {k: v for k, v in self.data.items() if v != []}
        rows = []
        for key, value in data.items():
            if isinstance(value, list) and value and isinstance(value[0], (list, dict)):
                rows.append(' "%s": [\n%s\n ]' % (key, ",\n".join("  " + json.dumps(v) for v in value)))
            else:
                rows.append(' "%s": %s' % (key, json.dumps(value)))
        open(os.path.join(ROOT, "data/levels/%s.json" % self.id), "w").write("{\n" + ",\n".join(rows) + "\n}\n")
        print(self.id)


def both_ways():
    """One mirror sends shots up from one side and down from the other."""
    r = Room("puzzle_both_ways", "Both Ways", "luminous_wilds")
    r.sign(120, -110, "ONE MIRROR, TWO SIDES")
    r.platform(195, -75, 95)
    r.platform(350, -75, 95)
    r.mirror(320, -95, "/")
    r.switch(320, -225)
    r.switch(320, -22)
    # Stone cups, so neither switch can be shot from the side.
    for x in (284, 342):
        r.solid(x, -48, 14, 48)
        r.solid(x, TOP, 14, 100)
    r.door(510)
    r.crystals((30, 0, 30), (470, 0, 26))
    r.write()


def in_a_line():
    """Small shots stop at the first switch. A charged bolt goes through them all."""
    r = Room("puzzle_in_a_line", "Three Deep", "luminous_wilds")
    r.sign(110, -130, "THREE LIGHTS, ONE LINE")
    r.solid(230, -100, 250, 66)
    for x in (275, 350, 425):
        r.switch(x, -17, 3.2)
    r.platform(150, -52, 62)
    r.door(400, 110, -100)
    r.solid(480, -100, 16, 100)
    r.crystals((30, 0, 34), (540, 0, 28))
    r.write()


def friendly_fire():
    """No fire anywhere, except what the drone throws."""
    r = Room("puzzle_friendly_fire", "Friendly Fire", "frost_citadel")
    r.sign(120, -120, "ONLY FIRE MELTS ICE.\\nWHO HERE HAS FIRE?".replace("\\n", "\n"))
    r.data["enemies"].append({"kind": "drone", "at": [350, -32], "roam": 40, "returns": True})
    r.data["ice_walls"].append([520, 0])
    r.solid(496, TOP, 48, 200)
    r.crystals((30, 0, 30), (450, 0, 26), (575, 0, 22))
    r.write()


def outrun_it():
    """The switch that opens the second door shuts the first. Be through before the shot gets there."""
    r = Room("puzzle_outrun_it", "Outrun It", "astral_ruins", 130)
    r.sign(150, -120, "ONE OPENS, ONE SHUTS")
    r.mirror(40, -20, "\\")
    r.mirror(40, -240, "/", True)
    r.switch(455, -240, 5)
    r.solid(262, -224, 230, 94)
    r.solid(480, TOP, 32, 170)
    r.piece("gate", box=[270, -130, 16, 130], link="a", shut=True)
    r.piece("gate", box=[488, -130, 16, 130], link="a")
    r.crystals((210, 0, 30), (380, 0, 34), (560, 0, 22))
    r.write()


def hold_still():
    """The way up is the thing that is trying to burn him."""
    r = Room("puzzle_hold_still", "Hold Still", "frost_citadel", 50)
    r.data["goal"] = [600, -128]
    r.sign(120, -150, "IT IS IN YOUR WAY.\nCOULD IT BE IN THE RIGHT PLACE?")
    r.moth(130, -84, "ice")
    # Thin, and just out of reach from the ground, so no wall jump off its edge.
    r.platform(440, -128, 60)
    r.solid(500, -128, 140, 12)
    r.data["enemies"].append({"kind": "drone", "at": [340, -34], "roam": 70, "returns": True})
    r.crystals((30, 0, 26), (500, 0, 34))
    r.write()


def burning_bridges():
    """The shot that opens the gate burns the only bridge on its way. Fire it from the far side."""
    r = Room("puzzle_burning_bridges", "Burning Bridges", "ember_sanctum", 40, 612, False)
    r.solid(0, 0, 180, LOW)
    r.solid(470, 0, 170, LOW)
    r.sign(110, -165, "THINK BEFORE YOU LIGHT IT")
    r.piece("lantern", at=[92, -30], every=3, full=True)
    r.platform(118, -75, 62)
    r.platform(476, -75, 62)
    r.piece("vine", box=[178, 0, 294], link="")
    r.mirror(325, -95, "\\", True)
    r.switch(325, 28, 0, "fire")
    r.piece("void", box=[180, 34, 290, 26])
    r.piece("portal", a=[555, -95], a_way="left", b=[7, -95], b_way="right", hue=0.55, small=True)
    r.door(570, 65)
    r.crystals((20, 0, 24),)
    r.write()


def hot_and_cold():
    """From Flow either moth is safe, and the next must undo it. Every second row has no choice, so it is planned backwards."""
    r = Room("puzzle_hot_and_cold", "Hot and Cold", "ember_sanctum", 50, 610, False)
    r.solid(0, 0, 140, LOW)
    r.solid(510, 0, 130, LOW)
    r.sign(150, -225, "TWO STEPS FROM PURPLE IS DEADLY.\nARRIVE ON FIRE.")
    rows = (("ice", "fire"), ("ice", "ice"), ("ice", "fire"), ("fire", "fire"), ("ice", "fire"))
    for x, (high, low) in zip((180, 254, 328, 402, 476), rows):
        r.moth(x, -160, high)
        r.moth(x, -68, low)
    r.piece("void", box=[140, 30, 370, 30])
    r.data["ice_walls"].append([560, 0])
    r.solid(536, TOP, 48, 200)
    r.crystals((25, 0, 28),)
    r.write()


def one_shot():
    """Four lights that will not stay on, and one place to stand where a single bolt finds them all."""
    r = Room("puzzle_one_shot", "One Shot", "astral_ruins", 60)
    r.sign(265, -120, "ALL FOUR AT ONCE")
    r.mirror(400, -20, "\\")
    r.switch(400, -135, 2.2)
    r.mirror(400, -245, "\\", True)
    r.switch(285, -245, 2.2)
    r.mirror(160, -245, "/", True)
    r.switch(160, -130, 2.2)
    r.piece("portal", a=[160, -7], a_way="up", b=[7, -185], b_way="right", hue=0.8, small=True)
    r.switch(70, -185, 2.2)
    r.door(500)
    r.crystals((30, 0, 26), (270, 0, 32), (560, 0, 22))
    r.write()


def last_light():
    """Purple, then ice, then fire comes naturally, and the blue light is out by then. It has to be lit last, so he starts with fire."""
    r = Room("puzzle_last_light", "Last Light", "the_equinox", 150)
    r.sign(200, -150, "THREE LIGHTS, THREE STATES.\nLIGHT THE SHORTEST ONE LAST")
    r.piece("lantern", at=[40, -30], every=3, full=True)
    r.moth(205, -84, "ice")
    r.moth(370, -84, "ice")
    r.switch(450, -20, 7, "fire")
    r.switch(487, -20, 5, "flow")
    r.switch(524, -20, 1.6, "ice")
    r.door(565)
    r.crystals((100, 0, 26), (290, 0, 30), (612, 0, 22))
    r.write()


for build in (both_ways, in_a_line, friendly_fire, outrun_it, hold_still, burning_bridges, hot_and_cold, one_shot, last_light):
    build()
