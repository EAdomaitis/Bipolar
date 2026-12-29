"""What each film of the How to Play shorts shows: a room, the buttons pressed on every step, and where time slows down.
`python3 tools/video/lesson_specs.py dry [name ...]` plays them without a picture and prints what happens on which step."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
LIB = ROOT + "/builds/video_library/"; OUT = LIB + "lesson/"
L, R, U, D, J, DASH, B, X = 1, 2, 4, 8, 16, 32, 64, 128
WIDE = dict(pad=False, zoom=1.25, lift=60, sky="1.3")  # Half of a race: only the middle of the picture is used.

class Keys:
    """The buttons of a film. hold(button, from step, steps)."""
    def __init__(self, steps, base=0): self.k = [base] * steps
    def hold(self, what, at, steps=6):
        for i in range(max(at, 0), min(at + steps, len(self.k))): self.k[i] |= what
        return self
    def free(self, what, at, steps=9999):
        for i in range(max(at, 0), min(at + steps, len(self.k))): self.k[i] &= ~what
        return self
    def skate(self, at, till, every=20, gap=3, held=4, tap=6):
        for a in range(at, till, every): self.hold(J, a, held); self.hold(DASH, a + gap, tap)
        return self
    def text(self):
        out = []; i = 0
        while i < len(self.k):
            j = i
            while j < len(self.k) and self.k[j] == self.k[i]: j += 1
            out.append(f"{self.k[i]}x{j - i}"); i = j
        return ",".join(out)

def room(theme="luminous_wilds", solids=((-900, 0, 7000, 400),), deep=400, **more):
    return dict(name="Lesson", theme=theme, spawn=[100, 0], bounds=[-900, -900, 6100, deep], solids=[list(s) for s in solids], **more)
def moth(x, y, element="flow"): return dict(type="float", at=[x, y], element=element, look="moth")
def tape(level, which="tapes"): return open(f"{ROOT}/builds/claudebot2/{which}/{level}.txt").read()
ICY, WILD, HOT, RUIN = "frost_citadel", "luminous_wilds", "ember_sanctum", "astral_ruins"
POND = dict(solids=((-900, 0, 1300, 400), (400, 80, 1500, 320), (1900, 0, 4000, 400)), water=[[400, 0, 1500, 80]])
SLOPE = dict(deep=1400, solids=((-900, 0, 1600, 100), (-900, 700, 9000, 700)), slides=[dict(at=[700, 0], way="right", drop=400, base=700)])

F = {}
# Skating.
F["skate"] = dict(room=room(), keys=Keys(230, R).skate(6, 230), slow=[[0, 30, .15], [30, 72, .35], [72, 100, .65]])
F["skate_hook"] = dict(room=room(), keys=Keys(230, R).skate(6, 230))
F["race_hold"] = dict(WIDE, room=room(goal=[1950, 0]), keys=Keys(330, R | DASH))
F["race_skate"] = dict(WIDE, room=room(goal=[1950, 0]), keys=Keys(330, R).skate(6, 330))
F["skate_real"] = dict(level="first_steps", keys=tape("first_steps"))
# Skating on water.
F["pond_hold"] = dict(room=room(ICY, **POND), state="ice", meter=True, keys=Keys(190, R | DASH), slow=[[0, 166, .5]])
F["pond_skate"] = dict(room=room(ICY, **POND), state="ice", meter=True, keys=Keys(300, R).skate(6, 300), slow=[[40, 92, .25]])
F["pond_fast"] = dict(room=room(ICY, **POND), state="ice", meter=True, keys=Keys(300, R).skate(6, 300))
# Temperature.
def two(a, b, theme=WILD): return room(theme, targets=[moth(400, -70, a), moth(520, -170, b)])
TWO = lambda: Keys(230, 0).hold(R, 0, 66).hold(B | R | U, 66, 30).hold(R, 96, 8).hold(B | R, 110, 40)
F["hot"] = dict(room=two("fire", "fire", HOT), meter=True, keys=TWO(), slow=[[70, 110, .7]], tail=60)
F["cold"] = dict(room=two("ice", "ice", ICY), meter=True, keys=TWO(), slow=[[70, 110, .7]], tail=60)
F["flow"] = dict(room=two("fire", "ice"), meter=True, keys=TWO().hold(R, 150, 80), slow=[[70, 110, .7]])
F["sprint_off"] = dict(room=room(HOT), state="fire", meter=True, keys=Keys(190, R | DASH))
# Rebounding.
GAP = dict(deep=700, solids=((-900, 0, 1250, 700), (1010, 0, 5000, 700)), targets=[moth(420 + 160 * i, -70) for i in range(4)])
F["moth"] = dict(room=room(targets=[moth(400, -70)]), keys=Keys(230, 0).hold(R, 0, 72).hold(B, 66, 44).hold(R | U, 80, 32).hold(R, 112, 118), slow=[[48, 80, .3], [80, 112, .3], [112, 130, .4]])
F["rebounds"] = dict(level="wilds_falls", keys=tape("wilds_falls"))
CHAIN = Keys(260, 0).hold(R, 0, 260).hold(U, 72, 12)
for at in (68, 104, 138, 172): CHAIN.hold(B, at, 12).hold(U, at + 1, 13)
F["chain"] = dict(room=room(RUIN, **GAP), keys=CHAIN)
F["rebound_real"] = dict(level="ember_blast", keys=tape("ember_blast"))
F["temp_real"] = dict(level="temperature", keys=tape("temperature"), meter=True)
F["pond_real"] = dict(level="frost_gate", keys=tape("frost_gate"), meter=True)
F["power_real"] = dict(level="frost_forge", keys=tape("frost_forge") if os.path.exists(ROOT + "/builds/claudebot2/tapes/frost_forge.txt") else "0x10", meter=True)
# Charged shots.
F["shoot"] = dict(room=room(RUIN, enemies=[dict(kind="warden", at=[310, -36])]), keys=Keys(200, 0).hold(R, 0, 24).hold(X, 34, 3).hold(X, 44, 3).hold(X, 54, 3).hold(X, 78, 52), meter=True)
for e in ("ice", "fire"):
    F["charge_" + e] = dict(room=room(ICY if e == "ice" else HOT, enemies=[dict(kind="warden", at=[310, -36])]), state=e, meter=True, keys=Keys(170, 0).hold(R, 0, 24).hold(X, 34, 52), slow=[[36, 84, .45], [84, 110, .4]])
F["charged_real"] = dict(level="charged", keys=tape("charged"))
# What Ice and Fire can do.
F["wall_flow"] = dict(room=room(ICY, ice_walls=[[420, 0]]), keys=Keys(130, R))
F["wall_fire"] = dict(room=room(ICY, ice_walls=[[420, 0]]), state="fire", meter=True, keys=Keys(170, R).hold(DASH, 50, 80), slow=[[56, 80, .35]])
F["thorns"] = dict(room=room(thorns=[[420, -64, 192, 64]]), state="fire", meter=True, keys=Keys(200, R).hold(DASH, 54, 70), slow=[[60, 80, .35]])
F["slide_flow"] = dict(room=room(ICY, **SLOPE), keys=Keys(230, R))
# The slide jump.
F["slide_plain"] = dict(room=room(ICY, **SLOPE), state="ice", keys=Keys(330, R))
F["slide_jump"] = dict(room=room(ICY, **SLOPE), state="ice", keys=Keys(330, R).hold(J, 217, 6), slow=[[196, 226, .2]])
F["slide_early"] = dict(room=room(ICY, **SLOPE), state="ice", keys=Keys(330, R).hold(J, 200, 6))
F["slide_real"] = dict(level="frost_bridge", keys=tape("frost_bridge"))
for one, at in (("lip_no", -1), ("lip_yes", 81)):  # The same slide without and with the jump, side on, from halfway down.
    F[one] = dict(WIDE, room=room(ICY, goal=[3300, 700], **SLOPE), state="ice", keys=Keys(540, R) if at < 0 else Keys(540, R).hold(J, 217, 6), zoom=.8)
F["charge_real"] = dict(level="frost_gatekeeper", keys=tape("frost_gatekeeper") if os.path.exists(ROOT + "/builds/claudebot2/tapes/frost_gatekeeper.txt") else "0x10", meter=True)
# The buttons.
F["b_move"] = dict(room=room(), keys=Keys(110, 0).hold(R, 8, 40).hold(L, 52, 40))
F["b_jump"] = dict(room=room(), keys=Keys(110, 0).hold(R, 0, 60).hold(J, 10, 3).hold(J, 46, 24))
F["b_dash"] = dict(room=room(), keys=Keys(130, R).hold(DASH, 14, 5).hold(DASH, 50, 60), slow=[[0, 46, .5]])
F["b_shoot"] = dict(room=room(enemies=[dict(kind="drone", at=[330, -26], roam=1)]), keys=Keys(110, 0).hold(R, 0, 8).hold(X, 20, 3).hold(X, 32, 3).hold(X, 44, 3))

# The second set. Wall jumps: a shaft he runs into, and one wall alone.
SHAFT = dict(deep=300, solids=((-900, 0, 7000, 300), (200, -900, 60, 780), (324, -460, 5000, 460)))
def climb(first, every=11, held=8, total=300, till=187):
    k = Keys(total, 0).hold(R, 0, first).hold(J, first, held).hold(R, first, every); at, way = first + every, L
    while at < till: k.hold(J, at, min(held, every - 1)).hold(way, at, every); way = L if way == R else R; at += every
    return k.hold(R, at, total)
F["shaft"] = dict(room=room(RUIN, **SHAFT), keys=climb(66))
F["shaft_slow"] = dict(room=room(RUIN, **SHAFT), keys=climb(66), slow=[[62, 100, .3]])
WALL = dict(deep=300, solids=((-900, 0, 7000, 300), (324, -400, 5000, 400)))
F["wall_miss"] = dict(room=room(RUIN, **WALL), keys=Keys(170, R).hold(J, 60, 20).hold(J, 112, 0))
F["wall_one"] = dict(room=room(RUIN, **WALL), keys=(lambda k: [k.hold(J, a, 18) for a in range(66, 300, 24)] and k)(Keys(350, R)))
# Cracks: a warden to run into, twice.
FOE = [dict(kind="warden", at=[330, -36])]
F["crack_twice"] = dict(room=room(RUIN, enemies=FOE), keys=Keys(180, R).free(R, 56, 60), meter=True, tail=30)
F["crack_seal"] = dict(room=room(RUIN, enemies=FOE, targets=[moth(290, -110, "fire")]), keys=Keys(300, R).free(R, 56, 58).hold(J, 116, 14).hold(B, 122, 34).hold(U, 124, 32), meter=True)
# Rooms that heat or cool him.
def climate(kind, **more): return room(HOT if kind == "hot" else ICY, climates=[dict(area=[250, -900, 5000, 1300], kind=kind, every=1.2)], **more)
F["hot_room"] = dict(room=climate("hot"), keys=Keys(300, 0).hold(R, 0, 60), meter=True, tail=60)
F["hot_run"] = dict(room=climate("hot"), keys=Keys(330, R).hold(DASH, 118, 200), meter=True)
F["cold_room"] = dict(room=climate("cold"), keys=Keys(300, 0).hold(R, 0, 60), meter=True, tail=60)
F["cold_moth"] = dict(room=climate("cold", targets=[moth(660, -70, "fire")]), keys=Keys(330, R).hold(B, 134, 34).hold(U, 136, 32), meter=True)
F["kiln_real"] = dict(level="ember_kiln", keys=tape("ember_kiln"), meter=True)
# Portals.
F["doors_real"] = dict(level="astral_doors", keys=tape("astral_doors"))
F["falling_real"] = dict(level="astral_falling", keys=tape("astral_falling"))
# What the rules see.
for name, level in (("boxes_blast", "ember_blast"), ("boxes_keeper", "frost_gatekeeper"), ("boxes_knight", "astral_knight")): F[name] = dict(level=level, keys=tape(level), hitboxes=True)
# The three states. Flow: one bolt through everything in line.
def drone(x, y=-30, roam=1): return dict(kind="drone", at=[x, y], roam=roam)
LINE = [drone(300 + 45 * i) for i in range(5)]
AHEAD = dict(zoom=1.25, fixed=[300, -50], sky="1.5")  # Far enough out to see the whole line.
F["flow_tap"] = dict(AHEAD, room=room(enemies=LINE), keys=Keys(110, 0).hold(R, 0, 6).hold(X, 20, 3).hold(X, 36, 3).hold(X, 52, 3))
F["flow_line"] = dict(AHEAD, room=room(enemies=LINE), keys=Keys(200, 0).hold(R, 0, 6).hold(X, 20, 50).hold(X, 90, 50), slow=[[68, 90, .4], [138, 165, .3]])
F["flow_targets"] = dict(AHEAD, room=room(pieces=[dict(kind="bullseye", at=[260 + 45 * i, -20], breaks=True) for i in range(6)]), keys=Keys(140, 0).hold(R, 0, 6).hold(X, 20, 50), slow=[[68, 100, .35]])
F["flow_sprint"] = dict(room=room(), meter=True, keys=Keys(260, R | DASH))
# Break the Targets with four bolts: along the floor, right and left from the middle ledge, and along the top.
F["line_bolts"] = dict(level="targets_line", zoom=1.15, sky="1.5", tail=60, keys=Keys(330, 0).hold(L, 0, 3).hold(R, 5, 30).hold(X, 2, 48).hold(R, 54, 94).hold(X, 54, 145).hold(J, 134, 20).hold(L, 148, 38).hold(J, 158, 20)
    .hold(R, 188, 5).hold(X, 202, 48).hold(L, 206, 4).hold(X, 256, 50).hold(L, 252, 42).hold(J, 268, 20).hold(R, 298, 5))
# Ice: freezes enemies and waterfalls.
F["ice_freeze"] = dict(zoom=1.35, fixed=[270, -89], sky="1.6", room=room(ICY, enemies=[drone(300)]), state="ice", meter=True, keys=Keys(210, 0).hold(R, 0, 6).hold(X, 24, 3).hold(R, 70, 42).hold(J, 84, 14).hold(R, 150, 60).hold(J, 150, 20))
FALL = dict(deep=300, solids=((-900, 0, 7000, 300), (464, -330, 5000, 330)), pieces=[dict(kind="waterfall", box=[420, -330, 44, 330])])
F["ice_fall"] = dict(zoom=1.35, fixed=[290, -89], sky="1.6", room=room(ICY, **FALL), state="ice", meter=True, keys=(lambda k: [k.hold(J, a, 18) for a in range(104, 300, 24)] and k)(Keys(360, 0).hold(R, 0, 20).hold(X, 34, 3).hold(R, 60, 300)))
# Fire: burns, blasts and kills, for as long as dash is held.
FOES = [drone(420), drone(560), drone(700)]
F["fire_hold"] = dict(room=room(HOT, enemies=FOES), state="fire", meter=True, keys=Keys(170, 0).hold(R, 0, 170).hold(DASH, 30, 100), slow=[[44, 90, .4]])
F["fire_bonk"] = dict(room=room(HOT, enemies=FOES), state="fire", meter=True, keys=Keys(170, 0).hold(R, 0, 100).hold(DASH, 30, 32), slow=[[50, 90, .4]])
F["fire_air"] = dict(room=room(HOT, enemies=[drone(420, -100), drone(560)]), state="fire", meter=True, keys=Keys(170, R).hold(J, 34, 16).hold(DASH, 50, 70), slow=[[46, 90, .4]])
F["fire_blast"] = dict(room=room(HOT, deep=300, solids=((-900, 0, 7000, 300), (640, -330, 5000, 330)), pieces=[dict(kind="hot", box=[240, 0, 330], height=370)]), state="fire", meter=True, keys=Keys(240, R).hold(DASH, 40, 48).hold(J, 82, 40), slow=[[56, 100, .5]])
F["falls_real"] = dict(level="wilds_falls", keys=tape("wilds_falls"), meter=True)
F["drones_real"] = dict(level="drones", keys=tape("drones"), meter=True)
def write(name):
    os.makedirs(OUT, exist_ok=True); d = dict(F[name])
    if isinstance(d["keys"], Keys): d["keys"] = d["keys"].text()
    json.dump(d, open(f"{OUT}{name}.spec", "w")); return d
def dry(name):
    write(name); env = dict(os.environ, SPEC=f"{OUT}{name}.spec", OUT=f"{OUT}{name}.dry")
    r = subprocess.run(["/Applications/Godot.app/Contents/MacOS/Godot", "--headless", "--fixed-fps", "60", "--path", LIB + "les", "--audio-driver", "Dummy", "-s", "res://tools/video/film/film_lesson.gd"], env=env, capture_output=True, text=True, timeout=90)
    bad = [x for x in r.stderr.splitlines() if "SCRIPT ERROR" in x or "Parse" in x][:3]
    if not os.path.exists(f"{OUT}{name}.dry"): return f"{name}: nothing came out {bad} {r.stderr[-300:]}"
    o = json.load(open(f"{OUT}{name}.dry")); s = o["steps"]
    return f"{name}: " + " ".join(f"{e[1]}:{e[2]}{'' if e[3] == 0 else e[3]}" for e in o["log"][:40]) + f" | end x{s[-1][1]} y{s[-1][2]} done {o.get('done')} frames {o['frames']} {bad}"
def film(name):
    d = write(name); env = dict(os.environ, SKY=d.get("sky", "2.0"))
    r = subprocess.run(["sh", ROOT + "/tools/video/film/film_lesson.sh", f"{OUT}{name}.spec", OUT + name], env=env, capture_output=True, text=True)
    return f"{name}: filmed {r.stdout.strip()[:200]} {r.stderr.strip()[-200:]}"
if __name__ == "__main__":
    names = sys.argv[2:] or list(F)
    with ThreadPoolExecutor(5 if sys.argv[1] == "dry" else 4) as pool:
        for line in pool.map(dry if sys.argv[1] == "dry" else film, names): print(line, flush=True)
