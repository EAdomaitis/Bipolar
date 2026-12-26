"""The wide general trailer, 1920x1080: python3 tools/video/trailer.py <out.mp4>
The fire and ice picture comes to life, then ice, fire, flow, the rule, the race, worlds, bosses, building, and the picture again.
Every cut and every main hit is on a beat of MinkyBoodle's Rebalance 2. The picture never shakes, zooms or slows down. Films come from film/film_ad.sh,
film_card.sh and film_screens.sh (the commands are at the end)."""
import os, re, sys, json, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mk
T = mk.S + "trailer/"
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
SONG, SFX = f"{ROOT}/songs/rebalance_2.mp3", f"{ROOT}/audio/sfx/"
B = 60 / 150.0
FIRST = .035
W, H = 1920, 1080
WORDS_Y = 940  # the middle of the captions

def at(beat): return round(beat * B * 60)  # Whole frames from the start, so nothing drifts off the beat.

# [film, moment in the film (s), beat of the shot it lands on, beats long]. The start then moves to the nearest beat of the
# floor lights in that film, so the lights stay on the beat of the song too.
SHOTS = [
    ["card_open", 0, 0, 12],
    ["t_frost_avalanche", 17.25, 0, 4], ["t_ember_blast", 2.80, 2, 4], ["t_wilds_falls", 10.13, 2, 4], ["t_wilds_canopy", 11.6, 1, 4],
    ["t_rebound", 6.87, 1, 4], ["t_astral_falling", 10.37, 1, 4],
    ["too_cold", 2.432, 3, 4], ["too_hot", 1.52, 3, 4],
    ["race", 0, 0, 12], ["screen_map", .901, 1, 8],
    ["b_rootmother", 4.55, 0, 4], ["b_minotaur", 6.8, 0, 4], ["b_astronomer", 4.83, 0, 4], ["b_bellows", 15.1, 0, 4],
    ["b_knight", 22.05, 0, 4], ["b_gatekeeper", 32.45, 2, 4], ["b_wyrm", 8.8, 0, 4],
    ["b_lockjaw", 20.12, 2, 4], ["b_minotaur", 23.9, 2, 4], ["b_imbalance", 43.53, 2, 4],
    ["screen_build", .4, 0, 8], ["prompt", 0, 0, 8],
    ["t_dragon", 1.68, 1, 4], ["b_dragon", 5.7, 0, 4], ["b_dragon", 13.08, 2, 4],
    ["t_rebound", 9.35, 1, 2], ["t_ember_steps", 9.45, 1, 2], ["t_frost_bridge", 3.0, 0, 2], ["t_rebound", 4.67, 1, 2],
    ["card_end", 0, 0, 16],
]
START = {}; _b = 0
for _i, _s in enumerate(SHOTS): START[_i] = _b; _b += _s[3]
END = _b
# [from beat, to beat, words, height?, middle?]. *Starred* words are black on white. Write what a person would say to a friend.
WORDS = [
    [12, 28, "A GAME ABOUT *FINDING BALANCE*", 1012],
    [36, 40, "GET TOO COLD, *YOU DIE*"], [40, 44, "GET TOO HOT, *YOU DIE*"],
    [44, 51, "CAN YOU BEAT *THE AI?*"],
    [56, 64, "*4 WORLDS*", 1002], [64, 80, "*9 BOSSES*"],
    [104, 112, "BUILD *YOUR OWN LEVELS*", 330, 1115], [120, 132, "THEN *PLAY IT*"], [132, 140, "*CHALLENGE YOUR FRIENDS*"],
]
# Sounds of the game under the opening and the end, where the films have none: [beat, file, volume]. The opening's own beat is two of the song's.
SOUNDS = [[0, "dash_ice", .6], [1.9, "dash_fire", .6], [3.6, "dash", .5], [4, "rebound", .9], [4, "ice_break", .6], [4, "to_fire", .6],
          *[[6 + i * .5, "land", .8] for i in range(7)], [END - 16, "boss_wake", .5], [END - 15, "menu_pick", .6]]
SENTENCE = "A FROZEN BRIDGE WITH A DRAGON AT THE END"
SPLICE, LATER = 80, 80 * 4  # At this beat of the trailer the song jumps ahead to this beat of its own, so it ends with its own ending.

def run(args):
    r = subprocess.run([mk.FF, "-hide_banner", "-loglevel", "error", "-y"] + args, capture_output=True, text=True)
    if r.returncode: raise RuntimeError(r.stderr[-1500:])

ENC = ["-c:v", "h264_videotoolbox", "-b:v", "60M", "-pix_fmt", "yuv420p"]

def race():
    """SpankyMcCracken's recorded run beside the AI's, from the same start. The clocks are the game's own times."""
    log = {n: json.load(open(f"{T}t_{n}.json"))["log"] for n in ("him", "bot")}
    end = {n: next(e for e in l if e[1] == "finish") for n, l in log.items()}
    zero = {n: e[0] / 60 - e[2] / 60 for n, e in end.items()}
    n = at(12) + 4; t0 = end["him"][2] / 60 - at(8) / 60  # SpankyMcCracken crosses the line on beat 8.
    folder = tempfile.mkdtemp()
    with open(folder + "/top.raw", "wb") as o:
        for f in range(n):
            im = Image.new("RGBA", (W, 150)); d = ImageDraw.Draw(im); d.rectangle((0, 0, W, 150), fill=(0, 0, 0, 255))
            for k, (who, name) in enumerate((("him", "SPANKYMCCRACKEN"), ("bot", "THE AI"))):
                now = min(t0 + f / 60, end[who][2] / 60); done = now >= end[who][2] / 60
                tx = mk.text_image(f"*{name}*  {int(now * 100 + 1e-6) / 100:.2f}" if not done else f"{name}  *{int(now * 100 + 1e-6) / 100:.2f}*", 6, 900)
                im.alpha_composite(tx, (k * 960 + (960 - tx.width) // 2, 75 - tx.height // 2))
            o.write(im.tobytes())
    run(["-ss", f"{zero['him'] + t0:.4f}", "-i", T + "t_him.mp4", "-ss", f"{zero['bot'] + t0:.4f}", "-i", T + "t_bot.mp4",
         "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x150", "-r", "60", "-i", folder + "/top.raw", "-filter_complex",
         f"[0:v]crop=956:930:482:120[a];[1:v]crop=956:930:482:120[b];color=black:s={W}x{H}:r=60[c];[c][a]overlay=0:150[d];[d][b]overlay=964:150[e];[e][2:v]overlay=0:0[v];[0:a]volume=1[x]",
         "-map", "[v]", "-map", "[x]", "-frames:v", str(n), *ENC, "-c:a", "aac", T + "race.mp4"])

def prompt():
    """One thing to read: the sentence, typed. The level that an AI made from it comes next."""
    n = at(8) + 4; typed = at(5)
    head = mk.text_image("OR JUST TELL AN AI WHAT YOU WANT", 9, 1700); full = mk.text_image(SENTENCE, 6, 9999); x = (W - full.width) // 2
    p = subprocess.Popen([mk.FF, "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", "60", "-i", "-", "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo", "-shortest", *ENC, "-c:a", "aac", T + "prompt.mp4"], stdin=subprocess.PIPE)
    for f in range(n):
        im = Image.new("RGBA", (W, H), (0, 0, 0, 255)); d = ImageDraw.Draw(im)
        im.alpha_composite(head, ((W - head.width) // 2, 400 - head.height // 2))
        d.rectangle((90, 510, W - 90, 690), outline=(255, 255, 255, 255), width=8)
        k = min(len(SENTENCE), max(0, (f - at(1)) * len(SENTENCE) // (typed - at(1)))); end = x
        if k: t = mk.text_image(SENTENCE[:k], 6, 9999); im.alpha_composite(t, (x, 600 - t.height // 2)); end = x + t.width
        if f // 12 % 2 == 0: d.rectangle((end - 14, 574, end + 10, 626), fill=(255, 255, 255, 255))
        p.stdin.write(im.convert("RGB").tobytes())
    p.stdin.close(); p.wait()

def on_lights(film, ss):
    """The nearest moment to this one where the floor lights of the film are on a beat."""
    try: song = json.load(open(f"{T}{film}.json"))["song_at"]
    except (OSError, KeyError): return ss
    phase = song + FIRST; near = phase + round((ss - phase) / B) * B
    return near if near >= 0 else near + B

def shot(i):
    """One shot, cut to whole frames, with its own sound."""
    s = SHOTS[i]; n = at(START[i] + s[3]) - at(START[i]); ss = on_lights(s[0], max(s[1] - s[2] * B, 0)); f = T + s[0] + ".mp4"; out = f"{T}cut_{i:02d}.mkv"
    crop = "" if len(s) < 5 else "crop={2}:{2}*9/16:{0}:{1},scale=1920:1080:flags=neighbor,".format(*s[4].split(":"))
    has = "Audio:" in subprocess.run([mk.FF, "-hide_banner", "-i", f], capture_output=True, text=True).stderr
    run(["-ss", f"{ss:.4f}", "-i", f] + ([] if has else ["-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo"]) + ["-filter_complex",
        f"[0:v]setpts=PTS-STARTPTS,fps=60,{crop}setsar=1,trim=end_frame={n}[v];[{0 if has else 1}:a]aresample=48000,aformat=channel_layouts=stereo,asetpts=PTS-STARTPTS,apad,atrim=0:{n / 60:.5f},afade=t=in:d=0.01,afade=t=out:st={n / 60 - .02:.4f}:d=0.02[a]",
        "-map", "[v]", "-map", "[a]", "-frames:v", str(n), "-c:v", "h264_videotoolbox", "-b:v", "70M", "-pix_fmt", "yuv420p", "-c:a", "pcm_s16le", out])
    got = int(re.findall(r"frame=\s*(\d+)", subprocess.run([mk.FF, "-hide_banner", "-i", out, "-map", "0:v", "-f", "null", "-"], capture_output=True, text=True).stderr)[-1])
    assert got == n, (s, got, n)
    return out

def music(out, total):
    """The song from its start, then from bar 80 to its own end. Both parts begin a phrase."""
    a, b, cut = FIRST, FIRST + LATER * B, SPLICE * B
    run(["-i", SONG, "-filter_complex", f"[0:a]asplit[p][q];[p]atrim={a:.5f}:{a + cut + .008:.5f},asetpts=PTS-STARTPTS[x];[q]atrim={b - .008:.5f},asetpts=PTS-STARTPTS[y];"
         f"[x][y]acrossfade=d=0.016:c1=tri:c2=tri,aresample=48000,apad,atrim=0:{total:.4f},afade=t=out:st={total - 1.0:.3f}:d=1[m]", "-map", "[m]", out])

def build(out):
    if "KEEP" not in os.environ: race(); prompt()
    with ThreadPoolExecutor(5) as pool: cuts = list(pool.map(shot, range(len(SHOTS))))
    n = at(END); total = n / 60
    open(T + "cuts.txt", "w").writelines(f"file '{c}'\n" for c in cuts); music(T + "music.wav", total)
    inp = ["-f", "concat", "-safe", "0", "-i", T + "cuts.txt", "-i", T + "music.wav"]; last = "bare"; k = 2
    # The map's own line of help is covered by a black strip, where the caption goes.
    fc = [f"[0:v]drawbox=x=0:y=924:w=1920:h=156:color=black:t=fill:enable='between(t,{at(56) / 60 - .001:.4f},{at(64) / 60 - .009:.4f})'[bare]"]
    for a, b, text, *y in WORDS:
        f = f"{T}words_{k}.png"; mk.text_image(text, 11, 1700).save(f); inp += ["-i", f]; t0, t1 = at(a) / 60, at(b) / 60
        fc.append(f"[{last}][{k}:v]overlay=x={y[1] if len(y) > 1 else 960}-w/2:y='{y[0] if y else WORDS_Y}-h/2+60*exp(-22*(t-{t0:.4f}))':enable='gte(t,{t0 - .001:.4f})*lt(t,{t1 - .001:.4f})':eval=frame[o{k}]"); last = f"o{k}"; k += 1
    names = []
    for beat, name, vol in SOUNDS:
        inp += ["-i", f"{SFX}{name}.wav"]; fc.append(f"[{k}:a]aresample=48000,aformat=channel_layouts=stereo,volume={vol},adelay={int(max(beat, 0) * B * 1000)}:all=1[s{k}]"); names.append(f"[s{k}]"); k += 1
    fc.append(f"[0:a]volume=0.5[g];[1:a]volume=0.8[m];[g][m]{''.join(names)}amix=inputs={2 + len(names)}:duration=longest:normalize=0,atrim=0:{total:.4f}[mix]")
    run(inp + ["-filter_complex", ";".join(fc), "-map", f"[{last}]", "-map", "[mix]", "-frames:v", str(n), "-c:v", "h264_videotoolbox", "-b:v", "80M", "-pix_fmt", "yuv420p", "-c:a", "pcm_s24le", T + "mix.mkv"])
    # One gain for the whole trailer, so quiet parts stay quiet and the drop still drops.
    loud = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", subprocess.run([mk.FF, "-hide_banner", "-i", T + "mix.mkv", "-map", "0:a", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr)[-1])
    run(["-i", T + "mix.mkv", "-af", f"volume={-14 - loud:.2f}dB,alimiter=limit=0.84:level=false", "-c:v", "h264_videotoolbox", "-profile:v", "high", "-b:v", "24M", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
         "-c:a", "aac", "-b:a", "320k", "-movflags", "+faststart", out])
    for f in cuts + [T + "mix.mkv", T + "cuts.txt"]: os.remove(f)
    print(f"{total:.2f} s, the mix was {loud} LUFS")

if __name__ == "__main__": build(sys.argv[1])

# The films are made in builds/video_library/tr, a copy of the game with film/trailer_view.patch applied. They go in builds/video_library/trailer:
# film_card.sh open 300 0.8, film_card.sh end 400 0.4, film_screens.sh map 0.4, film_screens.sh build 0.8, and film_ad.sh <name> 1920x1080 with
# GAME=tr FOLDER=trailer SIZE=640x360 SONG=res://songs/rebalance_2.mp3 and the settings below. SKY is the same as ZOOM. dragon needs
# LEVEL_FILE=film/dragon_bridge.json. too_cold (with WAIT=19, and DEATH_TIME 1.1 in movement_room.gd so the shards fall until the cut) and too_hot use their own level files in film/, PLAY=too_far and METER=1, with ZOOM 1.7, CAM kelvin, LIFT 30.
# name LEVEL ZOOM CAM LIFT PLAY FRAMES (- means until the end)
#   t_frost_bridge frost_bridge 1.7 kelvin 30 bot 420
#   t_frost_avalanche frost_avalanche 1.7 kelvin 30 bot 1200
#   t_wilds_falls wilds_falls 1.7 kelvin 30 bot 780
#   t_ember_blast ember_blast 1.7 kelvin 30 bot 600
#   t_ember_steps ember_steps 1.7 kelvin 30 bot 720
#   t_wilds_canopy wilds_canopy 1.7 kelvin 30 bot 840
#   t_rebound rebound 1.7 kelvin 30 bot -
#   t_astral_falling astral_falling 1.7 kelvin 30 bot -
#   t_him frost_gap 1.7 kelvin 30 watch:spankymccracken -
#   t_bot frost_gap 1.7 kelvin 30 watch:claude -
#   b_gatekeeper frost_gatekeeper 1.4 boss 93 bot 3000
#   b_minotaur frost_minotaur 1.3 boss 104 bot 3000
#   b_bellows ember_bellows 1.4 boss 93 bot 3000
#   b_wyrm ember_wyrm 1.4 boss 93 bot -
#   b_lockjaw wilds_lockjaw 1.4 boss 93 bot 3000
#   b_rootmother wilds_rootmother 1.4 boss 93 bot 3000
#   b_knight astral_knight 1.4 boss 93 bot 1800 (from cb95527 or later: a plain hit now knocks him down)
#   b_astronomer astral_astronomer 1.4 boss 93 bot 3000
#   b_imbalance fortress_imbalance 1.2 boss 112 bot 3600
#   b_dragon dragon 1.4 boss 93 dragon -
#   t_dragon dragon 1.7 kelvin 30 dragon 420
