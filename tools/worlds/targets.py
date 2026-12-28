"""Break the Targets: seven small rooms that end when the last target shatters.

PYTHONPATH=tools python3 tools/worlds/targets.py
The floor is at 0 and up is negative. A target at floor height minus 20 is level with his shots.
How the bot plays them is in tools/level_bot.gd.
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class Room:
    def __init__(self, id, name, theme, width, top, spawn=80):
        self.id = id
        self.data = {"name": name, "theme": theme, "spawn": [spawn, 0], "bounds": [0, top, width, 96],
                     "solids": [[0, 0, width, 96], [-16, top - 200, 16, 296 - top], [width, top - 200, 16, 296 - top]],
                     "platforms": [], "ice_walls": [], "thorns": [], "checkpoints": [[spawn, 0]], "targets": [], "pieces": [],
                     "crystals": [], "signs": [], "climates": []}

    def target(self, x, y, **more):
        self.data["pieces"].append({"kind": "bullseye", "at": [x, y], "breaks": True, **more})

    def anchor(self, x, y):
        """A target that stays. Ice charges burst on it, and the breakable ones hang along its slants."""
        self.data["pieces"].append({"kind": "bullseye", "at": [x, y]})

    def line(self, y, *xs, **more):
        for x in xs:
            self.target(x, y, **more)

    def piece(self, kind, **more):
        self.data["pieces"].append({"kind": kind, **more})

    def hanging_mirror(self, x, y, lean):
        """A mirror on a pillar that comes down from the top of the room."""
        self.piece("mirror", at=[x, y], lean=lean, hangs=True)
        top = self.data["bounds"][1]
        self.data["solids"].append([x - 20, top, 40, y - 20 - top])

    def platform(self, x, y, w):
        self.data["platforms"].append([x, y, w])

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
        path = os.path.join(ROOT, "data/levels/%s.json" % self.id)
        open(path, "w").write("{\n" + ",\n".join(rows) + "\n}\n")
        print(self.id, sum(p.get("breaks", False) for p in self.data["pieces"]), "targets")


def line():
    r = Room("targets_line", "Line Them Up", "luminous_wilds", 900, -400)
    r.sign(190, -90, "BREAK THEM ALL\nHOLD {attack}: ONE BOLT GOES THROUGH A WHOLE LINE")
    r.line(-20, 300, 370, 440)
    r.platform(540, -75, 150)
    r.platform(320, -150, 150)
    r.line(-170, 610, 690, 770)
    r.line(-170, 230, 150)
    r.platform(125, -225, 150)
    r.line(-245, 400, 500)
    r.crystals((40, 0, 28), (720, 0, 34), (850, 0, 26))
    r.write()


def ice():
    r = Room("targets_ice", "Shatter", "frost_citadel", 1180, -330)
    r.sign(200, -130, "TAKE THE COLD")
    r.moth(200, -86, "ice")
    r.moth(630, -60, "ice")
    r.sign(520, -178, "HIT THE MIDDLE ONE WITH AN ICE CHARGE")
    r.anchor(520, -20)
    r.line(-85, 455, 585, needs="ice")
    r.line(-145, 395, 645, needs="ice")
    r.platform(700, -75, 110)
    r.anchor(980, -95)
    r.line(-215, 860, 1100, needs="ice")
    r.line(-155, 920, 1040, needs="ice")
    r.line(-40, 925, 1035, needs="ice")
    r.crystals((60, 0, 30), (330, 0, 24), (760, 0, 34), (1120, 0, 30))
    r.write()


def fire():
    r = Room("targets_fire", "Slow Burn", "ember_sanctum", 1240, -330)
    r.piece("lantern", at=[190, -30], every=4, full=True)
    r.sign(190, -110, "WARM UP\nA TAPPED DASH KEEPS THE FIRE")
    r.data["thorns"].append([330, -112, 32, 112])
    r.data["solids"].append([322, -290, 48, 178])
    r.line(-20, 420, 465)
    r.sign(650, -190, "JUMP WHILE IT BURNS")
    for y in (-25, -54, -83, -110):
        r.target(650, y, needs="fire")
    r.piece("lantern", at=[725, -30], every=4, full=True)
    r.data["ice_walls"].append([800, 0])
    r.data["solids"].append([776, -290, 48, 190])
    r.line(-20, 890, 935)
    r.platform(960, -75, 110)
    r.line(-95, 1140, 1190, needs="fire")
    r.crystals((50, 0, 28), (560, 0, 30), (730, 0, 24), (1080, 0, 34))
    r.write()


def moving():
    r = Room("targets_moving", "Moving Day", "luminous_wilds", 960, -470)
    r.sign(180, -110, "WAIT FOR IT")
    r.target(400, -45, rise=32, every=2.4)
    r.target(500, -45, rise=32, every=3.2)
    r.platform(560, -75, 140)
    r.target(260, -95, across=60, every=3)
    r.target(420, -95)
    r.platform(340, -150, 170)
    r.target(620, -170, rise=36, every=2.6)
    r.target(730, -170, rise=36, every=3.4)
    r.target(790, -170, across=30, every=2.5)
    r.platform(560, -225, 140)
    r.target(430, -245, rise=45, every=2.8)
    r.target(350, -245, rise=45, every=3.6)
    r.target(255, -245, across=30, every=2.2)
    r.crystals((40, 0, 30), (780, 0, 36), (900, 0, 24))
    r.write()


def mirror():
    r = Room("targets_mirror", "Bank Shot", "astral_ruins", 900, -400, 200)
    r.sign(300, -100, "ONE SHOT, THREE MIRRORS")
    r.piece("mirror", at=[440, -20], lean="/")
    for y in (-85, -140, -195):
        r.target(440, y)
    r.hanging_mirror(440, -260, "/")
    r.line(-260, 510, 555, 650)
    r.platform(730, -75, 130)
    r.piece("mirror", at=[600, -95], lean="\\")
    r.platform(555, -75, 90)
    r.target(600, -150)
    r.target(600, -205)
    r.hanging_mirror(700, -260, "\\")
    r.target(700, -190)
    r.target(700, -120)
    # A sealed box that only a shot can enter.
    r.data["solids"] += [[30, -240, 240, 16], [30, -154, 240, 16], [254, -224, 16, 70], [30, -224, 16, 70]]
    # A portal turns heights upside down around its middle. This one is as high as his hand, so shots from the floor fly straight.
    r.piece("portal", a=[24, -20], a_way="right", b=[62, -190], b_way="right", hue=0.55, small=True)
    r.line(-190, 140, 200)
    r.crystals((330, 0, 26), (600, 0, 34), (820, 0, 30))
    r.write()


def every():
    r = Room("targets_all", "Triple Threat", "astral_ruins", 1640, -330)
    r.sign(200, -110, "PURPLE BREAKS FROM FLOW, BLUE FROM ICE, ORANGE FROM FIRE")
    r.line(-20, 310, 370, 430, needs="flow")
    r.moth(570, -86, "ice")
    r.anchor(880, -20)
    r.line(-85, 815, 945, needs="ice")
    r.line(-145, 755, 1005, needs="ice")
    r.piece("lantern", at=[1100, -30], every=4, full=True)
    r.data["thorns"].append([1230, -112, 32, 112])
    r.data["solids"].append([1222, -290, 48, 178])
    r.line(-20, 1320, 1370, needs="fire")
    r.target(1450, -50, needs="fire", rise=34, every=2.6)
    r.target(1550, -95, needs="fire")
    r.crystals((50, 0, 30), (680, 0, 30), (1160, 0, 26), (1600, 0, 34))
    r.write()


def tipping():
    """Winter on one side, a furnace on the other. Each lends him its state, and neither lets him stay."""
    r = Room("targets_tipping", "Tipping Point", "the_equinox", 1320, -360, 660)
    r.sign(660, -150, "COLD ON THE LEFT, HOT ON THE RIGHT\nONE STEP IS POWER. TWO IS TOO MANY")
    r.data["climates"] += [{"kind": "cold", "area": [0, -560, 470, 656], "every": 2.2},
                           {"kind": "hot", "area": [850, -560, 470, 656], "every": 2.2}]
    # Purple in the middle, one line to each side of the ledge.
    r.platform(600, -75, 120)
    r.line(-95, 500, 545, 775, 820, needs="flow")
    # One ice charge from the ledge breaks these four.
    r.platform(330, -75, 90)
    r.anchor(180, -95)
    r.line(-160, 115, 245, needs="ice")
    r.line(-30, 115, 245, needs="ice")
    # A flame has to climb this one, and the last two swing in and out of its reach.
    for y in (-25, -54, -83, -110):
        r.target(1010, y, needs="fire")
    r.target(1200, -55, needs="fire", rise=40, every=2.8)
    r.crystals((40, 0, 34), (430, 0, 24), (890, 0, 24), (1280, 0, 34))
    r.write()


for build in (line, ice, fire, moving, mirror, every, tipping):
    build()
