"""Three sample shorts, one for each kind of gamer: puzzle, speed and combat.
    python3 tools/video/ads.py <out folder> [name ...]
Each opens with him, his girlfriend and why the game exists, asks one thing, shows the answer, then says where to play.
One line at a time, and every line stays up long enough to read (see need()): the build stops if one does not.
Films come from film/film_ad.sh, in builds/video_library/ads2/. Cuts land on the beat, and the floor lights follow the song."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw
import mk
from story import OUT, S, run
A = S + "ads2/"
BAND = 793  # The black band between the other game and his camera.
BLACK = (0, 0, 0, 255)

def clock_file(path, ticks, name, frames):
    """A name and a running clock that stops at `ticks`, one small raw picture for every two frames."""
    size = mk.text_image(f"*{name}* 00.00", 5, 900, 4).size
    with open(path, "wb") as o:
        for i in range(frames // 2 + 1):
            t = min(i * 2, ticks); pic = Image.new("RGBA", size); pic.alpha_composite(mk.text_image(f"*{name}* {t * 100 // 60 // 100}.{t * 100 // 60 % 100:02d}", 5, 900, 4)); o.write(pic.tobytes())
    return size

def race():
    """His recorded run over the bot's, both from the first step, each with its own clock."""
    n = 1010; a = clock_file(A + "c1.raw", 853, "SPANKYMCCRACKEN", n); b = clock_file(A + "c2.raw", 904, "THE AI (A BOT)", n)
    run("-i", A + "gap_him.mp4", "-i", A + "gap_bot.mp4", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{a[0]}x{a[1]}", "-r", "30", "-i", A + "c1.raw",
        "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{b[0]}x{b[1]}", "-r", "30", "-i", A + "c2.raw", "-filter_complex",
        "[0:v]fps=60,tpad=stop_mode=clone:stop_duration=4,crop=1080:620:0:610[p];[1:v]fps=60,tpad=stop_mode=clone:stop_duration=4,crop=1080:620:0:610[q];"
        "color=black:s=1080x1920:r=60[z];[z][p]overlay=0:345[z1];[z1][q]overlay=0:1115[z2];[z2][2:v]overlay=24:357[z3];[z3][3:v]overlay=24:1127[v];"
        "[0:a]apad[x];[1:a]volume=0.35,apad[y];[x][y]amix=inputs=2:normalize=0[s]", "-map", "[v]", "-map", "[s]", "-t", f"{n / 60}", *OUT, A + "race.mp4")
    os.remove(A + "c1.raw"); os.remove(A + "c2.raw")
LIGHTS = [(800, 938), (570, 718), (320, 948), (140, 838)]  # Where the four lights are in shot_map.
def puzzle():
    """The whole room, with a white frame blinking round each light while the words say what they are for."""
    im = Image.new("RGBA", (1080, 1920)); d = ImageDraw.Draw(im)
    for x, y in LIGHTS:
        for sx in (-1, 1):
            for sy in (-1, 1):
                for grow, ink in ((4, (0, 0, 0, 255)), (0, (255, 255, 255, 255))):  # Corners only, with a dark edge, like the letters.
                    for w, h in ((24, 8), (8, 24)):
                        x0, y0 = x + sx * 56, y + sy * 56; x1, y1 = x0 - sx * w, y0 - sy * h
                        d.rectangle((min(x0, x1) - grow, min(y0, y1) - grow, max(x0, x1) + grow, max(y0, y1) + grow), fill=ink)
    im.save(A + "marks.png")
    run("-i", A + "shot_map.mp4", "-i", A + "marks.png", "-filter_complex", "[0:v][1:v]overlay=0:0:enable='between(t,.9,3.4)*lt(mod(t-.075,.5357),.36)'[v]", "-map", "[v]", "-map", "0:a", *OUT, A + "puzzle.mp4")
def dark():
    """The knight's films, darker at the top so the line held there reads."""
    im = Image.new("RGBA", (1080, 620))
    for y in range(620): im.paste((0, 0, 0, int(215 * min(1, (620 - y) / 300))), (0, y, 1080, y + 1))
    im.save(A + "dark.png")
    for n in ("near", "foe", "him"): run("-i", f"{A}knight_{n}.mp4", "-i", A + "dark.png", "-filter_complex", "[0:v][1:v]overlay=0:0[v]", "-map", "[v]", "-map", "0:a", *OUT, f"{A}k_{n}.mp4")

def opening(at):
    """Him playing while his girlfriend hugs him, from `at` seconds in, then the game's name."""
    return [["story/hug", at, 4.0, [[0, "My girlfriend wanted\na game I *couldn't*\n*easily beat*", "cap", BAND]]],
            ["TITLE", 0, 3.7, [[0, "So I made one with AI\nin *4 days*", "cap", 1440]]]]
T, R, K = 400, 1040, 400  # Heights for the words: in the sky over the room, between the two runs, and in the sky over the knight.
# [film, its start in seconds, seconds, [[seconds in, words, size, height], ...]]. Empty words clear the picture, so there is time to just look.
SHORTS = {
 "puzzle": dict(song="Vid03FlowV4", at=64.354, line="IN YOUR BROWSER. NO DOWNLOAD", shots=opening(5.9) + [
   ["ads2/puzzle", .4, 7.5, [[0, "One shot has to light\n*all 4 lights*", "cap", T], [3.5, "", "cap", 0], [3.7, "Only *one*", "cap", T], [5.2, "", "cap", 0], [5.5, "Can you *solve it?*", "cap", T]]],
   ["ads2/shot_near", 7.9, 1.6, []],
   ["ads2/puzzle", 9.5, 3.2, [[0, "", "cap", 0], [1.6, "*All 4!*", "big", T]]]]),
 "speed": dict(song="Vid03FlowV3", at=42.583, line="CAN YOU BEAT 14.21 SECONDS?", shots=opening(9.4) + [
   ["ads2/race", 0, 16.6, [[0, "I raced *the AI*", "cap", R], [2.3, "", "cap", 0], [3.4, "I'm *ahead*", "cap", R], [5.2, "", "cap", 0], [8.3, "The AI *passes me*", "cap", R], [10.4, "", "cap", 0], [11.9, "I *pass it back*", "cap", R], [13.95, "", "cap", 0], [14.3, "I won by *0.85 seconds*", "cap", R]]]]),
 "combat": dict(song="Vid03FlowV4", at=90.064, line="9 BOSSES. CAN YOU BEAT THEM?", shots=opening(14.0) + [
   ["ads2/k_him", .55, 2.2, [[0, "His shield\n*blocks everything*", "cap", K]]],
   ["ads2/k_near", 1.65, 2.1, [[0, "Shoot *the other way*", "cap", K]]],
   ["ads2/k_him", 3.6, 2.7, [[0, "The portal brings it\n*behind him*", "cap", K]]],
   ["ads2/k_foe", 24.0, 3.8, [[0, "", "cap", 0], [1.4, "Our bot *beat him*", "cap", K]]]]),
}
FILM = {"Vid03FlowV4": "flow_v4", "Vid03FlowV3": "flow_v3"}
def lights(c): f = f"{S}{c}.json"; return 0.0 if c.startswith("ads2/") else json.load(open(f)).get("song_at") if os.path.exists(f) else None
def need(words):
    """Seconds it takes to notice some words and read them while something else moves. Nothing is ever shown for less."""
    return max(1.5, .6 + .33 * len(words.replace("*", "").split()))
def check(name, caps):
    """Stops the build if a line is too short to read, or if two lines are up at once."""
    bad = [f"{w!r} is up {b - a:.2f} s and needs {need(w):.2f}" for a, b, w, *_ in caps if b - a < need(w) - .02]
    order = sorted(caps); bad += [f"{y[2]!r} comes up over {x[2]!r}" for x, y in zip(order, order[1:]) if y[0] < x[1] - .01]
    if bad: raise SystemExit(f"{name}: " + "; ".join(bad))
def make(name, out, only_check=False):
    d = SHORTS[name]; song = json.load(open(f"{S}songs/{d['song']}.beat.json")); beats = song["beats"]; film = f"{S}title/{FILM[d['song']]}"
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - d["at"])); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    def bar(now, near): k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); return min((b for i, b in enumerate(beats) if i % 4 == k % 4 and b < 12), key=lambda b: abs(b - near))
    now, segs, caps = 0.0, [], []
    for c, at, secs, words in d["shots"]:
        till = min(bs, key=lambda b: abs(b - (now + secs))); moved = 0
        if c == "TITLE": segs.append([film + ".mp4", bar(now, 6.8), till - now])
        else:
            if c.startswith("ads2/"):
                want = at
                # Its floor lights beat on the song's beat: at this moment of the film the song it was filmed to is as far into a beat as ours.
                at = min(beats, key=lambda b: abs(b - want)); moved = at - want
            segs.append([f"{S}{c}.mp4", at, till - now])
        for i, w in enumerate(words):
            a = max(now, now + w[0] - (moved if w[0] else 0)); b = now + words[i + 1][0] - moved if i + 1 < len(words) else till
            if w[1]: caps.append([a, b, w[1], w[2], w[3]])
        if not only_check: print(f"  {name} {now:5.2f} {c} from {at:.2f}")
        now = till
    end = next(b for b in bs if b >= now + 3.9) - now; segs.append([segs[-1][0], segs[-1][1], end])
    check(name, caps + [[now, now + end, "PLAY FREE AT SPANKYLABS.COM " + d["line"], ""]])
    if only_check: return
    spec = dict(segs=segs, caps=caps, end=end, end_line=d["line"], name=[film + "_bare.mp4", bar(now, 3)], music=f"{S}songs/{d['song']}.wav", music_at=t0, sfx=1.25, mus=.7, rate="12M")
    os.makedirs(out, exist_ok=True); mk.build(spec, f"{out}/{name}.mp4"); print(name, round(now + end, 1), "s", flush=True)
if __name__ == "__main__":
    names = sys.argv[2:] or list(SHORTS); films = {"puzzle": puzzle, "speed": race, "combat": dark}
    for n in names: make(n, "", True)
    with ThreadPoolExecutor(3) as pool:
        if "KEEP" not in os.environ: list(pool.map(lambda n: films[n](), names))
        list(pool.map(lambda n: make(n, sys.argv[1]), names))

# How each film was made, with F="GAME=port FOLDER=ads2 sh tools/video/film/film_ad.sh", SIZE=432x768 and the last argument 1080x1920:
# (port is a copy of the game with film/trailer_view.patch, and an upright window: viewport 540x960, window 1080x1920, stretch aspect "keep")
#   gap_him, gap_bot   LEVEL=frost_gap SONG=res://songs/flow_v3.mp3 CAM=kelvin ZOOM=1.65 SKY=1.65 LIFT=30 PLAY=watch:spankymccracken, then watch:claude
#   shot_map           LEVEL=puzzle_one_shot SONG=res://songs/flow_v4.mp3 PLAY=one_shot_slow FRAMES=840 CAM=fixed:270:-124 SIZE=540x960 ZOOM=1 SKY=1.7
#   shot_near          the same, with CAM=shot LIFT=40 ZOOM=1.8 SKY=1.8
#   knight_*           LEVEL=astral_knight SONG=res://songs/flow_v4.mp3 PLAY=knight START=1580:-121 WAVE=90 FRAMES=1780 SKY=1.65, and:
#     near CAM=shot LIFT=60 ZOOM=2.15   both CAM=boss LIFT=80 ZOOM=1.9   foe CAM=foe LIFT=80 ZOOM=1.8   him CAM=fixed:1775:-190 ZOOM=1.8 FRAMES=700
# story/hug: his own Silksong recording, with the game above and the camera below. Nobody in it is changed.
