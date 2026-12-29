"""The How to Play shorts: one move each, for people who watch instead of read. python3 tools/video/lessons.py <out folder> [name ...]
Every one has the same parts: "How to play Bipolar" and the move's name, what goes wrong without it, the move slowed down with its real
buttons on a controller, the move at full speed, the $100 challenge, and where to play. NO_PRIZE=1 makes the set for after the contest.
The films are in lesson_specs.py (KEEP=1 uses the ones already made). Times below are steps of the film, 60 a second in the game."""
import json, os, sys
from concurrent.futures import ThreadPoolExecutor
import mk
import formula, lesson_specs as films
from story import OUT, S, run
D = S + "lesson/"
TOP, BAR = 330, 520  # Where the words go: in the sky, or lower when the temperature bar is there.
MID = 895            # Between the two halves of a race.
# Two films, their names and times, and the step both start at.
RACES = {"race": ("race_hold", "HOLD DASH", 293, "race_skate", "SKATE", 224, 0), "slides": ("lip_no", "NO JUMP", 473, "lip_yes", "JUMP AT THE END", 364, 170)}
REB = ("Rebalance_2", 96.02)  # Every lesson has the same song, so the series is known by it.
# [film, first step, seconds, [[step or None for the start, words, height], ...]]
LESSONS = {
 "01_the_buttons": dict(song=REB, name="*THE BUTTONS*", hook=["chain", 60, 2.4], shots=[
   ["b_move", 4, 1.9, [[None, "*STICK*\nMOVE", TOP]]], ["b_jump", 2, 1.9, [[None, "*A*  JUMP\nHOLD IT TO JUMP HIGHER", TOP]]],
   ["b_dash", 0, 2.9, [[None, "*RIGHT TRIGGER*\nDASH", TOP], [46, "HOLD IT TO *SPRINT*", TOP]]], ["shoot", 28, 2.4, [[None, "*X*  SHOOT\nHOLD IT TO CHARGE", BAR]]],
   ["moth", 56, 4.4, [[None, "*B*  REBOUND OFF\nTHINGS THAT GLOW", TOP]]],
   ["rebound_real", 270, 5.2, [[None, "NOW ALL OF IT\n*TOGETHER*", TOP], [420, "NO CONTROLLER?\n*KEYBOARD WORKS TOO*", TOP]]]]),
 "02_skating": dict(song=REB, name="*SKATING*", hook=["skate_hook", 26, 2.4], shots=[
   ["race", 0, 5.3, [[0, "HOLDING DASH IS\n*NOT* THE FASTEST", MID], [150, "", 0], [226, "SKATING IS\n*1.15 SECONDS* FASTER", MID]]],
   ["skate", 2, 7.6, [[None, "1.  *JUMP*", TOP], [9, "2.  TAP *DASH*", TOP], [19, "3.  *LAND*", TOP], [27, "JUMP. DASH. LAND.\n*REPEAT*", TOP]]],
   ["skate_real", 0, 4.9, [[None, "NOW AT *FULL SPEED*", TOP]]]]),
 "03_skate_on_water": dict(song=REB, name="*RUN ON WATER*", hook=["pond_fast", 44, 2.4], shots=[
   ["pond_hold", 20, 5.6, [[None, "IN *ICE STATE*, HOLD DASH\nTO RUN ON WATER", BAR], [90, "BUT IT *BURNS YOUR ICE*", BAR], [136, "NO ICE? *YOU SINK*", BAR]]],
   ["pond_skate", 34, 6.2, [[None, "A QUICK DASH\nIS *FREE*", BAR], [66, "SO *SKATE*: JUMP, DASH,\nLAND, REPEAT", BAR]]],
   ["pond_skate", 130, 2.6, [[None, "ACROSS, AND STILL\n*FULL OF ICE*", BAR]]],
   ["pond_real", 105, 5.0, [[None, "NOW IN A *REAL LEVEL*", BAR]]]]),
 "04_temperature": dict(song=REB, name="*TEMPERATURE*", hook=["hot", 118, 2.2], shots=[
   ["hot", 62, 3.3, [[None, "FIRE HEATS YOU UP", BAR], [122, "TOO HOT?\n*YOU EXPLODE*", BAR]]], ["cold", 62, 3.3, [[None, "ICE COOLS YOU DOWN", BAR], [122, "TOO COLD?\n*YOU FREEZE*", BAR]]],
   ["flow", 62, 3.4, [[None, "ONE OF EACH KEEPS YOU\nIN *FLOW STATE*", BAR]]], ["sprint_off", 50, 2.8, [[None, "OR HOLD DASH AND\n*BURN IT OFF*", BAR]]],
   ["temp_real", 700, 5.0, [[None, "YOUR HEALTH IS ALSO\n*YOUR POWER*", BAR]]]]),
 "05_rebounding": dict(song=REB, name="*REBOUNDING*", hook=["temp_real", 760, 2.4], shots=[
   ["moth", 50, 6.6, [[None, "GET CLOSE AND\n*HOLD B*", TOP], [80, "AIM WITH\nTHE *STICK*", TOP], [108, "LET GO TO *LAUNCH*", TOP]]],
   ["chain", 60, 3.4, [[None, "CHAIN THEM TO CROSS\n*ANYTHING*", TOP]]], ["rebound_real", 296, 5.4, [[None, "YOU GET YOUR\n*DASH BACK* TOO", TOP]]]]),
 "06_charged_shots": dict(song=REB, name="*CHARGED SHOTS*", hook=["charge_fire", 66, 2.3], shots=[
   ["shoot", 26, 1.5, [[None, "TAPPING IS *FREE*", BAR]]], ["shoot", 72, 2.4, [[None, "HOLD *X* TO CHARGE,\nTHEN LET GO", BAR]]],
   ["charge_ice", 36, 3.9, [[None, "ICE MAKES IT\nAN *ICE BLAST*", BAR], [88, "BUT IT USES\n*ALL YOUR ICE*", BAR]]], ["charge_fire", 36, 3.9, [[None, "FIRE MAKES IT\nA *FIREBALL*", BAR], [88, "AND USES\n*ALL YOUR FIRE*", BAR]]],
   ["charge_real", 505, 5.0, [[None, "PICK YOUR *MOMENT*", BAR]]]]),
 "07_ice_and_fire": dict(song=REB, name="*ICE AND FIRE*", hook=["thorns", 58, 2.4], shots=[
   ["wall_flow", 40, 1.5, [[None, "STUCK BEHIND ICE?", TOP]]], ["wall_fire", 40, 3.2, [[None, "DASH IN *FIRE STATE*\nTO BURN THROUGH", BAR]]], ["thorns", 46, 3.2, [[None, "THORNS BURN TOO", BAR]]],
   ["pond_fast", 60, 2.6, [[None, "*ICE STATE* RUNS\nON WATER", BAR]]], ["slide_plain", 100, 2.6, [[None, "AND FLIES DOWN\n*ICE SLIDES*", TOP]]],
   ["power_real", 570, 5.4, [[None, "YOUR STATE DECIDES\n*WHAT YOU CAN DO*", BAR]]]]),
 "08_slide_jump": dict(song=REB, name="*THE SLIDE JUMP*", hook=["slide_jump", 150, 2.4], shots=[
   ["slides", 0, 5.6, [[0, "ONE PRESS MAKES\nALL THE DIFFERENCE", MID], [150, "", 0], [196, "*1.81 SECONDS* FASTER", MID]]],
   ["slide_jump", 174, 5.9, [[None, "WAIT FOR *THE END*\nOF THE ICE", TOP], [212, "THEN *JUMP*", TOP]]],
   ["slide_early", 170, 2.4, [[None, "TOO EARLY IS WORSE\nTHAN *NO JUMP*", TOP]]], ["slide_real", 62, 5.4, [[None, "NOW AT *FULL SPEED*", TOP]]]]),
 "09_wall_jumps": dict(song=REB, name="*WALL JUMPS*", hook=["shaft", 72, 2.3], shots=[
   ["wall_miss", 40, 1.9, [[None, "TOO HIGH TO JUMP?", TOP]]],
   ["shaft_slow", 58, 3.4, [[None, "JUMP *AT* THE WALL,\nTHEN *JUMP AGAIN*", TOP]]], ["shaft", 90, 2.4, [[None, "KEEP GOING.\n*QUICK AND STEADY*", TOP]]],
   ["wall_one", 60, 4.3, [[None, "ONLY ONE WALL?\n*THAT WORKS TOO*", TOP]]],
   ["kiln_real", 225, 5.0, [[None, "NOW IN A *REAL LEVEL*", BAR]]]]),
 "10_cracks": dict(song=REB, name="*CRACKS*", hook=["crack_twice", 120, 2.2], shots=[
   ["crack_twice", 30, 2.4, [[None, "ONE PLAIN HIT\n*CRACKS YOU*", BAR]]], ["crack_twice", 116, 2.0, [[None, "ANOTHER ONE\n*SHATTERS YOU*", BAR]]],
   ["crack_seal", 40, 5.4, [[None, "CRACKED?", BAR], [104, "*CHANGE STATE* AND\nTHE CRACKS SEAL", BAR]]],
   ["temp_real", 700, 5.0, [[None, "FIRE OR ICE,\n*BOTH WORK*", BAR]]]]),
 "11_hot_and_cold": dict(song=REB, name="*HOT AND COLD ROOMS*", hook=["hot_room", 150, 2.2], shots=[
   ["hot_room", 90, 2.8, [[None, "THIS ROOM\n*HEATS YOU UP*", BAR], [178, "WAIT TOO LONG...", BAR]]],
   ["hot_run", 100, 3.4, [[None, "SO *HOLD DASH*\nAND BURN IT OFF", BAR]]],
   ["cold_moth", 100, 3.4, [[None, "TOO COLD?\n*GRAB SOME FIRE*", BAR]]],
   ["kiln_real", 418, 5.0, [[None, "NEVER *STAND STILL*", BAR]]]]),
 "12_portals": dict(song=REB, name="*PORTALS*", hook=["falling_real", 140, 2.3], shots=[
   ["doors_real", 14, 3.0, [[None, "GO IN ONE SIDE,\n*COME OUT THE OTHER*", TOP]]],
   ["falling_real", 4, 3.6, [[None, "YOU KEEP YOUR SPEED,\nSO *FALL IN*", TOP]]],
   ["doors_real", 190, 5.4, [[None, "*DASH IN* TO\nFLY OUT", TOP]]]]),
 "13_hitboxes": dict(song=REB, name="*WHAT HITS YOU*", hook=["boxes_blast", 270, 2.3], shots=[
   ["boxes_keeper", 330, 3.6, [[None, "THE *WHITE BOX* IS YOU.\n*RED* HURTS", TOP]]], ["boxes_keeper", 505, 3.6, [[None, "*GREEN* IS\nYOUR SHOTS", TOP]]],
   ["boxes_blast", 420, 3.0, [[None, "*GOLD* IS WHAT\nYOU CAN REBOUND OFF", TOP]]], ["boxes_knight", 120, 5.0, [[None, "TURN IT ON\nIN *SETTINGS*", TOP]]]]),
 "14_flow_state": dict(song=REB, name="*FLOW STATE*", hook=["flow_line", 134, 2.4], shots=[
   ["flow_tap", 16, 1.9, [[None, "NORMAL SHOTS STOP AT\nTHE *FIRST ENEMY*", TOP]]],
   ["flow_line", 0, 5.6, [[None, "HOLD *X*,\nLET GO", TOP], [72, "IT GOES THROUGH\n*ALL OF THEM*", TOP]]],
   ["flow_targets", 50, 3.0, [[None, "*TARGETS* TOO", TOP]]],
   ["flow_sprint", 40, 3.0, [[None, "FLOW SPRINTS *FASTEST*\nAND NEVER RUNS OUT", TOP]]],
   ["line_bolts", 0, 5.8, [[None, "10 TARGETS,\n*4 CHARGED SHOTS*", TOP]]]]),
 "15_ice_state": dict(song=REB, name="*ICE STATE*", hook=["ice_fall", 150, 2.4], shots=[
   ["ice_freeze", 16, 3.4, [[None, "ICE SHOTS\n*FREEZE ENEMIES*", BAR], [104, "NOW *STAND ON THEM*", BAR]]],
   ["ice_fall", 26, 4.4, [[None, "THEY FREEZE\n*WATERFALLS* TOO", BAR], [104, "THEN YOU CAN\n*CLIMB THEM*", BAR]]],
   ["pond_hold", 20, 5.6, [[None, "HOLD DASH TO\n*SKATE ON WATER*", BAR], [90, "BUT IT *BURNS YOUR ICE*", BAR], [136, "NO ICE? *YOU SINK*", BAR]]],
   ["pond_skate", 34, 6.4, [[None, "PRO MOVE:\n*JUMP, TAP DASH, LAND*", BAR], [84, "ACROSS, AND STILL\n*FULL OF ICE*", BAR]]],
   ["falls_real", 325, 5.0, [[None, "NOW IN A *REAL LEVEL*", BAR]]]]),
 "16_fire_state": dict(song=REB, name="*FIRE STATE*", hook=["fire_hold", 48, 2.4], shots=[
   ["thorns", 46, 3.0, [[None, "DASH TO\n*BURN THORNS*", BAR]]],
   ["fire_blast", 26, 4.2, [[None, "HOT GROUND?\n*HOLD DASH*", BAR], [82, "NOW *JUMP*", BAR]]],
   ["fire_hold", 34, 3.6, [[None, "HOLD DASH AND MOST\nENEMIES DIE IN *ONE HIT*", BAR]]],
   ["fire_air", 34, 3.0, [[None, "JUMP, THEN DASH?\n*SAME THING*", BAR]]],
   ["fire_bonk", 46, 3.4, [[None, "BUT IF YOU\n*LET GO*...", BAR], [88, "*BONK*", BAR]]],
   ["drones_real", 484, 3.4, [[None, "SO *DON'T LET GO*", BAR]]]]),
}

_logs = {}
def moment(film, step):
    """The second of the film at which that step was played."""
    if film in RACES: return step / 60
    if film not in _logs: _logs[film] = json.load(open(f"{D}{film}.json"))
    s = _logs[film]["steps"]; return s[max(0, min(step, len(s) - 1))][0] / 60

def race(name):
    """Two films, one above the other, both from the first step, each with its name and a clock."""
    a, na, ta, b, nb, tb, at = RACES[name]; go = [json.load(open(f"{D}{x}.json"))["go"] / 60 + at / 60 for x in (a, b)]; secs = max(6.5, (max(ta, tb) - at) / 60 + 1.5); ins = []; H = formula.H
    for x, g in zip((a, b), go): ins += ["-ss", f"{g:.3f}", "-i", f"{D}{x}.mp4"]
    for k, (n, t) in enumerate(((na, ta), (nb, tb))):
        z = formula.clock_file(f"{D}{name}{k}.raw", n, t, at, round(secs * 60)); ins += ["-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{z[0]}x{z[1]}", "-r", "30", "-i", f"{D}{name}{k}.raw"]
    run(*ins, "-filter_complex", f"[0:v]crop=1080:680:0:640,fps=60,tpad=stop_mode=clone:stop_duration=30[p];[1:v]crop=1080:680:0:640,fps=60,tpad=stop_mode=clone:stop_duration=30[q];color=black:s=1080x1920:r=60[z];[z][p]overlay=0:{formula.TOP}[z1];[z1][q]overlay=0:{formula.LOW}[z2];"
        f"[z2][2:v]overlay=8:{formula.TOP + 6}[z3];[z3][3:v]overlay=8:{formula.LOW + 6}[v];[1:a]apad[s]", "-map", "[v]", "-map", "[s]", "-t", f"{secs}", *OUT, f"{D}{name}.mp4")
    for k in (0, 1): os.remove(f"{D}{name}{k}.raw")

def make(name, out):
    d = LESSONS[name]; song, at = d["song"]; beats = json.load(open(f"{S}songs/{song}.beat.json"))["beats"]; title = f"{S}title/{formula.FILM[song]}"
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - at)); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    now, segs, caps = 0.0, [], []
    def cut(secs): return min(bs, key=lambda b: abs(b - (now + secs)))
    hook = d["hook"]; till = cut(hook[2]); segs.append([f"{D}{hook[0]}.mp4", moment(hook[0], hook[1]), till - now])
    y = BAR - 30 if films.F.get(hook[0], {}).get("meter") else TOP
    caps += [[now, till, "HOW TO PLAY BIPOLAR", "cap", y - 20], [now, till, d["name"], "big", y + 110]]; now = till
    for f, step, secs, words in d["shots"]:
        till = cut(secs); start = moment(f, step); segs.append([f"{D}{f}.mp4", start, till - now])
        for i, w in enumerate(words):
            a = now + (0 if w[0] is None else max(0, moment(f, w[0]) - start)); b = now + (moment(f, words[i + 1][0]) - start) if i + 1 < len(words) else till
            if w[1] and min(b, till) - a > .1: caps.append([a, min(b, till), w[1], "cap", w[2]])
        print(f"  {name} {now:5.2f} {f}"); now = till
    till = cut(3.9); last = d["shots"][-1]; segs.append([f"{D}{last[0]}.mp4", moment(last[0], last[1]) + .3, till - now])
    prize = [[now, till, formula.BIG, "huge", 720], [now, till, formula.PRIZE, "cap", 1030]]
    if "NO_PRIZE" not in os.environ: prize.append([now, till, "ENDS DECEMBER 31", "small", 1190])
    dim = [now, till]; now = till; end = cut(4.9) - now; segs.append([segs[-1][0], segs[-1][1], end])
    for a, b, w, *_ in caps:  # Every line stays up long enough to read.
        need = .5 + .2 * len(w.replace("*", "").split()); 
        if b - a < need - .15: print(f"  !! {name} '{w!r}' is up {b - a:.2f} s, needs {need:.2f}")
    spec = dict(segs=segs, caps=caps + prize, end=end, end_image=formula.end_card(False), name=[title + "_bare.mp4", 6.8], music=f"{S}songs/{song}.wav", music_at=t0, sfx=.8, calm={i: formula.CALM for i in range(len(segs))},
        level=f"volume={.75 if song == 'Rebalance_2' else 1},alimiter=limit=0.89:level=0", mus=1, rate="12M", game_until=dim[0], dim=dim)
    os.makedirs(out, exist_ok=True); mk.build(spec, f"{out}/{name}.mp4"); return f"{name} {now + end:.1f} s"

def against_bot(level):
    """His best run above ClaudeBot 2.0's, for watching: python3 tools/video/lessons.py vs <level ...> writes lesson/vs_<level>.mp4."""
    count = lambda which: len([0 for part in films.tape(level, which).split(",") for _ in range(int(part.split("x")[1]))])
    for who, which in (("me_", "tapes"), ("bot_", "best")): films.F[who + level] = dict(films.WIDE, level=level, keys=films.tape(level, which)); print(films.film(who + level), flush=True)
    RACES["vs_" + level] = ("me_" + level, "SPANKYMCCRACKEN", count("tapes"), "bot_" + level, "CLAUDEBOT 2.0", count("best"), 0); race("vs_" + level); return level

if __name__ == "__main__" and sys.argv[1] == "vs":
    with ThreadPoolExecutor(3) as pool: list(pool.map(against_bot, sys.argv[2:]))
elif __name__ == "__main__":
    names = [n for n in LESSONS if not sys.argv[2:] or any(n.startswith(a) for a in sys.argv[2:])]
    used = {f for n in names for f in [LESSONS[n]["hook"][0]] + [s[0] for s in LESSONS[n]["shots"]]}
    raw = {x for f in used for x in ([RACES[f][0], RACES[f][3]] if f in RACES else [f])}
    todo = [f for f in sorted(raw) if "KEEP" not in os.environ or not os.path.exists(f"{D}{f}.mp4")]
    with ThreadPoolExecutor(4) as pool:
        for line in pool.map(films.film, todo): print(line, flush=True)
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(race, [f for f in used if f in RACES]))
        for line in pool.map(lambda n: make(n, sys.argv[1]), names): print(line, flush=True)
