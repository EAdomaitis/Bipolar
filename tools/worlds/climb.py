"""New tricks, for the world called "next" in data/worlds.json. The Portal Climb: a dash jump into a portal keeps its rise, and throws him up and across. Back and forth to the top.
Measured by the portal part of tools/claudebot2/lab.gd: about 240 up and 260 across at best, where a walk-in gives 66 up."""
from level_kit import Level

W = 960  # From wall to wall.
SLAB = 24
# For each floor: how far up the launch has to carry him, how wide the gap is, and who waits: (kind, forward, height, roam).
FLOORS = [
    (100, 190, []),
    (120, 200, [("drone", 560, -32, 60)]),
    (135, 215, [("drone", 480, -32, 50), ("drone", 700, -32, 50)]),
    (145, 220, [("turret", 720, -34, 1)]),
    (155, 230, [("twin", 480, -34, 20), ("drone", 680, -32, 50)]),
    (165, 235, []),
]


def climb():
    v = Level("portal_climb", "portal_climb", "The Portal Climb", "astral_ruins")
    d = v.data
    d["solids"] = []

    def x(f, way):
        return f if way > 0 else W - f

    def box(f, y, w, h, way):
        d["solids"].append([x(f, way) if way > 0 else W - f - w, y, w, h])

    d["spawn"] = [60, 0]
    way, floor, out = 1, 0, -190
    d["solids"].append([0, 0, W, 96])
    # The first run up. Its portal is in the middle, as on every floor after it.
    into = 520
    box(into + 7, -150, SLAB, 150, 1)
    d["signs"].append([150, -110, "DASH, THEN {jump} INTO IT"])
    for i, (up, gap, foes) in enumerate(FLOORS):
        on, back = ("right", "left") if way > 0 else ("left", "right")
        # Where he goes in, and where he comes out: a sill on the wall with a roof, so nobody climbs past it.
        v.piece("portal", a=[into, floor - 31], a_way=back, b=[x(7, way), out - 31], b_way=on, hue=(0.78, 0.55)[i % 2])
        box(0, out, 50, SLAB, way)
        box(0, out - 98, 26, 28, way)
        v.steps.append(["fly", "r" if way > 0 else "l", into])
        shelf = out - up
        is_last = i == len(FLOORS) - 1
        box(gap, shelf, W - gap - (0 if is_last else 120), SLAB, way)
        d["checkpoints"].append([x(gap + 50, way), shelf])
        v.tops.append(shelf)
        ids = []
        for kind, f, u, roam in foes:
            ids.append(len(d["enemies"]))
            d["enemies"].append({"kind": kind, "at": [x(f, way), shelf + u], "roam": roam})
        if ids:
            v.steps.append(["clear", ids, [0, shelf - 200, W, 200], 60])
        if is_last:
            d["goal"] = [x(W - 90, way), shelf]
            v.steps.append(["go", x(W - 60, way), "s"])
            break
        # Down the hole at the end, and back under the shelf for the next run up.
        v.steps.append(["go", x(W - 60, way), ""])
        v.steps.append(["land", ""])
        floor = shelf + 140
        box(330, floor, W - 330, SLAB, way)
        box(306, shelf + SLAB, SLAB, 140, way)
        into, out, way = x(337, way), shelf - 170, -way
    top = shelf - 260
    d["solids"] += [[-24, top, 24, 96 - top], [W, top, 24, 96 - top]]
    v.tops.append(top + 60)
    v.write(W)


climb()
