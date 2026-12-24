"""Plans the BIPOLAR and music shorts: hook x moments x captions x song x length, with every plan checked against all others."""
import json, os, random, collections, sys
import library as L, moments, tl
S = tl.S
AVOID_ICE = True  # the frozen waterfall is being redrawn, so it stays out of every shot
FALLS = {"wilds_falls", "wilds_canopy", "wilds_light"}
def pool():
    M = moments.load(); by = collections.defaultdict(list)
    for m in M: by[m["clip"]].append(m)
    for c, ms in by.items():
        ends = [m["t"] for m in ms if m["kind"] in ("died", "splash")]; froze = [m["t"] for m in ms if m["kind"] == "froze"]
        temps = [m["t"] for m in ms if m["kind"] in ("absorb", "spend", "room", "set")]
        for m in ms:
            m["holds"] = not any(.02 < t - m["t"] < .85 for t in temps); m["survived"] = not any(0 <= e - m["t"] < 2.6 for e in ends)
            m["bad"] = m["level"] in FALLS and any(-3 < m["t"] - f < 3.5 for f in froze) or m["kind"] in ("froze", "end", "back")
            m["id"] = f'{os.path.basename(m["clip"])[:-4]}@{m["t"]:.1f}'
    return [m for m in M if not m["bad"]]
class Planner:
    def __init__(s, seed=1): s.M = pool(); s.R = random.Random(seed); s.used = collections.Counter(); s.plans = []; s.combos = set()
    def pick(s, key, theme, taken, most_used):
        L1 = [m for m in s.M if L.SEL[key](m)]
        lv, w = theme.get("level"), theme.get("world")
        for test in ([lambda m: m["level"] == lv] if lv else [lambda m: m["world"] == w and (theme.get("bosses") or not m["boss"])] if w else [lambda m: True]):
            C = [m for m in L1 if test(m) and all(m["clip"] != c or abs(m["t"] - t) > 1.3 for c, t in taken) and s.used[m["id"]] < most_used and m["t"] + 1.35 < m["last"]]
            if C: break
        else: return None
        cost = lambda m: s.used[m["id"]] + (1.5 if m["world"] == "tutorial" else 0); lo = min(map(cost, C)); C = [m for m in C if cost(m) == lo]; recent = [c for c, _ in taken[-2:]]
        return s.R.choice([m for m in C if m["clip"] not in recent] or C)
    def plan(s, theme_id, hook, secs, song, start, most_used=5, extra=None):
        T = L.A[theme_id]; bpm = tl.song(song)["bpm"]; beat = 60 / bpm; k = 2 if beat * 2 >= .95 else 3 if beat * 3 <= 1.6 else 4 if beat * 4 < 1.9 else 2
        want = max(4, round((secs - 2.6) / (k * beat))); steps = T["steps"]; shots, taken = [], []
        def add(key, beats, text, *more):
            # What the caption says must be on screen, so a missing moment drops the shot instead of showing something else.
            m = s.pick(key, T, taken, most_used) or s.pick(key, T, taken, most_used * 2 + 2)
            if m is None: return False
            taken.append((m["clip"], m["t"])); shots.append([m, beats, text, *more]); return True
        if not add(T["end"], k, hook, True): return None
        if secs > 9: add(steps[0][1], k, None)
        n = want - len(shots) - 1
        if secs <= 9: steps = s.R.sample(steps, 1) if len(steps) > 1 else steps
        weight = sum(x[2] for x in steps); rounds = 1 if n <= weight * 1.6 else 2 if n < weight * 3 else 3; left = n
        for r in range(rounds):
            for j, (texts, key, w) in enumerate(steps):
                q = max(1, round(n / rounds * w / weight)); q = min(q, left); left -= q
                for i in range(q):
                    fast = k > 1 and k % 2 == 0 and r == rounds - 1 and j == len(steps) - 1 and i > 0
                    add(key, k // 2 if fast and k // 2 * beat > .55 else k, (texts[r % len(texts)] if rounds > 1 else s.R.choice(texts)) if i == 0 else None)
        add(T["end"], k, None)
        if len(shots) < 4: return None
        ids = frozenset(m["id"] for m, *_ in shots)
        if any(len(ids & o) > .34 * min(len(ids), len(o)) for o in s.combos): return None
        s.combos.add(ids); s.used.update(ids); return shots
if __name__ == "__main__":
    P = Planner(); c = collections.Counter()
    for k, f in L.SEL.items(): print(k, sum(map(f, P.M)), end="; ")
    print()
