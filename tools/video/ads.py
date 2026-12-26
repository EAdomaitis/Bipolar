"""Three sample shorts, one for each kind of gamer: puzzle, speed and combat.
    python3 tools/video/ads.py <out folder> [name ...]
Each opens with why the game exists, holds one line at the top that makes people wait for the ending, tells one small story, then says where to play.
Films come from film/film_ad.sh, in builds/video_library/ads/. Cuts land on the beat, and the floor lights follow the song."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
import mk
from story import OUT, S, run
A = S + "ads/"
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
    n = 960; a = clock_file(A + "c1.raw", 853, "SPANKYMCCRACKEN", n); b = clock_file(A + "c2.raw", 904, "THE AI (A BOT)", n)
    run("-i", A + "gap_him.mp4", "-i", A + "gap_bot.mp4", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{a[0]}x{a[1]}", "-r", "30", "-i", A + "c1.raw",
        "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{b[0]}x{b[1]}", "-r", "30", "-i", A + "c2.raw", "-filter_complex",
        "[0:v]fps=60,tpad=stop_mode=clone:stop_duration=4,crop=1080:620:0:610[p];[1:v]fps=60,tpad=stop_mode=clone:stop_duration=4,crop=1080:620:0:610[q];"
        "color=black:s=1080x1920:r=60[z];[z][p]overlay=0:345[z1];[z1][q]overlay=0:1115[z2];[z2][2:v]overlay=24:357[z3];[z3][3:v]overlay=24:1127[v];"
        "[0:a]apad[x];[1:a]volume=0.35,apad[y];[x][y]amix=inputs=2:normalize=0[s]", "-map", "[v]", "-map", "[s]", "-t", f"{n / 60}", *OUT, A + "race.mp4")
    os.remove(A + "c1.raw"); os.remove(A + "c2.raw")
def puzzle():
    """The whole room above, and close up on Kelvin or his shot below. Both are the same run."""
    mk.text_image("played by our test bot", 4, 900).save(A + "bot.png")
    run("-i", A + "shot_map.mp4", "-i", A + "shot_near.mp4", "-i", A + "bot.png", "-filter_complex",
        "[0:v]fps=60,crop=1080:760:0:600[p];[1:v]fps=60,crop=1080:640:0:655[q];color=black:s=1080x1920:r=60[z];[z][p]overlay=0:350[z1];[z1][q]overlay=0:1280:shortest=1[z2];[z2][2:v]overlay=20:1292[v]",
        "-map", "[v]", "-map", "1:a", *OUT, A + "puzzle.mp4")
def dark():
    """The knight's films, darker at the top so the line held there reads."""
    im = Image.new("RGBA", (1080, 620))
    for y in range(620): im.paste((0, 0, 0, int(215 * min(1, (620 - y) / 300))), (0, y, 1080, y + 1))
    im.save(A + "dark.png")
    for n in ("near", "both", "foe", "him"): run("-i", f"{A}knight_{n}.mp4", "-i", A + "dark.png", "-filter_complex", "[0:v][1:v]overlay=0:0[v]", "-map", "[v]", "-map", "0:a", *OUT, f"{A}k_{n}.mp4")

WISH = [[0, "My girlfriend said\nshe wished someone\nwould make a game", "small", BAND - 42], [1.6, "My girlfriend said\nshe wished someone\nwould make a game\nI *couldn't easily beat*", "small", BAND]]
def opening(wish, made):
    return [["story/" + wish[0], wish[1], 3.3, WISH], ["story/" + made[0], made[1], 1.4, [[0, "So I used *AI*\nto make", "cap", BAND]]],
            ["TITLE", 0, 2.2, [[0, "the 2D platformer\nto *end all platformers*", "cap", 1440], [1.2, "*in 4 days*", "big", 1440]]]]
P, R = 1195, 1040  # The black strips between the two pictures.
# [film, its start in seconds, seconds, [[seconds in, words, size, height], ...]]
SHORTS = {
 "puzzle": dict(song="Vid03FlowV4", at=64.354, held="One shot has to light\n*all 4 lights*", line="7 MORE ROOMS LIKE THIS ONE", shots=opening(("jelly", .9), ("jelly", 4.4)) + [
   ["ads/puzzle", .75, 1.65, [[0, "They lock the door", "cap", P]]],
   ["ads/puzzle", 2.5, 1.65, [[0, "Shoot from here?", "cap", P], [.62, "*Wrong side*", "cap", P]]],
   ["ads/puzzle", 5.0, 8.0, [[0, "The other side?", "cap", P], [.45, "It stops at\nthe *first light*", "small", P], [2.4, "And that *goes out*", "cap", P], [3.1, "*Pause* if you want\nto solve it", "small", P],
        [4.5, "Hold it...", "cap", P], [5.03, "*Let go*", "cap", P], [5.62, "*2*", "big", P], [5.97, "*3*", "big", P], [6.23, "*4*", "big", P], [6.75, "Did you see it *first?*", "cap", P]]]]),
 "speed": dict(song="Vid03FlowV3", at=42.583, held="I raced the AI\nI made this game with", line="BEAT MY TIME: 14.21 SECONDS", shots=opening(("win", .15), ("jelly", 4.05)) + [
   ["ads/race", 0, 16.4, [[0, "Same level. *Go*", "cap", R], [1.7, "", "cap", 0], [3.4, "I'm *ahead*", "cap", R], [5.4, "", "cap", 0], [7.05, "I *miss* the moth", "cap", R], [8.4, "The AI *passes me*", "cap", R], [10.2, "Not over yet", "cap", R], [11.9, "I *pass it back*", "cap", R], [13.6, "", "cap", 0],
        [14.22, "I won", "big", R], [15.07, "by *0.85 seconds*", "cap", R]]]]),
 "combat": dict(song="Vid03FlowV4", at=90.064, held="His shield faces you.\n*How do you hit him?*", answered=True, line="9 BOSSES. HOW MANY CAN YOU BEAT?", shots=opening(("win", .15), ("jelly", 4.4)) + [
   ["ads/k_him", .65, 1.6, [[0, "Shoot him? *Blocked*", "cap", 1400]]],
   ["ads/k_both", 8.0, 1.6, [[0, "Get behind him?", "cap", 1400], [.6, "*He turns*", "cap", 1400]]],
   ["ads/k_near", 2.75, 1.6, [[0, "So turn *your back*", "cap", 1400], [.95, "and shoot *away*", "cap", 1400]]],
   ["ads/k_him", 3.85, 1.6, [[0, "The *portal* brings it\nround behind him", "cap", 1400]]],
   ["ads/k_foe", 25.2, 3.2, [[0, "Our bot beat him", "cap", 1400], [1.9, "*Can you?*", "big", 1400]]]]),
}
FILM = {"Vid03FlowV4": "flow_v4", "Vid03FlowV3": "flow_v3"}
def lights(c): f = f"{S}{c}.json"; return 0.0 if c.startswith("ads/") else json.load(open(f)).get("song_at") if os.path.exists(f) else None
def make(name, out):
    d = SHORTS[name]; song = json.load(open(f"{S}songs/{d['song']}.beat.json")); beats = song["beats"]; film = f"{S}title/{FILM[d['song']]}"
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - d["at"])); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    def bar(now, near): k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); return min((b for i, b in enumerate(beats) if i % 4 == k % 4 and b < 12), key=lambda b: abs(b - near))
    now, segs, caps, begun = 0.0, [], [], None
    for c, at, secs, words in d["shots"]:
        till = min(bs, key=lambda b: abs(b - (now + secs))); moved = 0
        if c == "TITLE": segs.append([film + ".mp4", bar(now, 6.8), till - now])
        else:
            if c.startswith("ads/"):
                begun = now if begun is None else begun; want = at
                # Its floor lights beat on the song's beat: at this moment of the film the song it was filmed to is as far into a beat as ours.
                at = min(beats, key=lambda b: abs(b - want)); moved = at - want
            segs.append([f"{S}{c}.mp4", at, till - now])
        for i, w in enumerate(words):
            a = max(now, now + w[0] - (moved if w[0] else 0)); b = now + words[i + 1][0] - moved if i + 1 < len(words) else till
            if w[1]: caps.append([a, b, w[1], w[2], w[3]])
        print(f"  {name} {now:5.2f} {c} from {at:.2f}"); now = till
    end = next(b for b in bs if b >= now + 2.9) - now; segs.append([segs[-1][0], segs[-1][1], end])
    caps.append([begun, now - segs[-2][2] if d.get("answered") else now, d["held"], "held", 235])  # The question goes once it is answered.
    spec = dict(segs=segs, caps=caps, end=end, end_line=d["line"] + "\nIN YOUR BROWSER. NO DOWNLOAD", name=[film + "_bare.mp4", bar(now, 3)], music=f"{S}songs/{d['song']}.wav", music_at=t0, sfx=1.25, mus=.7, rate="12M")
    os.makedirs(out, exist_ok=True); mk.build(spec, f"{out}/{name}.mp4"); print(name, round(now + end, 1), "s", flush=True)
if __name__ == "__main__":
    names = sys.argv[2:] or list(SHORTS); films = {"puzzle": puzzle, "speed": race, "combat": dark}
    with ThreadPoolExecutor(3) as pool:
        if "KEEP" not in os.environ: list(pool.map(lambda n: films[n](), names))
        list(pool.map(lambda n: make(n, sys.argv[1]), names))

# How each film was made, with F="sh tools/video/film/film_ad.sh", SIZE=432x768 and the last argument 1080x1920:
#   gap_him, gap_bot   LEVEL=frost_gap SONG=res://songs/flow_v3.mp3 CAM=kelvin ZOOM=1.65 SKY=1.65 LIFT=30 PLAY=watch:spankymccracken, then watch:claude
#   shot_map           LEVEL=puzzle_one_shot SONG=res://songs/flow_v4.mp3 PLAY=one_shot CAM=fixed:270:-124 SIZE=540x960 ZOOM=1 SKY=1.7
#   shot_near          the same, with CAM=shot LIFT=40 ZOOM=1.8 SKY=1.8
#   knight_*           LEVEL=astral_knight SONG=res://songs/flow_v4.mp3 PLAY=knight START=1580:-121 WAVE=90, and:
#     near CAM=shot LIFT=60 ZOOM=2.15   both CAM=boss LIFT=80 ZOOM=1.9   foe CAM=foe LIFT=80 ZOOM=1.8   him CAM=fixed:1775:-190 ZOOM=1.8
