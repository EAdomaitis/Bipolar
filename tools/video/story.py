"""Shorts with SpankyMcCracken's story first: why the game exists, then one mechanic shown clearly, then where to play.
    python3 tools/video/story.py <out folder> [name ...]
Cuts land on the song's beats. The picture never zooms or flashes to the beat."""
import json, os, sys
import mk
S = mk.S
WISH = "My girlfriend said\nshe wishes someone\ncould make a game\nI *couldn't beat* easily"
MADE = "So I,\n*SpankyMcCracken*,\nmade one"
# [clip, start, seconds, [[seconds in, words], ...]]. The opening uses his own boss fights and his own camera.
OPEN = [["story/win", .15, 3.7, [[0, WISH, "small"]]], ["story/jelly", 4.25, 2.0, [[0, MADE]]]]
SHORTS = {
 "temperature": dict(song="Vid03FlowV4", name=["rec/ember_throat_0", 9.9, 1.5], shots=[
   ["rec/temperature_0", 1.0, 2.9, [[0, "Your *temperature*\nis your health"]]],
   ["rec/ember_blast_0", 1.2, 2.2, [[0, "Fire makes you *hot*"]]],
   ["rec/ember_blast_1", 8.9, 2.4, [[0, "Too *hot*?\nYou're dead"]]],
   ["rec/whiteout_1", 11.9, 2.4, [[0, "Too *cold*?\nAlso dead"]]],
   ["rec/temperature_0", 14.6, 3.2, [[0, "Stay *balanced*"]]]]),
 "hot_floor": dict(song="Perform_Better__by_Spanky_M_C_Cracken", name=["rec/ember_blast_0", 11.3, 1.5], shots=[
   ["rec/ember_blast_0", .9, 3.0, [[0, "Catch *fire*"], [1.0, "Run on the\n*hot floor*"], [1.85, "Now *jump*"]]],
   ["rec/ember_throat_0", 8.8, 3.0, [[0, "It throws you\nover *lava*"]]],
   ["rec/ember_blast_0", 7.1, 3.3, [[0, "Run *faster*.\nFly *higher*"]]]]),
 "ice_slide": dict(song="Water_Is_Not_Water", name=["rec/frost_avalanche_0", 19.0, 1.5], shots=[
   ["rec/frost_bridge_0", 1.5, 4.0, [[0, "Turn to *ice*"], [1.2, "Now you *slide*"]]],
   ["rec/frost_avalanche_0", 6.6, 3.6, [[0, "No brakes"]]],
   ["rec/frost_bridge_0", 11.6, 3.6, [[0, "Hit the edge\nand *fly*"]]]]),
 "launch": dict(song="Vid03FlowV3", name=["rec/rebound_0", 6.1, 1.5], shots=[
   ["rec/rebound_0", .9, 2.6, [[0, "Hit a *target*"], [1.0, "It *launches* you"]]],
   ["rec/rebound_0", 3.8, 2.4, [[0, "Aim the *next one*"]]],
   ["rec/rebound_0", 8.35, 2.4, [[0, "Never touch\nthe *ground*"]]]]),
 "minotaur": dict(song="WorkInProgressSoundbite_Remix_Edit", text_y=1385, name=["rec/frost_minotaur_0", 38.7, 1.6], shots=[
   ["rec/frost_minotaur_0", 12.0, 3.0, [[0, "He *freezes*\nthe stage"]]],
   ["rec/frost_minotaur_0", 28.6, 3.2, [[0, "Only *fire*\nhurts him"]]],
   ["rec/frost_minotaur_0", 40.2, 3.2, [[0, "So steal it and\n*hit back*"]]]]),
}
def make(name, out, open_shots=OPEN):
    d = SHORTS[name]; song = json.load(open(f"{S}songs/{d['song']}.beat.json")); beat = 60 / song["bpm"]
    c, at, secs = d["name"]; shots = open_shots + [[c, at, secs, [[0, "Bipolar", "title"]]]] + d["shots"]
    need = sum(x[2] for x in shots) + 6; starts = [x for x in song["starts"] if x + need < song["length"]] or [0]
    t0 = min(song["beats"], key=lambda b: abs(b - (d.get("at") if d.get("at") is not None else starts[0]))); bs = [b - t0 for b in song["beats"] if b >= t0]
    now, segs, caps = 0.0, [], []
    for c, at, secs, words in shots:
        till = min(bs, key=lambda b: abs(b - (now + secs)))
        segs.append([f"{S}{c}.mp4", at, till - now])
        for i, w in enumerate(words): caps.append([now + w[0], now + words[i + 1][0] if i + 1 < len(words) else till, w[1], w[2] if len(w) > 2 else "cap", *([793] if c.startswith("story/") else [])])
        now = till
    end = next(b for b in bs if b >= now + 2.6) - now; last = segs[-1]; segs.append([last[0], shots[-1][1], end])
    spec = dict(text_y=d.get('text_y', 1430), segs=segs, caps=caps, end=end, music=f"{S}songs/{d['song']}.wav", music_at=t0, sfx=.8, mus=.85, rate="10M")
    os.makedirs(out, exist_ok=True); f = f"{out}/{name}.mp4"; mk.build(spec, f); print(name, round(now + end, 1), "s", d["song"], flush=True); return f
if __name__ == "__main__":
    for n in sys.argv[2:] or SHORTS: make(n, sys.argv[1])
