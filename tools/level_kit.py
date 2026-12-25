"""Builds level files out of small reusable pieces.

Each piece adds its ground, its dangers and the moves that get past it, so a bot can prove that every level can be
finished. Everything is written facing "forward". After a turn the same pieces run the other way.
A level built here is still a plain data file, and can be changed by hand or by a level editor later.
"""
import json
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FLASK = {"wilds": "void", "ember": "lava", "frost": "water", "astral": "void"}


class Level:
    def __init__(self, id, file, name, theme, y=0, thick=96, pit=None, way=1, wall=520):
        self.id, self.file = id, file
        self.x, self.y, self.d = 80 if way > 0 else 4000, y, way
        self.thick = thick
        self.pit_kind = pit or {"luminous_wilds": "void", "ember_sanctum": "lava", "frost_citadel": "water", "astral_ruins": "void"}[theme]
        self.data = {"name": name, "theme": theme, "spawn": [self.x, y], "goal": [0, 0], "bounds": [0, 0, 0, 0],
                     "solids": [], "platforms": [], "water": [], "ice_walls": [], "thorns": [], "slides": [], "climates": [],
                     "vents": [], "checkpoints": [], "targets": [], "enemies": [], "pieces": [], "crystals": [], "signs": []}
        self.steps = []
        self.rng = random.Random(id)
        # The first ground reaches back past the start.
        self.x -= 80 * way
        self.start = (self.x, y)
        self.tops = [y]
        # How much room there is over the floor, when another floor hangs above it.
        # Where a mirror hangs: the middle of its flat back. Each gets a pillar from the top of the level.
        self.hanging = []
        self.roof = None
        self.solid(-16, -wall, 16, wall + thick)

    # Places, given forward and down from the cursor.
    def at(self, f, u=0):
        return [self.x + self.d * f, self.y + u]

    def box(self, f, u, w, h):
        return [self.x + f if self.d > 0 else self.x - f - w, self.y + u, w, h]

    def keys(self, held):
        return held.replace("f", "r" if self.d > 0 else "l").replace("b", "l" if self.d > 0 else "r")

    def solid(self, f, u, w, h):
        self.data["solids"].append(self.box(f, u, w, h))
        self.tops.append(self.y + u)

    def platform(self, f, u, w):
        self.data["platforms"].append(self.box(f, u, w, 8)[:3])

    def move(self, f, u=0):
        self.x += self.d * f
        self.y += u
        self.tops.append(self.y)

    # Bot moves.
    def go(self, f, held="s"):
        self.steps.append(["go", self.x + self.d * f, held])

    def do(self, verb, *rest):
        self.steps.append([verb, *[self.keys(r) if isinstance(r, str) and verb in ("jump", "land", "wait", "grab", "charge", "slide", "state", "tap") and r not in ("ice", "fire", "flow") else r for r in rest]])

    # Things.
    def checkpoint(self, f=30):
        self.data["checkpoints"].append(self.at(f))

    def sign(self, f, text, u=-120):
        self.data["signs"].append(self.at(f, u) + [text])

    def moth(self, f, u, element):
        self.data["targets"].append({"type": "float", "at": self.at(f, u), "element": element, "look": "moth"})

    def enemy(self, kind, f, u, roam=50, **more):
        self.data["enemies"].append({"kind": kind, "at": self.at(f, u), "roam": roam, **more})
        return len(self.data["enemies"]) - 1

    def piece(self, kind, **more):
        self.data["pieces"].append({"kind": kind, **more})
        return len(self.data["pieces"]) - 1

    def climate(self, kind, f, u, w, h, every=5.0):
        self.data["climates"].append({"area": self.box(f, u, w, h), "kind": kind, "every": every})

    def hazard(self, f, w, kind=None, deep=0):
        """A pit of whatever this world has. Its bottom is stone, so floors can sit under each other."""
        kind = kind or self.pit_kind
        if kind == "water":
            self.data["water"].append(self.box(f, deep, w, self.thick - 16))
        else:
            self.piece(kind, box=self.box(f, 26 + deep, w, self.thick - 42))
        self.solid(f, self.thick - 16 + deep, w, 16)

    # Ground.
    def ground(self, w, grow=True):
        self.solid(0, 0, w, self.thick)
        if grow and w >= 150:
            for _ in range(int(w // 260) + 1):
                self.data["crystals"].append(self.at(self.rng.randint(20, w - 20)) + [self.rng.choice([22, 26, 30])])
        self.move(w)

    def pit(self, w, kind=None, up=0):
        """One sprint jump. `up` is how much lower (+) or higher (-) the far side is."""
        self.hazard(0, w, kind)
        self.go(-14)
        self.do("jump", "fs", 22)
        self.move(w, up)

    def ledges(self, w, spots, kind=None, up=0):
        """A wide pit with ledges: (forward, height, width) each."""
        self.hazard(0, w, kind)
        self.go(-14)
        for f, u, wide in spots:
            self.platform(f - wide / 2, u, wide)
            self.do("hop", self.x + self.d * f)
        self.do("hop", self.x + self.d * (w + 30))
        self.move(w, up)

    def cracks(self, count, w=90, gap=0, hold=0.5):
        """A pit crossed on ground that breaks."""
        total = count * w + (count - 1) * gap
        self.hazard(0, total)
        for i in range(count):
            self.piece("crack", box=self.box(i * (w + gap), 0, w, 16), hold=hold)
            if i and gap:
                self.go(i * (w + gap) - gap - 10)
                self.do("jump", "fs", 12)
        self.go(total + 10)
        self.move(total)

    def moths(self, spots, w=0, up=0, kind=None, first="fu", held="fs"):
        """Rebound from one moth to the next over a pit: (forward, height, element, way to launch)."""
        w = w or spots[-1][0] + 125
        self.hazard(0, w, kind)
        if any(s[2] != "flow" for s in spots):
            self.steps.append(["calm", self.keys("f")])
        self.go(-14)
        for i, (f, u, element, aim) in enumerate(spots):
            self.moth(f, u, element)
            self.do("grab", aim, held, i == 0, 60)
        self.do("land", held.replace("s", ""))
        self.move(w, up)

    def rise(self, h, w=0):
        """A step up, one jump high."""
        self.go(-26)
        self.do("jump", "f", 22)
        self.move(0, -h)

    def drop(self, h):
        self.go(20, "")
        self.do("land", "f")
        self.move(0, h)

    def shaft(self, h):
        """Wall jumps up a narrow shaft, on to a ledge ahead."""
        self.solid(0, 0, 97, self.thick)
        self.solid(8, -h - 80, 32, h + 32)
        self.go(66, "")
        self.do("climb", self.y - h - 42)
        self.solid(96, -h, 40, h + self.thick)
        self.do("go", self.x + self.d * 116, "")
        self.do("land", "")
        self.move(96, -h)

    # Turning round. The level folds back over or under itself.
    def down_turn(self, h, hole=130):
        self.solid(hole, -200, 24, h + 200 + self.thick)
        self.go(30, "")
        self.do("land", "f")
        self.move(hole, h)
        self.d = -self.d
        self.roof = h - self.thick

    def up_turn(self, h, how, hole=130, **more):
        """Up through a hole at the end of a floor, then back the other way."""
        self.solid(0, 0, hole, self.thick)
        self.solid(hole, -h - 130, 24, h + 130 + self.thick)
        top = self.y - h
        back = self.x - self.d * 34
        if how == "shaft":
            self.solid(hole - 56 - 34, -h, 34, h - 48)
            self.go(hole - 26, "")
            self.do("climb", top - 42)
            back = self.x + self.d * (hole - 80)
        elif how == "steam":
            self.piece("steam", at=self.at(hole / 2), reach=h + 46, **more)
            self.go(hole / 2 - 8, "")
            self.do("rise", top - 12, self.x + self.d * hole / 2)
        elif how == "hot":
            wide = more.get("wide", 230)
            self.piece("hot", box=self.box(-wide + 50, 0, wide, 14)[:3], height=h + 70)
            self.do("blast", self.x + self.d * 45, top - 14)
        elif how == "moths":
            count = -(-(h - 134) // 115) + 1
            for i in range(count):
                self.moth(hole / 2 + (12 if i % 2 else -12), -104 - i * (h - 134) / (count - 1), more.get("element", "flow"))
            self.go(hole / 2 - 40, "")
            for i in range(count):
                self.do("grab", "u" if i < count - 1 else "bu", "f" if i == 0 else "", i == 0, 70)
        if how == "shaft":
            # The upper floor starts where the hanging wall is.
            self.move(hole - 56, -h)
        else:
            self.move(0, -h)
        self.d = -self.d
        self.steps.append(["go", self.x + self.d * 26, ""])
        self.steps.append(["land", ""])

    # Things to fight or solve. Most of them stand on ground of their own.
    def foe(self, kind, w=320, f=220, u=-32, roam=40, fight=True, **more):
        index = self.enemy(kind, f, u, roam, **more)
        if fight:
            self.go(f - 170, "")
            self.do("shoot", index)
        self.ground(w)
        return index

    def guards(self, w, foes, most=60, ceiling=0):
        """A room that opens once everyone in it is beaten: (kind, forward, height, roam, link)."""
        first = len(self.data["enemies"])
        start = self.at(0)
        ids = [self.enemy(k, f, u, roam, **({"link": link} if link else {})) for k, f, u, roam, link in foes]
        self.gate(w - 20, 170, guards=ids)
        self.go(40, "")
        area = self.box(0, -(self.roof or 330), w - 24, self.roof or 330)
        self.steps.append(["clear", ids, area, most])
        self.ground(w)
        self.go(10)

    def gate(self, f, tall, up=0, **more):
        """A gate with stone above it, so nobody goes over. `up` raises it onto a block."""
        tall = min(tall, self.roof or tall)
        n = self.piece("gate", box=self.box(f, -tall - up, 16, tall), **more)
        tall += up
        top = self.roof or tall + 150
        if top > tall:
            self.solid(f - 8, -top, 32, top - tall)
        return n

    def switch_gate(self, w, f, u, stays=0, gate=None, needs="", link=None, mirrors=(), up=0):
        """A gate, and the switch that opens it. `mirrors` are (forward, height, lean) on the way there."""
        link = link or "g%d" % len(self.data["pieces"])
        n = self.piece("switch", at=self.at(f, u), link=link, stays=stays, needs=needs)
        for mf, mu, lean in mirrors:
            hangs = {"hangs": True} if mu < -100 else {}
            if hangs:
                self.hanging.append(self.at(mf, mu - 20))
            self.piece("mirror", at=self.at(mf, mu), lean=lean if self.d > 0 else {"/": "\\", "\\": "/"}[lean], **hangs)
        g = gate or w - 40
        self.gate(g, 130, up=up, link=link)
        return n

    def slide(self, drop=240, moth=True):
        """An ice moth, a slide, a jump at the lip, and a landing far below."""
        self.ground(330)
        if moth:
            self.moth(-160, -85, "ice")
            self.go(-250)
            self.do("grab", "f", "f", True, 50)
        lip, gap = drop + 109, int(drop * 1.7)
        way = "right" if self.d > 0 else "left"
        low = drop + 40
        self.data["slides"].append({"at": self.at(0), "way": way, "drop": drop, "base": self.y + low + 60 + self.thick})
        self.data["water"].append(self.box(lip, low + 60, gap, self.thick))
        self.solid(lip, low + 60 + self.thick, gap, 16)
        self.do("slide", "f")
        self.move(lip + gap, low)
        self.roof = None
        self.ground(int(drop * 2.0) + 260)

    # Jungle puzzles.
    def take(self, element, w=260, at=130):
        """A moth to change state with. `w` has to leave room to land."""
        self.steps.append(["calm", self.keys("f")])
        self.moth(at, -86, element)
        self.go(at - 80, "")
        self.do("grab", "f", "f", True, 50)
        self.do("land", "")
        self.ground(max(w, at + 210))

    def vine(self, w, link="", held="s"):
        """A bridge that burns."""
        self.hazard(0, w)
        n = self.piece("vine", box=self.box(-2, 0, w + 4, 8)[:3], link=link)
        self.go(w + 20, held)
        self.move(w)
        return n

    def thorns(self, w=360, f=230, burn=True):
        """A wall of dry thorns under stone. Fire clears it."""
        self.data["thorns"].append(self.box(f, -112, 32, 112))
        self.solid(f - 8, -112 - 150, 48, 150)
        if burn:
            self.go(f - 60, "")
            self.do("charge", "f")
            self.do("wait", 70)
        self.ground(w)

    def snail_lift(self, h=170):
        """Fire opens the pod, and the pod throws him up to the next ground."""
        self.enemy("snail", 190, -24, 24)
        self.go(40, "")
        self.do("tap", "f", 3, 14)
        self.solid(0, 0, 280, self.thick)
        self.solid(280, -h, 40, h + self.thick)
        self.do("go", self.x + self.d * 304, "")
        self.do("land", "")
        self.move(280, -h)

    def frozen_fall(self, h=190, stays=8):
        """Freeze the falling water, then climb it before it thaws."""
        self.solid(0, 0, 121, self.thick)
        self.solid(8, -h - 80, 32, h + 32)
        n = self.piece("waterfall", box=self.box(96, -h, 24, h), stays=stays)
        self.go(-40, "")
        self.steps.append(["freeze", n, self.keys("f")])
        self.go(66, "")
        self.do("climb", self.y - h - 24)
        self.solid(120, -h, 40, h + self.thick)
        self.do("go", self.x + self.d * 142, "")
        self.do("land", "")
        self.move(120, -h)

    def fuse(self, f0, f1, u=-20, time=6, link="", starts=0):
        return self.piece("fuse", path=self.at(f0, u) + self.at(f1, u), time=time, link=link, starts=self.at(starts)[0] - (0 if self.d > 0 else 260), starts_y=self.y)

    # Astral puzzles.
    def portal(self, w=420, up=0, hue=0.78):
        """Walk in here, and come out past the pit."""
        back, on = ("left", "right") if self.d > 0 else ("right", "left")
        self.solid(0, -200, 24, 200 + self.thick)
        self.hazard(24, w)
        self.solid(24 + w, -up - 200, 24, 200 + up + self.thick)
        self.piece("portal", a=self.at(-7, -31), a_way=back, b=self.at(24 + w + 31, -up - 31), b_way=on, hue=hue)
        self.go(-70, "")
        self.steps.append(["through", self.keys("f")])
        self.move(24 + w + 24, -up)

    def fling(self, w=195, fall=230, hue=0.55):
        """Fall into the floor, and fly out of the wall."""
        on = "right" if self.d > 0 else "left"
        deep = 110
        self.solid(0, fall, deep, self.thick)
        self.solid(deep, -150, 24, 150 + fall + self.thick)
        self.solid(deep, -150, 24, 90)
        self.piece("portal", a=self.at(deep / 2, fall - 7), a_way="up", b=self.at(deep + 31, 10), b_way=on, hue=hue)
        self.solid(deep, 40, 24 + 20, fall - 40 + self.thick)
        self.hazard(deep + 44, w, deep=70)
        self.go(deep / 2 - 14, "")
        self.steps.append(["through", ""])
        self.do("land", "f")
        self.move(deep + 44 + w, 70)

    def far_switch(self, w=520, needs="", stays=0):
        """The star that opens the gate is sealed away. A portal leads a shot to it."""
        on, back = ("right", "left") if self.d > 0 else ("left", "right")
        link = "f%d" % len(self.data["pieces"])
        # The niche floats over the way.
        self.solid(150, -330, 200, 20)
        self.solid(150, -230, 200, 20)
        self.solid(150, -330, 20, 120)
        self.solid(330, -330, 20, 120)
        n = self.piece("switch", at=self.at(305, -266), link=link, stays=stays, needs=needs)
        g = w - 60
        self.piece("portal", a=self.at(g - 23, -31), a_way=back, b=self.at(177, -262), b_way=on, hue=0.45, small=True)
        self.solid(g - 16, -62, 16, 62)
        self.solid(g - 16, -330, 40, 200)
        # The way on is over the portal's block.
        self.piece("gate", box=self.box(g - 8, -130, 16, 68), link=link)
        self.go(200, "")
        self.steps.append(["switch", n, self.keys("f")])
        self.go(g - 50, "")
        self.steps.append(["over", self.x + self.d * (g + 30), self.keys("f")])
        self.ground(w + 140)

    def arena(self, kind, w=760, h=304, x=620, u=0, doors=False):
        """A boss room. It shuts while the boss fights. `doors` puts portals over both ends."""
        self.checkpoint(-60)
        boss = self.enemy(kind, x, u, arena=self.box(0, -h, w, h))
        self.solid(-24, -h - 120, 24, h + 20)
        self.piece("gate", box=self.box(-20, -100, 16, 100), boss=boss)
        self.solid(0, -h - 40, w, 40)
        self.solid(w, -h - 120, 24, h + 20)
        self.piece("gate", box=self.box(w + 4, -100, 16, 100), boss=boss, exit=True)
        if doors:
            ways = ("right", "left") if self.d > 0 else ("left", "right")
            self.piece("portal", a=self.at(6, -34), a_way=ways[0], b=self.at(w - 6, -34), b_way=ways[1], hue=0.12, boss=boss)
        self.solid(0, 0, w, self.thick)
        self.go(60, "")
        self.steps.append(["fight", boss, 150])
        self.move(w)
        self.go(-40, "")
        self.go(30)
        return boss

    def finish(self, w=260):
        self.solid(0, 0, w, self.thick)
        self.solid(w, -520, 16, 520 + self.thick)
        self.data["goal"] = self.at(w - 90)
        self.go(w - 60)
        self.write(w)

    def _check_checkpoints(self):
        """Kelvin comes back there, so each one needs ground under it and no wall in it."""
        d = self.data
        for x, y in d["checkpoints"]:
            tops = [s for s in d["solids"] + d["platforms"] if abs(s[1] - y) < 4 and s[0] + 7 <= x <= s[0] + s[2] - 7]
            walls = [s for s in d["solids"] if s[0] < x + 8 and s[0] + s[2] > x - 8 and s[1] < y - 2 and s[1] + s[3] > y - 40]
            assert tops and not walls, f"{self.id}: nowhere to stand at the checkpoint {x}, {y}"
            for piece in d["pieces"]:
                if piece["kind"] == "lantern":
                    close = abs(piece["at"][0] - x) < 90 and abs(piece["at"][1] - y) < 120
                    assert not close, f"{self.id}: a lantern hides the checkpoint {x}, {y}"

    def write(self, w):
        self._check_checkpoints()
        d = self.data
        xs, ys, bottoms = [], [], []
        for s in d["solids"]:
            xs += [s[0], s[0] + s[2]]
            ys.append(s[1])
            bottoms.append(s[1] + s[3])
        for s in d["slides"]:
            bottoms.append(s["base"])
        d["bounds"] = [min(xs) + 16, min(self.tops) - 60, max(xs) - 16 + 16, max(bottoms)]
        for x, y in self.hanging:
            d["solids"].append([x - 20, d["bounds"][1], 40, y - d["bounds"][1]])
        for key in ("platforms", "water", "ice_walls", "thorns", "slides", "climates", "vents", "targets", "enemies", "pieces", "signs", "checkpoints"):
            if not d[key]:
                del d[key]

        def tidy(v):
            if isinstance(v, float):
                return int(v) if v == int(v) else round(v, 2)
            if isinstance(v, (list, tuple)):
                return [tidy(i) for i in v]
            if isinstance(v, dict):
                return {k: tidy(i) for k, i in v.items()}
            return v
        # One thing on each line, so changes are easy to read in Git.
        lines = []
        for k, v in tidy(d).items():
            if isinstance(v, list) and v and isinstance(v[0], (list, dict)):
                lines.append(' "%s": [\n%s\n ]' % (k, ",\n".join("  " + json.dumps(i) for i in v)))
            else:
                lines.append(' "%s": %s' % (k, json.dumps(v)))
        with open(f"{ROOT}/data/levels/{self.file}.json", "w") as f:
            f.write("{\n" + ",\n".join(lines) + "\n}\n")
        with open(f"{ROOT}/tools/routes/{self.id}.json", "w") as f:
            f.write("[\n" + ",\n".join(" " + json.dumps(tidy(s)) for s in self.steps) + "\n]\n")
