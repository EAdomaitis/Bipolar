"""The Experimental Arena's challenges. Each gives the player a few settings to change, and cannot be finished without
changing them. Run with: PYTHONPATH=tools python3 tools/worlds/arena.py
The arena's own room and the slide room are free play, and are written by hand."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
THICK = 150
SKY = -900


class Course:
    """Ground and drops, always from left to right."""

    def __init__(self, id, name, dials, start=60, top=-420):
        self.id, self.x, self.y = id, 0, 0
        self.data = {"name": name, "theme": "astral_ruins", "spawn": [start, 0], "goal": [0, 0], "bounds": [0, top, 0, THICK],
                     "dials": [{"key": k, "from": a, "to": b} for k, a, b in dials],
                     "solids": [], "platforms": [], "checkpoints": [[start, 0]], "targets": [], "pieces": [], "crystals": [], "signs": []}

    def ground(self, wide, crystal=None):
        self.data["solids"].append([self.x, self.y, wide, THICK - self.y])
        if crystal:
            self.data["crystals"].append([self.x + crystal, self.y, 28])
        self.x += wide
        return self

    def drop(self, wide, up=0):
        """Open void. `up` is how much higher the far side is."""
        self.data["pieces"].append({"kind": "void", "box": [self.x, 40, wide, THICK - 56]})
        self.data["solids"].append([self.x, THICK - 16, wide, 16])
        self.x += wide
        self.y -= up
        return self

    def roof(self, x, wide, bottom):
        self.data["solids"].append([x, SKY, wide, bottom - SKY])

    def checkpoint(self, x):
        self.data["checkpoints"].append([x, self.y])

    def sign(self, x, y, text):
        self.data["signs"].append([x, y, text])

    def moth(self, x, y):
        self.data["targets"].append({"type": "float", "at": [x, y]})

    def write(self, goal, end=None):
        self.data["goal"] = goal
        self.data["bounds"][2] = end or self.x
        with open(os.path.join(ROOT, "data", "levels", self.id + ".json"), "w") as f:
            f.write("{\n" + ",\n".join(" %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in self.data.items()) + "\n}\n")
        print(self.id, self.x)


def moonwalk():
    c = Course("arena_moonwalk", "Moonwalk", [("rise_time", 0.2, 0.8), ("fall_multiplier", 0.3, 2.0)], start=100)
    c.ground(150, 30)
    c.sign(330, -190, "HOLD RIGHT AND JUMP")
    c.drop(440).ground(150, 110)
    c.checkpoint(c.x - 90)
    c.drop(470).ground(170, 40)
    c.checkpoint(c.x - 100)
    c.sign(c.x + 300, -200, "NOW SPRINT")
    c.drop(640).ground(260, 200)
    c.write([c.x - 90, 0])


def long_and_low():
    c = Course("arena_low", "Long and Low", [("jump_height", 24, 120), ("rise_time", 0.2, 0.8)], start=100)
    c.ground(170, 30)
    a = c.x - 40
    c.drop(330).ground(260, 80)
    c.checkpoint(c.x - 130)
    c.drop(330).ground(260, 40)
    c.checkpoint(c.x - 130)
    c.drop(440).ground(60)
    c.roof(a, c.x - 20 - a, -66)
    c.ground(220, 170)
    c.sign(90, -120, "MIND YOUR HEAD")
    c.write([c.x - 100, 0])


def rubber():
    c = Course("arena_rubber", "Rubber", [("bounce", 0.0, 1.5)], start=360, top=-1050)
    c.drop(200).ground(320, 40).drop(400)
    c.data["platforms"] += [[430, -220, 130], [180, -450, 130], [430, -690, 130]]
    c.sign(360, -110, "JUMP ONCE. THEN LET IT BUILD")
    c.write([495, -690])


def flap():
    c = Course("arena_flap", "Flap", [("extra_jumps", 0, 9), ("jump_height", 24, 100)], start=80, top=-420)
    c.ground(130, 30)
    c.sign(330, -230, "KEEP TAPPING JUMP")
    # How high each opening's floor is.
    for sill in (0, -95, -25, -130):
        c.drop(480)
        c.data["solids"].append([c.x, sill, 44, THICK - sill])
        c.roof(c.x, 44, sill - 120)
        c.data["checkpoints"].append([c.x + 22, sill])
        c.x += 44
    c.drop(480).ground(240, 190)
    c.write([c.x - 100, 0])


def drag_race():
    c = Course("arena_race", "Drag Race", [("sprint_speed", 200, 600), ("jump_height", 24, 120)], start=200)
    c.ground(760, 90)
    c.sign(200, -120, "YOUR SPRINT IS TOO SLOW")
    for wide, land in ((170, 420), (210, 380), (150, 300), (230, 460), (190, 360), (250, 420)):
        c.drop(wide).ground(land, land - 60)
    c.data["checkpoints"] = [[200, 0]]
    c.data["pieces"].append({"kind": "avalanche", "from": -260, "speed": 505, "starts": 260, "to": c.x - 330})
    c.ground(260, 200)
    c.write([c.x - 100, 0])


def slingshot():
    c = Course("arena_sling", "Slingshot", [("rebound_speed", 200, 900), ("rebound_glide", 0.0, 0.4)], start=70, top=-900)
    c.ground(130, 25)
    c.moth(200, -70)
    c.sign(330, -190, "AIM UP AND RIGHT")
    c.drop(760, 180).ground(330, 60)
    c.checkpoint(c.x - 230)
    # A tunnel so low that only a straight launch fits.
    c.moth(c.x + 40, c.y - 45)
    start = c.x + 70
    c.drop(520).ground(170, 120)
    c.roof(start, 430, c.y - 75)
    c.checkpoint(c.x - 70)
    c.moth(c.x - 20, c.y - 75)
    c.sign(c.x - 120, c.y - 150, "NOW STRAIGHT UP")
    c.y -= 480
    c.ground(380, 310)
    c.write([c.x - 70, c.y])


def change_of_mind():
    c = Course("arena_mind", "Change of Mind", [("jump_height", 24, 200), ("rise_time", 0.2, 0.8), ("bounce", 0.0, 1.5)], start=100, top=-900)
    c.ground(160, 30)
    c.sign(120, -130, "NO ONE SETTING WILL DO.\\nCHANGE AS YOU GO".replace("\\n", "\n"))
    c.drop(440, 120).ground(240, 60)
    c.checkpoint(c.x - 170)
    a = c.x - 40
    c.drop(330).ground(60)
    c.roof(a, c.x - 20 - a, c.y - 66)
    c.ground(560, 200)
    c.checkpoint(c.x - 470)
    c.sign(c.x - 250, c.y - 110, "UP")
    c.data["platforms"] += [[c.x - 180, c.y - 260, 150]]
    c.write([c.x - 105, c.y - 260])


for make in (moonwalk, long_and_low, rubber, flap, drag_race, slingshot, change_of_mind):
    make()
