"""The Astral Ruins: fights in Flow State, and portals that carry him, his shots and theirs."""
from level_kit import Level

T = "astral_ruins"


def start(id, name):
    v = Level("astral_" + id, "astral_" + id, name, T)
    v.ground(260)
    v.sign(-130, name.upper())
    return v


def doors():
    v = start("doors", "Two Doors")
    v.ground(120)
    v.sign(-40, "WALK IN", -90)
    v.portal()
    v.ground(300)
    v.checkpoint(-200)
    v.pit(170)
    v.ground(160)
    v.portal(300, 180, 0.55)
    v.ground(280)
    v.checkpoint(-200)
    v.foe("drone", 340, 240, -32, 50)
    v.fling()
    v.ground(460)
    v.checkpoint(-200)
    v.ledges(420, [(140, -30, 70), (285, -50, 70)])
    v.ground(140)
    v.portal(420, 120, 0.9)
    v.ground(160)
    v.finish()


def rings():
    v = start("rings", "Star Rings")
    v.foe("turret", 480, 340, -34, 1)
    v.pit(170)
    v.checkpoint()
    v.guards(640, [("turret", 420, -34, 1, ""), ("drone", 260, -32, 50, "")])
    v.ground(160)
    v.portal()
    v.ground(160)
    v.checkpoint(-100)
    v.guards(700, [("turret", 250, -100, 1, ""), ("turret", 520, -34, 100, "")])
    v.ground(120)
    v.finish()


def twins():
    v = start("twins", "Twins")
    v.sign(110, "BOTH, AND QUICKLY")
    v.guards(640, [("twin", 260, -34, 20, "t"), ("twin", 480, -34, 20, "t")])
    v.ground(140)
    v.checkpoint(-80)
    v.moths([(90, -85, "flow", "fu"), (215, -130, "flow", "f"), (345, -120, "flow", "f")])
    v.checkpoint()
    v.guards(680, [("twin", 240, -34, 30, "u"), ("twin", 520, -34, 30, "u"), ("drone", 400, -32, 40, "")])
    v.ground(140)
    v.portal(300, 160)
    v.ground(200)
    v.finish()


def corner():
    v = start("corner", "Around the Corner")
    v.sign(110, "SHOTS GO THROUGH TOO")
    v.far_switch()
    v.checkpoint(-60)
    v.pit(170)
    v.ground(120)
    v.portal(300, 160)
    v.ground(200)
    v.checkpoint(-140)
    v.far_switch(560)
    v.checkpoint(20)
    v.foe("turret", 480, 340, -34, 1)
    n = v.switch_gate(520, 330, -210, mirrors=[(330, -20, "/")])
    v.go(150, "")
    v.do("switch", n, v.keys("f"))
    v.ground(520)
    v.finish()


def knight():
    v = start("knight", "The Mirror Knight")
    v.pit(170)
    v.ground(160)
    v.portal(360, 120)
    v.ground(260)
    v.sign(-140, "HE GUARDS HIS FRONT")
    v.arena("mirror_knight", doors=True)
    v.finish(320)


def falling():
    v = start("falling", "Falling Up")
    v.fling()
    v.ground(420)
    v.checkpoint(-160)
    v.fling(200, 260, 0.9)
    v.ground(460)
    v.checkpoint(-160)
    v.portal(300, 200)
    v.ground(160)
    v.cracks(3)
    v.ground(160)
    v.checkpoint(-100)
    v.fling(200, 300, 0.15)
    v.ground(420)
    v.moths([(90, -85, "flow", "fu"), (215, -130, "flow", "f")])
    v.ground(120)
    v.finish()


def crossfire():
    v = start("crossfire", "Crossfire")
    v.guards(680, [("turret", 330, -34, 1, ""), ("twin", 240, -100, 20, "a"), ("twin", 520, -34, 20, "a")])
    v.ground(160)
    v.checkpoint(-100)
    v.portal()
    v.ground(140)
    v.checkpoint(-80)
    v.guards(700, [("turret", 260, -34, 1, ""), ("turret", 540, -34, 1, ""), ("lancer", 400, -110, 1, "")])
    v.ground(140)
    v.checkpoint(-80)
    v.pit(180)
    v.guards(620, [("drone", 260, -32, 50, ""), ("drone", 420, -32, 50, ""), ("turret", 520, -34, 1, "")])
    v.finish()


def relay():
    v = start("relay", "Relay")
    n = v.switch_gate(760, 250, -190, stays=2.8, mirrors=[(250, -20, "/")], gate=640)
    v.go(120, "")
    v.do("switch", n, v.keys("f"))
    v.ground(760)
    v.checkpoint(20)
    v.far_switch(560)
    v.checkpoint(-60)
    v.portal(300, 160, 0.9)
    v.ground(140)
    v.checkpoint(-80)
    v.guards(640, [("twin", 250, -34, 20, "r"), ("twin", 470, -34, 20, "r")])
    v.ground(120)
    v.fling()
    v.ground(420)
    v.finish()


def orbit():
    v = start("orbit", "Orbit")
    v.moths([(90, -85, "flow", "fu"), (215, -130, "flow", "f"), (345, -120, "flow", "f")])
    v.guards(660, [("turret", 460, -34, 100, ""), ("drone", 300, -32, 50, "")])
    v.ground(140)
    v.checkpoint(-80)
    v.fling(200, 260)
    v.ground(460)
    v.checkpoint(-160)
    v.far_switch(560)
    v.checkpoint(20)
    v.guards(700, [("twin", 240, -34, 20, "o"), ("twin", 540, -34, 20, "o"), ("turret", 400, -34, 1, "")])
    v.ground(140)
    v.checkpoint(-80)
    v.portal(420, 200)
    v.ground(120)
    v.cracks(4, 90, 0, 0.4)
    v.ground(120)
    v.finish()


def astronomer():
    v = start("astronomer", "The Astronomer")
    v.portal(360, 160)
    v.ground(240)
    v.fling()
    v.ground(460)
    v.sign(-160, "BURN THE COLD. FREEZE THE HOT")
    for f, u, element in ((110, -100, "fire"), (235, -100, "ice"), (525, -100, "fire"), (650, -100, "ice")):
        v.moth(f, u, element)
    v.arena("astronomer", x=460, doors=True)
    v.finish(320)


for make in (doors, rings, twins, corner, knight, falling, crossfire, relay, orbit, astronomer):
    make()
