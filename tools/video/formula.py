"""Shorts built on SpankyMcCracken's formula: hook, problem, story, conclusion.
    python3 tools/video/formula.py <out folder> [name ...]
HOOK (0 to 2 seconds) something already happening and one short line. PROBLEM why this exists. STORY what happens, one line at a time.
CONCLUSION always the same: the $100 challenge, where to play, and who made the music. SHORTS_FORMULA.md, beside the shorts in Drive, explains it.
Races stack SpankyMcCracken's recorded run over the bot's, both from the first step, each with its own clock. FILMS at the end says how each was filmed.
Cuts land on the beat and the floor lights follow the song. A line that is up too briefly to read stops the build (see ads.need)."""
import json, os, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw
import mk
from ads import check, need
from story import OUT, S, run
D = S + "sh10/"
SESSION = S + "sess/session.mp4"
CAM = "crop=780:630:3060:1530"  # His camera in the session of 2026-12-28.
TOP, H, BAND = 110, 680, 210  # Two pictures, 1080 x 680, with a band for the words between them.
MID, LOW = TOP + H + BAND // 2, TOP + H + BAND
PRIZE = "TO THE FIRST PERSON\nTO *BEAT MY TIMES*"
BIG = "*$100*"
if "NO_PRIZE" in os.environ: BIG, PRIZE = "*YOUR TURN*", "BEAT MY TIMES"  # A set that promises nothing, for when the prize has no written rules yet.
FILM = {"Vid03FlowV4": "flow_v4", "Vid03FlowV3": "flow_v3", "Rebalance_2": "rebalance"}

def label(name, ticks, done):
    if ticks is None: return f"*{name}*"
    t = f"{ticks * 100 // 60 // 100}.{ticks * 100 // 60 % 100:02d}"; return f"*{name} {t}*" if done else f"*{name}* {t}"
def clock_file(path, name, ticks, first, frames, shown=True):
    """A name and a running clock, one small raw picture for every two frames. When the run is over the whole of it turns white."""
    size = mk.text_image(label(name, max(ticks, 600) if shown else None, True), 6, 1000, 4).size
    with open(path, "wb") as o:
        for i in range(frames // 2 + 1):
            now = first + i * 2; pic = Image.new("RGBA", size); pic.alpha_composite(mk.text_image(label(name, min(now, ticks) if shown else None, now >= ticks), 6, 1000, 4)); o.write(pic.tobytes())
    return size

def race(out, level, human, bot, secs, first=0.0, cam=None, wide=False, clocks=True, heard=0):
    """Only one of the two is heard: 0 is him, 1 the bot. `first`: seconds into both runs. `cam`: the second of the session at which his run began, to show him playing that very run."""
    n = round(secs * 60); f = round(first * 60); t = D + out; a = clock_file(t + "1.raw", "HUMAN", human, f, n, clocks); b = clock_file(t + "2.raw", "CLAUDE'S BOT", bot, f, n, clocks)
    fit = f"scale=1080:-2,crop=1080:608,pad=1080:{H}:0:36:black" if wide else f"scale=-2:{H},crop=1080:{H}"
    ins = ["-ss", f"{min(first, human / 60 + 2):.3f}", "-i", f"{D}{level}_spankymccracken.mp4", "-ss", f"{first:.3f}", "-i", f"{D}{level}_claude.mp4"]
    for k, z in (("1", a), ("2", b)): ins += ["-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{z[0]}x{z[1]}", "-r", "30", "-i", f"{t}{k}.raw"]
    fc = f"[0:v]fps=60,tpad=stop_mode=clone:stop_duration=60,{fit}[p];[1:v]fps=60,tpad=stop_mode=clone:stop_duration=60,{fit}[q];color=black:s=1080x1920:r=60[z];[z][p]overlay=0:{TOP}[z1];[z1][q]overlay=0:{LOW}[z2];[z2][2:v]overlay=8:{TOP + 4}[z3];[z3][3:v]overlay=8:{LOW + 4}[z4];"
    if cam is not None:
        ins += ["-ss", f"{cam + first:.3f}", "-t", f"{secs + 1}", "-i", SESSION]
        fc += f"[4:v]fps=60,{CAM},scale=280:226,pad=290:236:5:5:white[c];[z4][c]overlay=774:{TOP + 16}[v];"
    else: fc += "[z4]null[v];"
    fc += f"[{heard}:a]apad[s]"
    run(*ins, "-filter_complex", fc, "-map", "[v]", "-map", "[s]", "-t", f"{secs}", *OUT, t + ".mp4")
    os.remove(t + "1.raw"); os.remove(t + "2.raw")

TALK = {"s_win": (0, 3.4), "s_2": (.55, 1.95), "s_3": (.85, 2.35)}  # When he speaks in each piece of his recording.
def session(out, at, secs, left=300, part=None):
    """A piece of his own recording: the game above, his camera below, the picture unchanged.
    Only his words are heard: the rest of its sound is the game's own music, which would play over the short's."""
    a, b = TALK.get(out, (0, 0)); part = part or f"2670:1682:{left}:0"
    run("-ss", f"{at}", "-t", f"{secs + .3}", "-i", SESSION, "-filter_complex",
        f"[0:v]fps=60,split[g][c];[g]crop={part},scale=1080:{H}[g1];[c]{CAM},scale=1080:872[c1];color=black:s=1080x1920:r=60[z];[z][g1]overlay=0:{TOP}[z1];[z1][c1]overlay=0:{LOW}[v];[0:a]volume=14dB,alimiter=limit=0.8,volume='clip(min((t-{a}+0.05)/0.05,({b}+0.15-t)/0.15),0,1)*{int(b > 0)}':eval=frame[s]",
        "-map", "[v]", "-map", "[s]", "-t", f"{secs}", *OUT, f"{D}{out}.mp4")

ASK = "A FROZEN BRIDGE WITH\nA DRAGON AT THE END"
def make_level(out="make", secs=11.0):
    """Above, a level put together by hand in the game's own editor. Below, the same asked of an AI in words, and the level it wrote."""
    typing, box = 3.2, (60, 210, 1020, 470)
    with open(D + "type.raw", "wb") as o:
        for i in range(round(secs * 30)):
            k = min(len(ASK), int(i / 30 / (typing - .6) * len(ASK))); im = Image.new("RGB", (1080, H)); d = ImageDraw.Draw(im); d.rectangle(box, outline="white", width=6)
            wide = max(map(len, ASK.split("\n"))) + 1; row = "\n".join(r.ljust(wide) for r in (ASK[:k] + " ").split("\n")); im.paste(mk.text_image("ASK ANY AI", 7), (330, 80), mk.text_image("ASK ANY AI", 7)); t = mk.text_image(row, 7, 1000, 5)
            im.paste(t, (100, 240), t); o.write(im.tobytes())
    run("-i", f"{S}trailer/screen_build.mp4", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"1080x{H}", "-r", "30", "-i", D + "type.raw", "-ss", "1.6", "-i", f"{S}trailer/b_dragon.mp4", "-filter_complex",
        f"[0:v]fps=60,tpad=stop_mode=clone:stop_duration=20,scale=1080:608,pad=1080:{H}:0:36:black[p];[1:v]fps=60,trim=0:{typing},setpts=PTS-STARTPTS,setsar=1,format=yuv420p[t];[2:v]fps=60,scale=-2:{H},crop=1080:{H},setsar=1,format=yuv420p[d];[t][d]concat=n=2:v=1[q];"
        f"color=black:s=1080x1920:r=60[z];[z][p]overlay=0:{TOP}[z1];[z1][q]overlay=0:{LOW}[v];[2:a]adelay={int(typing * 1000)}:all=1,apad[s]", "-map", "[v]", "-map", "[s]", "-t", f"{secs}", *OUT, f"{D}{out}.mp4")
    os.remove(D + "type.raw")

def portals():
    """Both ends of the portal in the Mirror Knight's room, at the same moments of the same run: his shots go in above and come out below."""
    run("-i", D + "knightin.mp4", "-i", D + "knightout.mp4", "-filter_complex", f"[0:v]fps=60,crop=1524:960:60:120,scale=1080:{H}[p];[1:v]fps=60,crop=1524:960:250:120,scale=1080:{H}[q];color=black:s=1080x1920:r=60[z];[z][p]overlay=0:{TOP}[z1];[z1][q]overlay=0:{LOW}[v];[0:a]apad[s]",
        "-map", "[v]", "-map", "[s]", "-t", "8.5", *OUT, D + "portals.mp4")

def end_card(own=True):
    """`own` also credits SpankyMcCracken's songs. Leave it out of a video that only has MinkyBoodle's."""
    im = Image.new("RGBA", (1080, 1920), (0, 0, 0, 225))
    def put(t, y): im.alpha_composite(t, ((1080 - t.width) // 2, y)); return y + t.height
    put(mk.text_image("*PLAY FREE AT*\nSPANKYLABS.COM", 11, 1000), 610); p = mk.pose("pg_wave", 380); im.alpha_composite(p, ((1080 - p.width) // 2, 905))
    if not own: put(mk.text_image("MUSIC BY MY BROTHER,\n*MINKYBOODLE*", 6, 1000, 5), 1330); return im
    put(mk.text_image("REAL MUSIC BY MY BROTHER,\n*MINKYBOODLE*", 5, 1000, 5), 1290); put(mk.text_image("AI MUSIC BY\n*SPANKYMCCRACKEN*", 5, 1000, 5), 1440); return im

CALM = -18  # The loudest a game sound may be, in dB. The song is at about -1.
M, U = MID, 1400  # Where the words go: between two pictures, or low on an upright one.
WISH = "\"I WISH SOMEONE COULD\nMAKE A GAME YOU COULDN'T\n*EASILY BEAT*\""
HOT = ["u_hot", .75, 2.3, [[0, "TOO HOT? *YOU EXPLODE*", U]]]
COLD = ["u_cold", 1.15, 2.3, [[0, "TOO COLD? *YOU FREEZE*", U]]]
FLOW = ["u_temp", 11.3, 3.4, [[0, "FIND BALANCE IN\n*FLOW STATE*", U]]]
HEALTH = ["u_temp", 1.0, 2.9, [[0, "YOUR *TEMPERATURE*\nIS YOUR HEALTH", U]]]
MICRO = ["mirror", 0, 2.7, [[0, "*MICRO SPEEDRUNS*", M]]]
MAKE = ["make", 0, 7.2, [[0, "*INFINITE*\n*CUSTOMIZABILITY*", M], [2.4, "BUILD LEVELS YOURSELF,\nOR *ASK AI*", M]]]
def hug(words=WISH, at=0, secs=5.0): return ["win_hug", at, secs, [[0, words, 793]]]
NEED = "I BEAT THE AI ON EVERY LEVEL.\nNOW I NEED *REAL COMPETITION*"
# [film, its start in seconds, seconds, [[seconds in, words, height], ...]]. Empty words clear the picture, so there is time to just look.
SHORTS = {
 "01_the_pitch": dict(song="Vid03FlowV4", at=64.354, shots=[["bridge", 2.2, 2.1, [[0, "*HUMAN* VS *AI*", M]]], hug(),
   ["TITLE", 0, 4.0, [[0, "SO I'M MAKING THE ULTIMATE\n2D PLATFORMER *OPTIMIZER*", 1440]]], HEALTH, HOT, COLD, FLOW, MICRO, MAKE], last="mirror"),
 "02_pitch_wish_first": dict(song="Vid03FlowV4", at=90.064, shots=[hug(), ["TITLE", 0, 3.0, [[0, "SO I *MADE ONE*", 1440]]], HOT, COLD, FLOW,
   ["bridge", 7.0, 3.6, [[0, "THEN I RACED *THE AI*\nAND WON", M]]]], last="bridge"),
 "03_too_hot_too_cold": dict(song="Vid03FlowV4", at=47.213, shots=[HOT, COLD, hug(), ["TITLE", 0, 2.6, [[0, "SO I *MADE ONE*", 1440]]], HEALTH,
   ["u_temp", 5.0, 2.6, [[0, "FIRE HEATS YOU UP", U]]], ["u_temp", 7.6, 2.6, [[0, "ICE COOLS YOU DOWN", U]]], FLOW], last="u_temp"),
 "04_i_beat_claude": dict(song="Rebalance_2", at=115.2, shots=[["s_win", 0, 4.4, [[0, "\"YES! *I BEAT CLAUDE*\"", M]]], ["a_bot", 0, 4.0, [[0, "MY AI KEPT *BEATING ME*\nAT MY OWN GAME", M]]],
   ["s_1", 0, 2.6, [[0, "*38.51.* I LOST", M]]], ["s_2", 0, 2.6, [[0, "*33.11.* STILL LOST", M]]], ["s_3", 0, 3.0, [[0, "*32.96.* \"I STILL LOST\"", M]]],
   ["s_last", 0, 2.4, [[0, "ONE MORE TRY", M]]], ["s_win", .5, 3.9, [[0, "*29.08.* I WON\nBY *1.66 SECONDS*", M]]], ["a_since", 0, 5.4, [[0, "SINCE THEN I GOT\n*FASTER*", M], [2.6, "", 0], [3.4, "*25.28*", M]]]], last="a_bot"),
 "05_human_vs_ai": dict(song="Vid03FlowV4", at=90.064, shots=[["bridge", 0, 21.6, [[0, "*HUMAN* VS *AI*", M], [2.2, "", 0], [2.6, "MY GIRLFRIEND WANTED A GAME\nI *COULDN'T EASILY BEAT*", M], [6.6, "", 0], [7.2, "SO I MADE ONE,\nAND *THE AI* PLAYS IT TOO", M], [11.4, "", 0], [15.4, "WHO *WINS?*", M], [17.2, "", 0], [19.0, "I WON BY\n*1.25 SECONDS*", M]]]], last="bridge"),
 "06_who_won": dict(sfx=.4, song="Vid03FlowV4", at=90.064, shots=[["outrun", 0, 2.1, [[0, "*WHO WON?*", M]]], ["outrun", 0, 2.1, [[0, "WATCH *AGAIN*", M]]],
   ["crossfire", 9.0, 5.0, [[0, NEED, M]]], ["outrun", 0, 2.1, [[0, "LAST *CHANCE*", M]]], ["outrun_end", 0, 3.4, [[0, "I WON BY\n*0.07 SECONDS*", M]]]], last="outrun_end"),
 "07_portal_boss": dict(song="Vid03FlowV4", at=107.205, shots=[["knight", 0, 3.2, [[0, "HE BLOCKS EVERY SHOT\n*FROM THE FRONT*", M]]], ["portals", 2.14, 5.8, [[0, "SO I SHOOT *AWAY* FROM HIM", M], [2.7, "", 0], [2.8, "THROUGH A PORTAL,\n*INTO HIS BACK*", M]]],
   ["knight", 7.5, 5.2, [[0, "DONE IN *7.81 SECONDS*", M], [2.3, "", 0], [2.6, "THE AI IS\n*STILL FIGHTING*", M]]], ["knight_end", 0, 5.2, [[0, NEED, M]]]], last="portals"),
 "08_final_boss": dict(sfx=.6, song="Rebalance_2", at=96.02, shots=[["boss", 0, 24.0, [[0, "FINAL BOSS:\n*HUMAN* VS *AI*", M], [2.6, "", 0], [4.0, "SHE'S *ICE.* HE'S *FIRE*", M], [6.4, "", 0], [8.4, "THEN THEY *MERGE*", M], [10.4, "", 0], [17.7, "I *BEAT THEM*", M], [19.6, "", 0], [20.0, "THE AI NEEDED\n*34 MORE SECONDS*", M]]],
   ["TITLE", 0, 4.0, [[0, "THINK YOU CAN BEAT\nTHE ONE, THE ONLY *PSEUDOGOD?*", 1440]]]], last="boss"),
 "09_make_a_level": dict(song="Vid03FlowV4", at=55.783, shots=[["make", 0, 10.4, [[0, "MAKE A LEVEL\n*I CAN'T BEAT*", M], [2.6, "", 0], [3.6, "BUILD IT YOURSELF,\nOR *ASK AI*", M], [6.8, "", 0], [7.4, "THEN *PLAY IT*", M]]], ["crossfire", 9.0, 5.0, [[0, NEED, M]]]], last="make"),
 "10_beat_233_seconds": dict(sfx=.5, song="Rebalance_2", at=88.026, shots=[["u_mirrorr", 0, 2.6, [[0, "BEAT THIS IN\n*2.33 SECONDS*", 420]]], ["mirrorr", 0, 6.8, [[0, "THE AI *CAN'T*", M], [2.3, "", 0], [2.7, "I'M *DONE*", M], [4.4, "IT TOOK *6.35*", M]]],
   ["u_mirrorr", 0, 4.8, [[0, NEED, 420]]]], last="u_mirrorr"),
 "11_god_gamer": dict(sfx=.6, song="Vid03FlowV4", at=64.354, shots=[["u_imb", 13.9, 3.0, [[0, "ARE YOU ACTUALLY\n*GOOD AT GAMES?*", U]]], ["u_mino", 5.0, 3.2, [[0, "EVERYONE SAYS THEY ARE.\nLET'S *PROVE IT*", U]]],
   ["u_aval", 6.0, 4.3, [[0, "I'M MAKING THE ULTIMATE\n2D GAME OF *SKILL*", U]]], ["make", 0, 5.4, [[0, "IT'S *OPEN SOURCE*, SO WE\nALL DECIDE WHAT GOES IN", M]]],
   ["u_blast", 4.0, 3.8, [[0, "THEN 3D. THEN\n*EVERY KIND OF GAME*", U]]], ["s_board", 0, 4.6, [[0, "YOUR RANK IS YOUR\n*GAMER CRED*", M]]]], last="u_imb"),
}
def files():
    """Every stacked picture, made once."""
    B = 2294.15 - 1132 / 60  # His record on Icefall Bridge ends at 2294.15 in the session.
    return dict(bridge=lambda: race("bridge", "frost_bridge", 1132, 1207, 22.5, cam=B), outrun=lambda: race("outrun", "puzzle_outrun_it", 76, 80, 2.3, wide=True, clocks=False), outrun_end=lambda: race("outrun_end", "puzzle_outrun_it", 76, 80, 5, first=1.071, wide=True),
        crossfire=lambda: race("crossfire", "astral_crossfire", 844, 895, 14.5), knight=lambda: race("knight", "knightw", 469, 1647, 14.4, wide=True), portals=portals, knight_end=lambda: race("knight_end", "knightw", 469, 1647, 9, first=22.499, wide=True, heard=1),
        boss=lambda: race("boss", "bossr", 1174, 3233, 25, wide=True), mirror=lambda: race("mirror", "targets_mirror", 140, 381, 9, wide=True), mirrorr=lambda: race("mirrorr", "mirrorr", 140, 381, 9, wide=True), make=make_level,
        s_win=lambda: session("s_win", 979.05, 9), win_hug=win_hug, a_bot=lambda: over_face("a_bot", "astro_claude", 21.5, 742, 5, "CLAUDE'S BOT"), s_1=lambda: session("s_1", 755.1, 4), s_2=lambda: session("s_2", 815.3, 4), s_3=lambda: session("s_3", 929.4, 4), s_board=lambda: session("s_board", 330.6, 5.6, 0), s_last=lambda: session("s_last", 975.75, 3, part="3056:1924:0:0"), a_since=lambda: race("a_since", "astro", 1517, 1845, 9, first=21.6, wide=True))

def win_hug():
    """The boss he beat on his first try, above, and the moment his girlfriend came over, below. Two recordings, both his own; nobody in them is changed."""
    run("-ss", "0.6", "-i", S + "story/jelly.mp4", "-ss", "5.9", "-i", S + "story/hug.mp4", "-filter_complex", "[0:v]fps=60,crop=1080:622:0:0[g];[1:v]fps=60[h];[h][g]overlay=0:0:shortest=1[v];anullsrc=r=48000:cl=stereo[s]",
        "-map", "[v]", "-map", "[s]", "-t", "5.3", *OUT, D + "win_hug.mp4")

def over_face(out, film, at, cam, secs, name):
    """A run filmed again from its recording, above, and his camera at second `cam` of the session, below. His own recording cannot be used for this: his camera covers a corner of it, and he fights there."""
    t = mk.text_image(f"*{name}*", 6, 1000, 4); t.save(f"{D}{out}.png")
    run("-ss", f"{at:.3f}", "-i", f"{D}{film}.mp4", "-ss", f"{cam:.3f}", "-t", f"{secs + 1}", "-i", SESSION, "-i", f"{D}{out}.png", "-filter_complex",
        f"[0:v]fps=60,scale=1080:608[g];[1:v]fps=60,{CAM},scale=1080:872[c];color=black:s=1080x1920:r=60[z];[z][g]overlay=0:{TOP + 36}[z1];[z1][c]overlay=0:{LOW}[z2];[z2][2:v]overlay=8:{TOP + 40}[v];[0:a]apad[s]",
        "-map", "[v]", "-map", "[s]", "-t", f"{secs}", *OUT, f"{D}{out}.mp4"); os.remove(f"{D}{out}.png")

def make(name, out, only_check=False):
    d = SHORTS[name]; song = json.load(open(f"{S}songs/{d['song']}.beat.json")); beats = song["beats"]; film = f"{S}title/{FILM[d['song']]}"
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - d["at"])); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    def bar(now, near): k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); return min((b for i, b in enumerate(beats) if i % 4 == k % 4 and b < 12), key=lambda b: abs(b - near))
    now, segs, caps, talk = 0.0, [], [], []
    def cut(secs): return min(bs, key=lambda b: abs(b - (now + secs)))
    for c, at, secs, words in d["shots"] + [["PRIZE", 0, 3.9, []]]:
        till = cut(secs)
        if c == "TITLE": segs.append([film + ".mp4", bar(now, 6.8), till - now])
        elif c == "PRIZE":
            f = f"{D}{d['last']}.mp4"; segs.append([f, .6, till - now]); lines = [[now, till, BIG, "huge", 720], [now, till, PRIZE, "cap", 1030]]
        else:
            if c[:2] not in ("s_", ".."): lit = json.load(open(f"{S}songs/{d['song']}.beat.json"))["beats"]; at = min(lit, key=lambda b: abs(b - at))  # Its floor lights start on the beat.
            segs.append([f"{D}{c}.mp4", at, till - now])
            if c in TALK: talk.append([max(now, now + TALK[c][0] - at), min(till, now + TALK[c][1] - at)])
        for i, w in enumerate(words):
            a = now + w[0]; b = now + words[i + 1][0] if i + 1 < len(words) else till
            if w[1]: caps.append([a, b, w[1], "cap", w[2]])
        if not only_check: print(f"  {name} {now:5.2f} {c}")
        now = till
    end = cut(4.9) - now; segs.append([segs[-1][0], .6, end]); check(name, caps + [[lines[0][0], lines[0][1], BIG.strip("*") + " " + PRIZE.replace("\n", " "), ""]])
    if only_check: return
    # The game sits well under the song, so that no burst of effects ever stands out. The film of the title screen has a song of its own: never heard.
    calm = {i: None if s[0].startswith(film) else CALM for i, s in enumerate(segs) if os.path.basename(s[0])[:-4] not in TALK}
    spec = dict(segs=segs, caps=caps + lines, end=end, end_image=end_card(), name=[film + "_bare.mp4", bar(now, 3)], music=f"{S}songs/{d['song']}.wav", music_at=t0, sfx=d.get("sfx", 1), calm=calm, level=f"volume={.75 if d['song'] == 'Rebalance_2' else 1},alimiter=limit=0.89:level=0", mus=1, rate="12M", talk=talk, game_until=lines[0][0], dim=[lines[0][0], lines[0][1]])
    os.makedirs(out, exist_ok=True); mk.build(spec, f"{out}/{name}.mp4"); print(name, round(now + end, 1), "s", flush=True)
if __name__ == "__main__":
    names = [n for n in SHORTS if not sys.argv[2:] or any(n.startswith(a) for a in sys.argv[2:])]
    for n in names: make(n, "", True)
    used = {c[0] for n in names for c in SHORTS[n]["shots"]}
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(lambda f: f(), [f for k, f in files().items() if k in used and ("KEEP" not in os.environ or not os.path.exists(f"{D}{k}.mp4"))]))
        list(pool.map(lambda n: make(n, sys.argv[1]), names))

# How each film was made: film/film_ad.sh with FOLDER=sh10 and SONG=res://songs/flow_v4.mp3 (rebalance_2.mp3 for names ending in r), from
# builds/video_library/sho (a copy of the game with film/trailer_view.patch and stretch aspect "keep") or shu (the same with an upright window: viewport 540x960, window 1080x1920).
#   <level>_spankymccracken and <level>_claude   GAME=sho SIZE=540x350, PLAY=watch:<who>, ZOOM and SKY the same: frost_bridge and astral_crossfire 1.25 kelvin LIFT 34,
#     puzzle_outrun_it 1.0 kelvin 40, targets_mirror 1.0 kelvin 60, astral_knight (knightw_*) 0.6 arena 125 with SKY=0.72, and his run with SCREEN=760 (on a 640 screen his shots end before the far portal; knightin and knightout: 1.35, CAM=fixed:1345:-215 and fixed:1905:-215, 1920x1080), astral_astronomer (astro_*) 0.8 boss 105 METER=1, fortress_imbalance 0.95 boss 90
#   u_*   GAME=shu SIZE=432x768 METER=1: too_hot.json and too_cold.json (WAIT=19) PLAY=too_far, and temperature, ember_blast, frost_avalanche 1.65 kelvin 30; bosses 1.25 boss 110
