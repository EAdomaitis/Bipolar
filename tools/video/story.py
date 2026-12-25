"""Shorts with SpankyMcCracken's story first: why the game exists, the game's animated title, one idea, then where to play.
    python3 tools/video/story.py <out folder> [name ...]
Cuts land on the song's beats. The picture never shakes or zooms.
The floor lights up on the beat, as in the game: each clip was filmed with its lights following the same song. Words are black and white."""
import json, os, subprocess, sys
import mk
S = mk.S
WISH = "My girlfriend said\nshe wishes someone\ncould make a game\nI *couldn't beat* easily"
MADE = "So I,\n*SpankyMcCracken*,\nmade one"
BAND = 793  # the middle of the black band between the game and his camera
OPEN = [["story/win", .15, 3.7, [[0, WISH, "small", BAND]]], ["story/jelly", 4.05, 1.75, [[0, MADE, "cap", BAND]]]]
TITLE = ["TITLE", 0, 2.1, []]
# Fast songs only: Flow, or one from the Bipolar audio folder. Song name: the film of the title moving to it.
SONGS = {"Vid03FlowV4": "flow_v4", "Vid03FlowV3": "flow_v3", "Rebalance_2": "rebalance"}
# What each song is called in the game, for finding the clips filmed to it.
LIGHTS = {"Vid03FlowV4": "flow_v4", "Vid03FlowV3": "flow_v3", "Rebalance_2": "rebalance_2"}
# Two pictures stacked into one, made once by pairs().
PAIRS = {"day1_day2": (("story/day1", 2.5, "scale=1080:960"), ("story/day2", 2.5, "scale=1080:960"), 4.2),
         "day2_day3": (("story/day2", 1.0, "scale=1080:960"), ("story/day3", 1.6, "scale=1080:960"), 4.2)}
# [clip, start, seconds, [[seconds in, words, size, height], ...]]
SHORTS = {
 "days": dict(song="Rebalance_2", shots=OPEN + [
   ["story/day1_day2", 0, 3.4, [[0, "*Day 1*", "cap", 110], [0, "*Day 2*", "cap", 1070]]],
   ["story/day2_day3", 0, 3.4, [[0, "*Day 2*", "cap", 110], [0, "*Day 3*", "cap", 1070]]],
   TITLE + [[[0, "*Day 4*", "cap", 330], [0, "The game is\n*complete*"]]],
   ["rec/ember_blast_0", 1.6, 1.7, [[0, "Free to play\nright now"]]],
   ["rec/frost_minotaur_0", 40.2, 1.7, [[0, "*Infinite* replays"]]],
   ["rec/temperature_0", 15.6, 1.7, [[0, "More levels *coming*"]]]]),
 "beat_the_ai": dict(song="Rebalance_2", at=88.0, clock=True, shots=OPEN + [TITLE,
   ["rec/ember_blast_0", .2, 13.4, [[0, "Can you beat\nthe *AI's time?*"], [3.2, ""], [11.2, "*13.02 seconds*\nYour turn"]]]]),
 "hot_floor": dict(song="Rebalance_2", at=115.2, shots=OPEN + [TITLE,
   ["rec/ember_blast_0", .9, 3.0, [[0, "Catch *fire*"], [1.0, "Sprint on\nthe *magma*"], [1.85, "Now *jump*"]]],
   ["rec/ember_throat_0", 8.8, 3.0, [[0, "It throws you\nover the *lava*"]]],
   ["rec/ember_blast_0", 7.1, 3.0, [[0, "Charge longer.\nFly *higher*"]]]]),
 "temperature": dict(song="Vid03FlowV4", shots=OPEN + [TITLE,
   ["rec/temperature_0", 1.0, 2.9, [[0, "Your *temperature*\nis your health"]]],
   ["rec/ember_blast_0", 1.2, 2.2, [[0, "Fire makes you *hot*"]]],
   ["rec/ember_blast_1", 8.9, 2.4, [[0, "Too *hot?*\nYou're dead"]]],
   ["rec/whiteout_1", 11.9, 2.4, [[0, "Too *cold?*\nAlso dead"]]],
   ["rec/temperature_0", 14.6, 3.2, [[0, "Stay *balanced*"]]]]),
 "minotaur": dict(song="Vid03FlowV3", text_y=1385, shots=OPEN + [TITLE,
   ["rec/frost_minotaur_0", 12.0, 3.0, [[0, "The *Minotaur*\nfreezes the stage"]]],
   ["rec/frost_minotaur_0", 28.6, 3.2, [[0, "Only *fire*\nhurts him"]]],
   ["rec/frost_minotaur_0", 40.2, 3.2, [[0, "Can you\n*take him down?*"]]]]),
 "flow_state": dict(song="Vid03FlowV4", at=115.775, shots=OPEN + [TITLE,
   ["rec/temperature_0", 14.7, 3.4, [[0, "A game that puts you\nin *flow state*"]]],
   ["rec/frost_avalanche_0", 7.2, 2.6, [[0, "No stopping"]]],
   ["rec/rebound_0", 8.35, 2.3, [[0, "No thinking"]]],
   ["rec/ember_blast_0", 10.4, 2.7, [[0, "Just *move*"]]]]),
 "reaction": dict(song="Vid03FlowV3", at=93.506, shots=OPEN + [TITLE,
   ["story/react_run", 0, 4.2, [[0, "When you're *this close*\nto beating the AI", "small", BAND]]],
   ["story/react_win", 0, 2.2, [[0, "And you *finally*\nbeat it", "cap", BAND]]]]),
}
def run(*a): subprocess.run([mk.FF, "-hide_banner", "-loglevel", "error", "-y", *a], check=True)
OUT = ["-c:v", "h264_videotoolbox", "-b:v", "24M", "-pix_fmt", "yuv420p", "-c:a", "aac"]
def pairs():
    """The stacked pictures. His own camera is never altered, only placed under the game as a joke about beating the bot."""
    for name, (a, b, secs) in PAIRS.items():  # The second picture starts on the same part of the beat as the first.
        beat = .4; start = a[1] + song_at(b[0]) - song_at(a[0]); b1 = start + round((b[1] - start) / beat) * beat
        run("-ss", str(a[1]), "-t", str(secs), "-i", f"{S}{a[0]}.mp4", "-ss", f"{b1:.3f}", "-t", str(secs), "-i", f"{S}{b[0]}.mp4", "-f", "lavfi", "-t", str(secs), "-i", "anullsrc=r=48000:cl=stereo",
            "-filter_complex", f"[0:v]fps=60,{a[2]},setsar=1[a];[1:v]fps=60,{b[2]},setsar=1[b];[a][b]vstack,drawbox=0:954:1080:12:black:fill[v]", "-map", "[v]", "-map", "2:a", *OUT, f"{S}story/{name}.mp4")
        json.dump({"song_at": song_at(a[0]) - a[1]}, open(f"{S}story/{name}.json", "w"))
    for name, at, cam, cam_at, secs in (("react_run", 8.3, "story/focus", 0, 4.9), ("react_win", 12.95, "story/jelly", 5.6, 3.2)):
        game = "rec/ember_blast_0_flow_v3"
        run("-ss", str(at), "-t", str(secs), "-i", f"{S}{game}.mp4", "-ss", str(cam_at), "-t", str(secs), "-i", f"{S}{cam}.mp4",
            "-filter_complex", "[0:v]fps=60,crop=1080:620:0:640,pad=1080:966:0:0:black[g];[1:v]fps=60,crop=1080:954:0:966[f];[g][f]vstack,setsar=1[v]", "-map", "[v]", "-map", "0:a", *OUT, f"{S}story/{name}.mp4")
        json.dump({"song_at": song_at(game) - at}, open(f"{S}story/{name}.json", "w"))
def song_at(clip):
    """When the song its lights follow starts, in seconds of the clip. None if it has no such lights."""
    f = f"{S}{clip}.json"; return json.load(open(f)).get("song_at") if os.path.exists(f) else None
def make(name, out):
    d = SHORTS[name]; song = json.load(open(f"{S}songs/{d['song']}.beat.json")); beats = song["beats"]; film = f"{S}title/{SONGS[d['song']]}"
    need = sum(x[2] for x in d["shots"]) + 5; at = d["at"] if "at" in d else next(x for x in song["starts"] if x + need < song["length"])
    if at + need > song["length"]: at = song["length"] - need
    first = min(range(len(beats)), key=lambda i: abs(beats[i] - at)); t0 = beats[first]; bs = [b - t0 for b in beats[first:]]
    # The title was filmed from the start of the same song, so it is cut in on the same beat of the bar.
    def title_at(now, near): k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); return min((b for i, b in enumerate(beats) if i % 4 == k % 4 and b < 12), key=lambda b: abs(b - near))
    now, segs, caps, clock = 0.0, [], [], None
    for c, at, secs, words, *more in d["shots"]:
        words = more[0] if more else words; till = min(bs, key=lambda b: abs(b - (now + secs)))
        if c.startswith(("rec/", "rec_now/")): c += "_" + LIGHTS[d["song"]]
        lit = song_at(c) if c != "TITLE" else None
        if lit is not None:  # Move the start a little, so its lights hit on this song's beats.
            k = first + min(range(len(bs)), key=lambda i: abs(bs[i] - now)); at = min((lit + b for i, b in enumerate(beats) if (i % 2 == k % 2 or not c.startswith("rec")) and lit + b >= 0), key=lambda b: abs(b - at))
        if c == "TITLE": segs.append([film + ".mp4", title_at(now, 6.8), till - now])
        else: segs.append([f"{S}{c}.mp4", at, till - now])
        for w in words:
            later = [x[0] for x in words if x[0] > w[0]]
            if w[1]: caps.append([now + w[0], now + min(later) if later else till, w[1], *(w[2:] or ["cap"])])
        if d.get("clock") and c != "TITLE" and c.startswith("rec/"): clock = [now + .5 - at, now + .5 - at + 13.02]
        now = till
    end = next(b for b in bs if b >= now + 2.9) - now; last = segs[-1]; segs.append([last[0], d.get("end_from", last[1]), end])
    spec = dict(text_y=d.get("text_y", 1430), segs=segs, caps=caps, end=end, clock=clock, name=[film + "_bare.mp4", title_at(now, 3)], music=f"{S}songs/{d['song']}.wav", music_at=t0, sfx=1.25, mus=.7, rate="10M")
    os.makedirs(out, exist_ok=True); f = f"{out}/{name}.mp4"; mk.build(spec, f); print(name, round(now + end, 1), "s", d["song"], flush=True); return f
if __name__ == "__main__":
    if sys.argv[1] == "pairs": pairs()
    else:
        for n in sys.argv[2:] or SHORTS: make(n, sys.argv[1])
