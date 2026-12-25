"""The Frost Citadel: levels 3 and 5 to 10. Movement first, and always further down."""
from level_kit import Level

T = "frost_citadel"


def barracks():
    v = Level("frost_barracks", "frost_barracks", "The Cold Barracks", T)
    v.ground(260)
    v.sign(-140, "THE COLD BARRACKS")
    v.foe("hopper", 420, 260, -16, 90)
    v.pit(170)
    v.checkpoint()
    v.foe("lancer", 460, 330, -34, 1)
    v.pit(160)
    v.checkpoint()
    v.guards(620, [("hopper", 330, -16, 120, ""), ("drone", 480, -32, 60, "")])
    v.ground(200)
    v.checkpoint(-120)
    v.down_turn(330)
    v.foe("lancer", 420, 320, -34, 1)
    v.ledges(420, [(130, -30, 60), (270, -60, 60)])
    v.checkpoint()
    v.guards(640, [("hopper", 300, -16, 110, ""), ("lancer", 520, -34, 1, "")])
    v.ground(220)
    v.checkpoint(-160)
    v.slide(240)
    v.checkpoint(-200)
    v.guards(660, [("hopper", 260, -16, 90, ""), ("drone", 420, -32, 60, ""), ("lancer", 560, -90, 1, "")])
    v.finish(300)


def gatekeeper():
    v = Level("frost_gatekeeper", "frost_gatekeeper", "The Gatekeeper", T)
    v.ground(260)
    v.sign(-120, "THE GATEKEEPER")
    v.pit(170)
    v.ground(120)
    v.shaft(190)
    v.ground(240)
    v.pit(180)
    v.ground(240)
    v.arena("gatekeeper")
    v.finish(320)


def mirror():
    v = Level("frost_mirror", "frost_mirror", "Hall of Slants", T)
    v.ground(260)
    v.sign(-120, "HALL OF SLANTS")
    # One mirror: up to a star over the door.
    v.sign(110, "MIRRORS TURN YOUR SHOTS", -150)
    # The mirror is a ramp up to a raised door, so a shot on the run opens it just in time to jump through.
    v.switch_gate(520, 440, -215, mirrors=[(440, -20, "/")], up=40)
    v.solid(460, -40, 60, 40)
    v.go(130, "")
    v.do("wait", 4, "fa")
    v.ground(520)
    v.pit(170)
    # Up, then back over his head.
    n = v.switch_gate(560, 120, -132, mirrors=[(360, -20, "/"), (360, -132, "\\")])
    v.checkpoint()
    v.go(200, "")
    v.do("switch", n, v.keys("f"))
    v.ground(560)
    v.slide(320)
    v.checkpoint(-300)
    # A star that does not stay on: shoot, then run.
    v.sign(120, "IT WILL NOT STAY OPEN")
    n = v.switch_gate(760, 250, -190, stays=2.6, mirrors=[(250, -20, "/")], gate=640)
    v.go(120, "")
    v.do("switch", n, v.keys("f"))
    v.ground(760)
    v.checkpoint(-50)
    v.ledges(420, [(130, -40, 60), (280, -40, 60)])
    v.checkpoint()
    # Two stars for one door.
    v.switch_gate(700, 260, -200, link="pair", mirrors=[(260, -20, "/")])
    a = len(v.data["pieces"]) - 3
    b = v.piece("switch", at=v.at(560, -20), link="pair", stays=0)
    v.go(120, "")
    v.do("switch", a, v.keys("f"))
    v.go(300, "")
    v.do("switch", b, v.keys("f"))
    v.ground(700)
    v.finish(300)


def avalanche():
    v = Level("frost_avalanche", "frost_avalanche", "Avalanche", T)
    v.ground(520)
    v.sign(-360, "AVALANCHE")
    v.sign(-120, "RUN")
    begin = v.x
    v.piece("avalanche", **{"from": v.x - 620, "speed": 225, "starts": v.x - 60, "to": 0})
    v.pit(170)
    v.ground(260)
    v.cracks(3)
    v.ground(240)
    v.checkpoint(-100)
    v.pit(180)
    v.ground(180)
    v.rise(48)
    v.ground(170)
    v.rise(48)
    v.ground(200)
    v.slide(320)
    v.checkpoint(-420)
    v.ledges(430, [(140, -20, 70), (285, -40, 70)])
    v.ground(300)
    v.checkpoint(-240)
    v.moths([(90, -85, "flow", "fu"), (220, -130, "flow", "f")])
    v.ground(260)
    v.cracks(4, 90, 0, 0.4)
    v.ground(280)
    v.checkpoint(-240)
    v.slide(400)
    v.data["pieces"][0]["to"] = v.x - 420
    v.finish(300)


def forge():
    v = Level("frost_forge", "frost_forge", "The Stolen Forge", T)
    v.ground(300)
    v.sign(-160, "THE STOLEN FORGE")
    start = v.at(0)
    v.climate("cold", 0, -900, 2300, 1050, 5.0)
    # Below, it ends before the slide: the cold must not add to the ice moth there.
    v.climate("cold", 1330, 150, 970, 450, 5.0)
    v.sign(120, "KEEP WARM")
    v.piece("lantern", at=v.at(250, -34), every=6)
    v.foe("hopper", 480, 340, -16, 90)
    v.pit(160)
    v.checkpoint()
    v.piece("lantern", at=v.at(130, -34), every=6)
    v.go(130, "")
    v.foe("lancer", 460, 360, -34, 1)
    v.ledges(420, [(140, -30, 60), (280, -10, 60)])
    v.checkpoint()
    v.piece("lantern", at=v.at(120, -34), every=5)
    v.guards(680, [("hopper", 330, -16, 120, ""), ("hopper", 520, -16, 120, "")])
    v.ground(220)
    v.checkpoint(-160)
    v.down_turn(330)
    # Fire for the ice walls.
    v.ground(120)
    v.moth(120, -88, "fire")
    for i in range(2):
        v.data["ice_walls"].append(v.at(270 + i * 130))
    v.go(40)
    v.do("grab", "f", "fs", True, 50)
    v.go(480)
    v.ground(560)
    v.checkpoint(-60)
    v.pit(170)
    v.guards(680, [("lancer", 520, -34, 1, ""), ("hopper", 330, -16, 120, ""), ("drone", 430, -32, 60, "")])
    v.ground(200)
    v.checkpoint(-160)
    v.slide(240)
    v.finish(300)


def dark():
    v = Level("frost_dark", "frost_dark", "The Long Dark", T)
    v.ground(300)
    v.sign(-160, "THE LONG DARK")
    v.climate("cold", 0, -1200, 5200, 2600, 6.0)
    v.checkpoint(-60)
    # Icicles over a run.
    v.solid(0, -190, 560, 24)
    for i in range(6):
        v.piece("icicle", at=v.at(90 + i * 80, -166), grow=4)
    v.go(540)
    v.ground(560)
    v.ground(160)
    v.checkpoint(-80)
    v.cracks(3)
    # After the ice, never before it: fire melts thin ice.
    v.piece("lantern", at=v.at(90, -34), every=6)
    v.go(90, "")
    v.ground(260)
    n = v.switch_gate(520, 330, -180, mirrors=[(330, -20, "/")])
    v.go(150, "")
    v.do("switch", n, v.keys("f"))
    v.ground(520)
    v.piece("lantern", at=v.at(40, -34), every=6)
    v.go(40, "")
    v.ground(210)
    v.checkpoint(-60)
    v.moths([(90, -85, "flow", "fu"), (215, -130, "flow", "f"), (350, -110, "flow", "f")])
    v.ground(200)
    v.checkpoint(-140)
    v.guards(640, [("lancer", 500, -34, 1, ""), ("hopper", 320, -16, 120, "")])
    v.ground(240)
    # Behind the checkpoint, and far enough back that a sprint to the moth uses the fire up.
    v.checkpoint(-110)
    v.piece("lantern", at=v.at(-200, -34), every=6)
    v.go(-200, "")
    v.go(-110, "")
    v.do("calm", v.keys("f"))
    v.slide(480)
    v.checkpoint(-300)
    v.shaft(190)
    v.ground(160)
    v.finish(300)


def minotaur():
    v = Level("frost_minotaur", "frost_minotaur", "The Minotaur", T)
    v.ground(260)
    v.sign(-120, "THE MINOTAUR")
    v.slide(240)
    v.sign(-160, "ONLY FIRE HURTS HIM")
    v.piece("lantern", at=v.at(420, -155), every=7, full=True)
    v.arena("minotaur")
    # The boss test uses the first piece for the lantern, so it must stay first.
    v.finish(320)


for make in (barracks, gatekeeper, mirror, avalanche, forge, dark, minotaur):
    make()
