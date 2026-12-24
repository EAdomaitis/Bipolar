"""The Ember Sanctum: always up. Hot floors, steam and moths carry Kelvin higher, and lava waits below."""
from level_kit import Level

T = "ember_sanctum"


def start(id, name, sign=None):
    v = Level("ember_" + id, "ember_" + id, name, T, thick=56, wall=150)
    v.roof = 150
    v.ground(260)
    v.sign(-130, sign or name.upper())
    return v


def lift(v, h, how, **more):
    """Up to the next floor, with a checkpoint on it."""
    v.up_turn(h, how, **more)
    v.checkpoint(70)


def fire(v, w=230):
    """Ground with a fire moth, so the next thing can use Fire State."""
    v.moth(120, -86, "fire")
    v.go(40, "")
    v.do("grab", "f", "f", True, 50)
    v.do("land", "")
    v.ground(w)


def hot_floors():
    v = start("steps", "Hot Steps")
    v.sign(90, "FIRE STATE", -130)
    fire(v)
    v.sign(120, "SPRINT ON HOT FLOOR\nTHEN JUMP", -130)
    v.ground(260)
    lift(v, 290, "hot")
    v.ground(240)
    v.pit(160)
    v.ground(160)
    lift(v, 230, "shaft", hole=130)
    v.ground(150)
    v.ledges(420, [(140, -30, 70), (285, -50, 70)])
    fire(v)
    v.ground(260)
    lift(v, 300, "hot")
    v.ground(220)
    v.pit(170)
    v.finish()


def steam():
    v = start("steam", "Steam Works")
    v.sign(60, "STEAM LIFTS YOU", -140)
    v.ground(140)
    lift(v, 220, "steam")
    v.ground(260)
    v.pit(165)
    v.ground(140)
    v.sign(-60, "IT COMES AND GOES")
    lift(v, 230, "steam", every=3.2, lasts=2.2)
    v.ground(140)
    # Steam columns over a lake of lava.
    v.hazard(0, 500)
    for f in (110, 240, 370):
        v.piece("steam", at=v.at(f, 20), reach=120)
    v.go(-14)
    v.do("jump_to", v.x + v.d * 110, v.y - 60)
    for f in (240, 370):
        v.do("drift", v.x + v.d * f, v.y - 60)
    v.do("drift", v.x + v.d * 480)
    v.do("land", "f")
    v.move(500)
    v.checkpoint()
    v.ground(260)
    lift(v, 240, "steam", every=2.8, lasts=1.7)
    v.ground(200)
    v.foe("bat", 320, 220, -170, 1, fight=False)
    v.go(-40)
    v.pit(170)
    v.finish()


def bats():
    v = start("bats", "Cinder Roost")
    v.solid(0, -210, 620, 24)
    for f in (180, 340, 480):
        v.enemy("bat", f, -170, 1)
    v.go(600)
    v.ground(620)
    lift(v, 290, "moths")
    v.ground(160)
    v.foe("drone", 340, 250, -32, 50)
    v.pit(165)
    v.checkpoint()
    v.guards(600, [("bat", 280, -132, 1, ""), ("bat", 420, -132, 1, ""), ("drone", 480, -32, 50, "")])
    v.ground(160)
    lift(v, 240, "steam")
    v.ground(200)
    v.moths([(90, -85, "flow", "fu"), (215, -140, "fire", "f"), (345, -120, "ice", "f")])
    v.checkpoint()
    v.ground(240)
    v.finish()


def crabs():
    v = start("crabs", "Boiling Point")
    v.foe("crab", 420, 280, -20, 60)
    v.pit(165)
    v.checkpoint()
    v.guards(620, [("crab", 260, -20, 70, ""), ("crab", 470, -20, 70, "")])
    v.ground(140)
    lift(v, 240, "steam", every=3, lasts=2)
    v.ground(140)
    v.cracks(4, 90, 0, 0.45)
    v.checkpoint()
    fire(v, 220)
    v.ground(260)
    lift(v, 290, "hot")
    v.ground(160)
    v.guards(640, [("crab", 380, -20, 80, ""), ("bat", 250, -132, 1, ""), ("bat", 470, -132, 1, "")])
    v.ground(120)
    v.finish()


def bellows():
    v = start("bellows", "The Bellows", "THE BELLOWS")
    lift(v, 220, "steam")
    v.ground(260)
    v.pit(165)
    v.ground(260)
    v.sign(-120, "RIDE THE STEAM\nSHOOT HIS HEAD")
    for f in (60, 380, 700):
        v.piece("steam", at=v.at(f), reach=122)
    v.arena("bellows")
    v.finish(320)


def rising():
    v = Level("ember_rising", "ember_rising", "Rising Tide", T, thick=40, wall=150)
    v.ground(260)
    v.sign(-130, "RISING TIDE")
    v.ground(160)
    n = v.piece("lava", box=[0, 0, 0, 0], rise=38, starts=v.y - 60, top=0)
    v.roof = 150
    for i, how in enumerate(("shaft", "steam", "moths", "shaft", "steam", "moths", "shaft")):
        lift(v, {"shaft": 210, "steam": 210, "moths": 236}[how], how)
        v.ground(200)
        if i % 2:
            v.pit(150)
        else:
            v.cracks(2, 80, 0, 0.5)
        v.ground(120)
        v.sign(-60, "UP") if i == 0 else None
    xs = [s[0] for s in v.data["solids"]] + [s[0] + s[2] for s in v.data["solids"]]
    v.data["pieces"][n].update(box=[min(xs), 150, max(xs) - min(xs), 4000], top=v.y + 330)
    v.finish()


def blast():
    v = start("blast", "Blast Shafts")
    fire(v)
    v.ground(260)
    lift(v, 300, "hot")
    fire(v)
    v.ground(280)
    lift(v, 300, "hot")
    v.ground(120)
    # Cooling stars put him back to Flow before the next fire.
    v.moths([(90, -85, "ice", "fu"), (215, -130, "fire", "f"), (345, -120, "fire", "f")])
    v.checkpoint()
    v.ground(330)
    lift(v, 300, "hot")
    v.ground(200)
    v.pit(170)
    fire(v)
    v.ground(300)
    lift(v, 310, "hot")
    v.ground(140)
    v.finish()


def forge():
    v = start("kiln", "The Kiln")
    v.climate("hot", 0, -2400, 2600, 3000, 6.5)
    v.checkpoint(-60)
    v.foe("crab", 380, 260, -20, 50)
    v.ground(160)
    v.moth(-220, -86, "ice")
    v.go(-300, "")
    v.do("grab", "f", "f", True, 50)
    v.do("land", "")
    v.pit(165)
    v.checkpoint()
    v.guards(600, [("bat", 260, -132, 1, ""), ("crab", 440, -20, 60, "")])
    v.ground(140)
    lift(v, 230, "shaft")
    v.moth(130, -86, "ice")
    v.go(50, "")
    v.do("grab", "f", "f", True, 50)
    v.do("land", "")
    v.ground(440)
    v.moths([(90, -85, "flow", "fu"), (215, -140, "flow", "f"), (345, -120, "ice", "f")])
    v.checkpoint()
    v.ground(200)
    lift(v, 240, "steam", every=3, lasts=1.9)
    v.ground(160)
    v.foe("lancer", 420, 320, -34, 1)
    v.finish()


def throat():
    v = Level("ember_throat", "ember_throat", "Throat of the Mountain", T, thick=40, wall=150)
    v.ground(260)
    v.sign(-130, "THROAT OF THE MOUNTAIN")
    fire(v)
    v.ground(260)
    n = v.piece("lava", box=[0, 0, 0, 0], rise=44, starts=v.y - 60, top=0)
    for how, h in (("hot", 300), ("moths", 236), ("steam", 220), ("hot", 300), ("shaft", 220), ("moths", 354), ("steam", 230)):
        lift(v, h, how, **({"every": 2.6, "lasts": 1.7} if how == "steam" else {}))
        if how == "steam" and h == 220:
            fire(v)
            v.ground(260)
        else:
            v.ground(150)
            if h != 236:
                v.enemy("bat", 80, -150, 1)
            v.cracks(2, 80, 0, 0.5)
            v.ground(150)
    xs = [s[0] for s in v.data["solids"]] + [s[0] + s[2] for s in v.data["solids"]]
    v.data["pieces"][n].update(box=[min(xs), 150, max(xs) - min(xs), 5000], top=v.y + 330)
    v.finish()


def wyrm():
    v = start("wyrm", "The Magma Wyrm", "THE MAGMA WYRM")
    lift(v, 230, "shaft")
    v.ground(200)
    v.pit(165)
    v.ground(260)
    v.sign(-130, "ONLY ICE HURTS HIM")
    v.moth(245, -99, "ice")
    v.moth(515, -99, "ice")
    v.arena("wyrm")
    v.finish(320)


for make in (hot_floors, steam, bats, crabs, bellows, rising, blast, forge, throat, wyrm):
    make()
