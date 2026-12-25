"""The three-day journey video: the game at each hour, with the same run or fight wiping from its old look to its new one.
    python3 tools/video/journey.py <out folder> [pairs]
Hours are counted from the first save in Git (2026-12-21 22:07) to the save each picture was filmed from. The bot plays the same way every time,
so an old and a new film of one fight match frame for frame. Style rules are story.py's."""
import json, os, sys
from concurrent.futures import ThreadPoolExecutor
import mk
from story import OPEN, S, TITLE, run, OUT
SONG, FILM, BEAT = "Rebalance_2", "rebalance", .4
HOUR, WORDS = 540, 700  # Heights of the hour and the words under it: in the sky, clear of Kelvin, the bosses and their names.
# name: (old film, its start, new film, its start, seconds, when the wipe starts, how long it takes)
PAIRS = {"rooms": ("rec_now/day1", .4, "rec_now/day14", .4, 6.4, 2.8, .8),
         "rootmother": ("rec_old/wilds_rootmother_0", 8.6, "rec_now/wilds_rootmother", 8.6, 5.6, 2.0, .8),
         "lockjaw": ("rec_old/wilds_lockjaw_1", 3.7, "rec_now/wilds_lockjaw", 3.7, 4.8, 1.6, .8)}
def pair(item):
    name, (a, at, b, bt, secs, w, d) = item; clean = "setpts=PTS-STARTPTS,scale=1080:1920,setsar=1,format=yuv420p"
    run("-ss", str(at), "-t", str(secs), "-i", f"{S}{a}.mp4", "-ss", str(bt + w), "-t", str(secs - w), "-i", f"{S}{b}.mp4", "-f", "lavfi", "-t", str(secs), "-i", "color=white:s=10x1920:r=60",
        "-filter_complex", f"[0:v]{clean},trim=0:{w + d:.3f},fps=60,settb=1/60[a];[1:v]{clean},fps=60,settb=1/60[b];[a][b]xfade=transition=wiperight:duration={d}:offset={w}[x];[x][2:v]overlay=x='(t-{w})/{d}*1080-5':enable='between(t,{w},{w + d})'[v];"
        f"[0:a]atrim=0:{w + d}[p];[1:a]asetpts=PTS-STARTPTS[q];[p][q]acrossfade=d={d}[s]", "-map", "[v]", "-map", "[s]", *OUT, f"{S}rec_now/pair_{name}.mp4")
def hour(t, n): return [t, f"*HOUR {n}*", "cap", HOUR]
def two(name, a, b, low):  # The hour changes as the line passes the middle.
    w, d = PAIRS[name][5:]; return [f"rec_now/pair_{name}", 0, PAIRS[name][4], [hour(0, a) + [w + d / 2], hour(w + d / 2, b) + [99], *low]]
SHOTS = OPEN + [
    TITLE[:3] + [[[0, "in *3 days*\nhere's how it went"]]],
    two("rooms", 2, 14, [[0, "One empty *room*"], [3.2, "Then a *world*"]]),
    ["wide/temperature_room", 3.9, 2.4, [hour(0, 21), [0, "Then *fire* and *ice*"]]],
    ["wide/menus_drones_ghosts", 7.7, 2.4, [hour(0, 28), [0, "Then things that\n*shoot back*"]]],
    ["rec_old/ember_throat_0", 10.0, 1.2, [hour(0, 51), [0, "Then *4 worlds*\n40 levels"]]],
    ["rec_old/frost_bridge_0", 7.0, 1.2, [hour(0, 51), [0, "Then *4 worlds*\n40 levels"]]],
    ["rec_old/astral_doors_0", 6.5, 1.2, [hour(0, 51), [0, "Then *4 worlds*\n40 levels"]]],
    ["rec_old/ember_wyrm_0", 14.0, .8, [hour(0, 51), [0, "And *9 bosses*"]]],
    ["rec_old/astral_knight_0", 9.9, .8, [hour(0, 51), [0, "And *9 bosses*"]]],
    ["rec_old/fortress_imbalance_0", 13.3, .8, [hour(0, 51), [0, "And *9 bosses*"]]],
    ["rec_old/charged_0", 2.2, 2.8, [hour(0, 51), [0, "But it looked *basic*"]]],
    ["rec_now/charged", 2.2, 2.8, [hour(0, 73), [0, "So I *rebuilt* it"]]],
    two("rootmother", 51, 73, [[0, "Then the *bosses*"], [2.0, ""]]),
    two("lockjaw", 51, 73, []),
    ["rec_now/temperature", 3.6, 2.4, [[0, "Burn *hot*", "cap", 520]]],
    ["rec_now/frost_bridge", 6.5, 2.4, [[0, "Slide *cold*", "cap", 520]]],
    ["rec_now/frost_minotaur", 17.0, 3.2, [[0, "Stay *balanced*", "cap", 500]]],
    ["rec_now/wilds_rootmother", 51.4, 2.4, [[0, "Can you\n*beat it?*", "cap", 1710]]]]
def make(out):
    song = json.load(open(f"{S}songs/{SONG}.beat.json")); beats = song["beats"]; need = sum(x[2] for x in SHOTS) + 3.2; at = max(b for b in song["starts"] if b + need < song["length"])
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - at)); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    def title_at(now, near): k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); return min((b for i, b in enumerate(beats) if i % 4 == k % 4 and b < 12), key=lambda b: abs(b - near))
    now, segs, caps = 0.0, [], []
    for c, at, secs, words in SHOTS:
        till = min(bs, key=lambda b: abs(b - (now + secs)))
        segs.append([f"{S}title/{FILM}.mp4", title_at(now, 6.8), till - now] if c == "TITLE" else [f"{S}{c}.mp4", at, till - now])
        for w in words:
            if not w[1]: continue
            top = len(w) > 3 and w[3] == HOUR; stop = w[4] if len(w) > 4 else min([x[0] for x in words if x[0] > w[0] and not (len(x) > 3 and x[3] == HOUR)] + [99]) if not top else 99
            caps.append([now + w[0], min(now + stop, till), w[1], *(w[2:4] or ["cap"] + ([] if c == "TITLE" else [WORDS + 28 * w[1].count("\n")]))])
        now = till
    joined = []  # The same words over several cuts stay up without a flicker.
    for c in caps:
        old = next((j for j in joined if j[2:] == c[2:] and abs(j[1] - c[0]) < .03), None)
        if old: old[1] = c[1]
        else: joined.append(c)
    end = next(b for b in bs if b >= now + 2.9) - now; segs.append([segs[-1][0], segs[-1][1], end])
    os.makedirs(out, exist_ok=True); f = f"{out}/3_days.mp4"
    mk.build(dict(segs=segs, caps=joined, end=end, name=[f"{S}title/{FILM}_bare.mp4", title_at(now, 3)], music=f"{S}songs/{SONG}.wav", music_at=t0, sfx=1.0, mus=.75, rate="12M"), f); print(f, round(now + end, 1), "s")
if __name__ == "__main__":
    if "pairs" in sys.argv:
        with ThreadPoolExecutor(3) as p: list(p.map(pair, PAIRS.items()))
    make(sys.argv[1])
