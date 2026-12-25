"""The Equinox: the floating fortress. Every level mixes what two or more worlds taught.

The themes named here are what the level files say, and they decide what fills the pits. The game shows all five in The
Equinox's own look instead (RELOOKED in scripts/level/level_data.gd), because a changed level file clears its times.
"""
from level_kit import Level


def start(id, name, theme, **more):
    v = Level("fortress_" + id, "fortress_" + id, name, theme, **more)
    v.ground(260)
    v.sign(-130, name.upper())
    return v


def fire(v, w=230):
    v.moth(120, -86, "fire")
    v.go(40, "")
    v.do("grab", "f", "f", True, 50)
    v.do("land", "")
    v.ground(w)


def lift(v, h, how, **more):
    v.up_turn(h, how, **more)
    v.checkpoint(70)


def thaw():
    """Fire goes up, ice goes down."""
    v = start("thaw", "Freeze and Thaw", "frost_citadel", wall=150)
    v.pit(165)
    v.ground(140)
    v.checkpoint(-90)
    fire(v)
    v.ground(260)
    lift(v, 300, "hot")
    v.ground(260)
    v.ground(120)
    v.cracks(3)
    # After the ice, never before it: fire melts thin ice.
    v.piece("lantern", at=v.at(80, -34), every=5)
    v.ground(160)
    lift(v, 230, "steam", every=3, lasts=2)
    v.ground(200)
    v.guards(560, [("hopper", 260, -16, 90, ""), ("crab", 400, -20, 50, "")])
    v.ground(160)
    v.checkpoint(-100)
    v.slide(240)
    v.finish(300)


def grown():
    """Jungle puzzles with doors between them."""
    v = start("grown", "Overgrown Sky", "luminous_wilds")
    v.portal(360, 120)
    v.ground(260)
    v.checkpoint(-160)
    v.take("ice", 340)
    v.ground(80)
    v.frozen_fall(200, 6)
    v.ground(240)
    v.checkpoint(-160)
    v.far_switch(560)
    v.checkpoint(20)
    v.take("fire", 340)
    v.vine(200, held="")
    v.snail_lift(180)
    v.ground(200)
    v.checkpoint(-120)
    v.fuse(0, 620, -6, 4.0, "c", 30)
    v.ground(260)
    v.pit(150)
    v.ground(210)
    v.vine(240, "c")
    v.ground(200)
    v.fling()
    v.ground(460)
    v.finish()


def storm():
    """Fights from every world, with the climbs of the fire world between them."""
    v = start("storm", "Storm Front", "ember_sanctum", thick=56, wall=150)
    v.roof = 150
    v.guards(640, [("bat", 260, -132, 1, ""), ("turret", 480, -34, 1, "")])
    v.ground(140)
    lift(v, 236, "moths")
    v.ground(160)
    v.guards(660, [("twin", 260, -34, 20, "s"), ("twin", 500, -34, 20, "s")])
    v.ground(160)
    lift(v, 220, "steam")
    v.ground(160)
    v.guards(640, [("lancer", 470, -34, 1, ""), ("crab", 300, -20, 50, "")])
    v.ground(140)
    fire(v)
    v.ground(260)
    lift(v, 300, "hot")
    v.ground(220)
    v.pit(170)
    v.finish()


def everything():
    """One of everything, one after another."""
    v = start("everything", "Four Seasons", "astral_ruins")
    v.moths([(90, -85, "flow", "fu"), (215, -130, "flow", "f"), (345, -120, "flow", "f")])
    v.ground(160)
    v.checkpoint(-100)
    v.take("ice", 340)
    v.ground(80)
    v.frozen_fall(200, 6)
    v.ground(240)
    v.checkpoint(-160)
    v.portal(360, 160)
    v.ground(160)
    v.checkpoint(-100)
    v.guards(680, [("turret", 470, -34, 1, ""), ("hopper", 300, -16, 90, "")])
    v.ground(140)
    v.checkpoint(-80)
    v.take("fire", 340)
    v.vine(200, held="")
    v.thorns()
    v.checkpoint(-60)
    n = v.switch_gate(780, 250, -190, stays=2.8, mirrors=[(250, -20, "/")], gate=660)
    v.go(120, "")
    v.do("switch", n, v.keys("f"))
    v.ground(780)
    v.checkpoint(-50)
    v.fling()
    v.ground(200)
    # Cool off first: fire melts thin ice.
    v.take("ice", 340)
    v.checkpoint(-60)
    v.cracks(4, 90, 0, 0.4)
    v.ground(200)
    v.slide(240)
    v.finish(300)


def imbalance():
    v = start("imbalance", "The Imbalance", "astral_ruins")
    v.pit(170)
    v.ground(160)
    v.portal(360, 120)
    v.ground(260)
    v.sign(-150, "ICE HURTS FIRE\nFIRE HURTS ICE")
    x = v.at(660)
    v.arena("imbalance")
    v.data["enemies"].append({"kind": "half", "at": list(x)})
    v.finish(320)


for make in (thaw, grown, storm, everything, imbalance):
    make()
