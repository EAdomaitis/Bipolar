"""Cuts a mini-trailer: every cut starts on a beat and every hit lands on a beat."""
import json, os, random, mk
S = mk.S
def song(name): return json.load(open(f"{S}songs/{name}.beat.json"))
def make(shots, name, start, out, tag=None, mission=False, end_line=None, end_pose="pg_wave", poses=(), sfx=1.0, mus=.8, rate="8M", dry=False, extra=None):
    """shots: [[moment, beats, caption or None, hook?]]. A caption stays until the next one."""
    s = song(name); need = sum(x[1] for x in shots) + 12; start = min(start, s["beats"][-min(need, len(s["beats"]))]); bs = [b for b in s["beats"] if b >= start - .02]; t0 = bs[0]; B = [b - t0 for b in bs]; segs, caps, hits, p = [], [], [], 0
    for i, (m, k, text, *_) in enumerate(shots):
        a, b = B[p], B[p + k]; land = B[p + (1 if k > 1 else 0)] if k > 1 else a + .12
        segs.append([m["clip"], max(m["t"] - (land - a), 0), b - a]); hits += [(a, .05), (land, .09)] if i else [(land, .09)]
        if text: 
            if caps: caps[-1][1] = a
            caps.append([a, 1e9, text, "hook" if i == 0 else "cap"])
        p += k
    beat = 60 / s["bpm"]; e = 4 if beat * 4 >= 2.1 else 8 if beat * 8 < 3.6 else 6; last = shots[-1][0]
    # The end card sits over the last clip running on.
    end = 0 if (extra or {}).get("no_end") else B[p + e] - B[p]; room = last["last"] - (segs[-1][1] + segs[-1][2]); take = min(end, max(room, 0)); segs[-1][2] += take
    if end - take > .02:
        m = shots[0][0]; segs.append([m["clip"], max(m["t"] - .4, 0), end - take])
    total = sum(x[2] for x in segs)
    for c in caps: c[1] = min(c[1], total - end)
    spec = dict(segs=segs, caps=caps, hits=hits, end=end, tag=tag, mission=mission, end_line=end_line, end_pose=end_pose, poses=list(poses), music=f"{S}songs/{name}.wav", music_at=t0, sfx=sfx, mus=mus, rate=rate)
    spec.update(extra or {})
    if not dry: mk.build(spec, out)
    return total, spec
