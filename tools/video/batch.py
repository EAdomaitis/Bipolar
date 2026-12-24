"""Plans every BIPOLAR and SPANKYLABS MUSIC short into plan.json, then renders them (several at once, skipping finished ones).
python3 batch.py plan | python3 batch.py render [channel] [workers]"""
import json, os, sys, random, re, glob, subprocess, collections
import library as L, gen, tl, mk, moments
S = tl.S; OUT = S + "lib/"; ART = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/source")) + "/"
FLOW = [("Vid03FlowV4", "Flow V4"), ("Vid03FlowV3", "Flow V3"), ("Vid03Flow", "Flow"), ("Vid03FlowV2", "Flow V2")]
def plain(t): return re.sub(r"\s+", " ", t.replace("*", "").replace("\n", " ")).strip()
def slug(t): return re.sub(r"[^a-z0-9]+", "-", plain(t).lower()).strip("-")[:48].strip("-")
def ser(shots): return [[{k: m[k] for k in ("clip", "t", "last", "id")}, *r] for m, *r in shots]
class Book:
    def __init__(s): s.items = []; s.n = collections.Counter(); s.song_at = collections.Counter()
    def start(s, song):
        st = tl.song(song)["starts"]; i = s.song_at[song]; s.song_at[song] += 1; return st[i % len(st)] + (0 if i < len(st) else .001)
    def add(s, ch, pillar, hook, shots, song, title, **k):
        s.n[ch] += 1; i = dict(id=f"{ch}{s.n[ch]:03d}", channel=ch, pillar=pillar, hook=hook, shots=ser(shots), song=song, song_title=title, start=s.start(song), **k)
        i["file"] = f"{ch}{s.n[ch]:03d}_{slug(hook)}.mp4"; s.items.append(i)
def sheet_clip(png):
    out = f"{S}rec/sheet_{os.path.basename(png)[:-4]}.mp4"
    if not os.path.exists(out):
        from PIL import Image
        q = Image.open(png).convert("RGB").getpixel((3, 3)); green = q[1] > 180 and q[0] < 120 and q[2] < 120; key = "colorkey=0x%02x%02x%02x:0.28:0.06,despill=green," % q if green else ""; gray = ",hue=s=0,colorbalance=rm=.12:bm=.3,eq=brightness=-0.2" if green else ""
        subprocess.run([S + "ff", "-loglevel", "error", "-y", "-loop", "1", "-framerate", "60", "-t", "5", "-i", png, "-f", "lavfi", "-t", "5", "-i", "anullsrc=r=48000:cl=stereo", "-filter_complex", f"[0:v]split[a][b];[a]scale=270:480:force_original_aspect_ratio=increase,crop=270:480,gblur=sigma=14,eq=brightness=-0.25{gray},scale=1080:1920[bg];[b]{key}scale=1040:1040:force_original_aspect_ratio=decrease[fg];[bg][fg]overlay=(W-w)/2:700+(1040-h)/2-t*14,format=yuv420p[v]", "-map", "[v]", "-map", "1:a", "-c:v", "h264_videotoolbox", "-b:v", "14M", "-c:a", "aac", out], check=True)
    return dict(clip=out, t=1.0, last=5, id="sheet:" + os.path.basename(png))
def wide(name, t): return dict(clip=f"{S}wide/{name}.mp4", t=t, last=t + 4, id=f"{name}@{t}")
LATER = set(os.environ.get("LATER", "").split(","))
def plan():
    R = random.Random(11); P = gen.Planner(5); B = Book(); si = [0]
    def flow(): si[0] += 1; return FLOW[si[0] % 4]
    lens = [16, 10, 24, 14, 30, 18, 12]; li = [0]
    def ln(): li[0] += 1; return lens[li[0] % len(lens)]
    # One video for every first line, then a second cut of the strongest themes with new moments, song and length.
    for rnd in range(2):
        for tid, T in list(L.A.items()):
            if tid in LATER: continue
            for h in (ALT_T.get(tid, []) if rnd else T["hooks"]):
                song, title = flow(); sh = None
                for sec in (ln(), 14, 10, 8):
                    sh = P.plan(tid, h, sec, song, 0)
                    if sh: break
                if sh: B.add("A", T["pillar"], h, sh, song, title, tags=T["tags"], tag=T.get("tag"), theme=tid)
                else: print("no plan", tid, plain(h))
    for tid, hs in L.REACT_HOOKS.items():
        if tid in LATER: continue
        for j, h in enumerate(hs):
            song, title = flow(); sh = P.plan(tid, h, 15, song, 0)
            if not sh: continue
            B.add("A", "PseudoGod Reacts", h, sh, song, title, tags="#devlife #reaction", theme=tid, react=[x for x in L.REACT[tid]][j % 2:][:4], tag=L.A[tid].get("tag"))
    for j, h in enumerate(L.MISSION_HOOKS * 2):
        song, title = flow(); T = dict(pillar="Mission", hooks=[h], steps=[([a[(j // 7) % len(a)]], "any", 2) for a in L.MISSION_STEPS], end="any", tags="#opensource #ai"); L.A["mission"] = T
        hh = h if j < 7 else MISSION2[j - 7]; T["hooks"] = [hh]; sh = P.plan("mission", hh, 20 if j < 7 else 14, song, 0)
        if sh: B.add("A", "Mission", hh, sh, song, title, tags="#opensource #ai", mission=True, theme="mission")
    # Made with AI: the drawing, then the same thing alive in the game.
    for png, h, key, lv in ART_SHOTS:
        if not os.path.exists(ART + png): print("no art", png); continue
        song, title = flow(); T = dict(steps=[(["AI Drew *This*"], key, 1), (["Now It *Fights Back*" if lv else "Now It's *Alive*"], key, 3), (["*Every* Drawing Made With AI"], key, 3)], end=key, level=lv, pillar="Made With AI", tags="#madewithai"); L.A["art"] = T
        sh = P.plan("art", h, 14, song, 0)
        if sh: k = sh[0][1]; sh.insert(1, [sheet_clip(ART + png), k * 2, "AI Drew *This*"]); sh[2][2] = "Now It's *In The Game*"; [x.__setitem__(2, None) for x in sh[3:4]]; B.add("A", "Made With AI", h, sh, song, title, tags="#madewithai #gamedev", theme="art")
    for h, facts in FACTS:
        song, title = flow(); T = dict(steps=[([f], "any", 2) for f in facts], end="any", pillar="Made With AI", tags=""); L.A["facts"] = T; sh = P.plan("facts", h, 16, song, 0)
        if sh: B.add("A", "Made With AI", h, sh, song, title, tags="#madewithai #claude", theme="facts")
    for h, seq in DAYS:
        song, title = flow(); bt = 60 / tl.song(song)["bpm"]; k = 2 if bt * 2 >= .95 else 3; sh = []
        for text, src in seq:
            if isinstance(src, tuple): m = [wide(src[0], t) for t in src[1:]]
            else: m = [x for x in (P.pick(src, {}, [(y[0]["clip"], y[0]["t"]) for y in sh], 9) for _ in range(2)) if x]
            for q, x in enumerate(m): sh.append([x, k, text if q == 0 else None])
        B.add("A", "Devlog Days", h, [[sh[0][0], sh[0][1], sh[0][2], True]] + sh[1:], song, title, tags="#devlog #gamedev", theme="days")
    # Whole runs with a clock.
    sp = []
    for f in sorted(glob.glob(S + "rec/*_0.json")):
        d = json.load(open(f)); lv = d["level"]; fin = [e for e in d["log"] if e[1] == "finish"]
        if fin and os.path.exists(f[:-5] + ".mp4") and lv not in gen.FALLS and not any(e[1] == "froze" for e in d["log"]) and 8 < fin[0][2] / 60 < 50: sp.append((lv, d["name"], fin[0][2] / 60, fin[0][0] / 60, f[:-5] + ".mp4", [e[0] / 60 for e in d["log"] if e[1] in ("kill", "lit", "absorb", "slam")]))
    for j, (lv, name, secs, end, clip, hits) in enumerate(sp):
        song, title = flow(); h = L.SPEED_HOOKS[j % 5].format(name=name, time=f"{secs:.2f}s" if j % 5 != 4 else f"{secs:.2f} Seconds")
        B.add("A", "AI Speedrun", h, [], song, title, tags="#speedrun #tas", tag="AI Speedrun", theme="speedrun", run=dict(clip=clip, secs=secs, end=end, hits=hits), level=name)
    # SPANKYLABS MUSIC: the song is the subject. One batch per song.
    ks = ["flip", "combat", "rebound", "bullets", "worlds", "bossrush", "blast", "close", "slide", "portals"]; q = 0
    for f in sorted(glob.glob(S + "songs/*.beat.json")):
        n = os.path.basename(f)[:-10]; inf = SONGS.get(n)
        if not inf or inf.get("skip"): continue
        for j in range(inf.get("count", 5)):
            h = inf["hooks"][j] if j < len(inf["hooks"]) else MUSIC_HOOKS[q % len(MUSIC_HOOKS)].format(song=inf["title"]); q += j >= len(inf["hooks"])
            lines = inf.get("lines", MUSIC_LINES[(q + j) % len(MUSIC_LINES)]); sh = None
            for att in range(10):
                tid = ks[(q + j * 3 + att) % len(ks)]; T = dict(L.A[tid]); T["steps"] = [([c], key, 3) for c, key in zip(lines, [s[1] for s in T["steps"]] + ["any"])]; L.A["music"] = T
                sh = P.plan("music", h, [15, 22, 12, 30, 18][(j + att // 4) % 5], n, 0, most_used=9)
                if sh: break
            if sh: B.add("C", "Song: " + inf["title"], h, sh, n, inf["title"], tags=inf.get("tags", "#newmusic #sunoai"), theme=tid, explicit=inf.get("explicit", False), hold=inf.get("hold"), pose=POSES[(q + j) % len(POSES)])
    # Every fifth video of the game channel closes with the mission.
    A = [i for i in B.items if i["channel"] == "A"]; have = sum(1 for i in A if i.get("mission")); need = round(len(A) / 5) - have
    rest = [i for i in A if not i.get("mission") and i["pillar"] not in ("Rage Compilation",)]
    for i in rest[::max(1, len(rest) // max(1, need))][:need]: i["mission"] = True
    json.dump(B.items, open(S + "plan.json", "w"), indent=0); c = collections.Counter((i["channel"], i["pillar"]) for i in B.items); print(len(B.items)); [print(k, v) for k, v in c.items()]
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "words.py")).read()); exec(open(S + "songs_info.py").read())
def render(i):
    out = OUT + i["channel"] + "/" + i["file"]
    if os.path.exists(out): return out
    os.makedirs(os.path.dirname(out), exist_ok=True); tmp = out[:-4] + ".part.mp4"; bpm = tl.song(i["song"])["bpm"]; ex = {}
    kw = dict(tag=i.get("tag"), mission=i.get("mission", False), end_pose=["pg_wave", "pg_point", "pg_celebrate"][int(i["id"][1:]) % 3])
    if i.get("run"):
        r = i["run"]; total = r["end"] + .4 + 2.4; t0 = min(max(i["start"] - 4, 0), max(0, tl.song(i["song"])["length"] - total - 1))
        spec = dict(segs=[[r["clip"], .15, r["end"] - .15 + .25], [r["clip"], max(r["end"] - 4, 0), 2.4]], caps=[[0, 3.2, i["hook"], "hook"], [r["end"] - 1.4, 99, f"*{r['secs']:.2f}* Seconds.\nBeat *That*", "cap"]], hits=[(h - .15, .05) for h in r["hits"]][:40], end=2.4, clock=[r["end"] - r["secs"] - .15, r["end"] - .15], music=f"{S}songs/{i['song']}.wav", music_at=t0, sfx=1.0, mus=.75, rate="8M", **kw)
        mk.build(spec, tmp)
    else:
        if i["channel"] == "C": ex = dict(bars=True, title=f"*{i['song_title']}*  Spanky M C Cracken", bob=bpm / 60, poses=[[0, 99, i["pose"], 280, None, 1250]]); kw["tag"] = None
        if i.get("react"):
            sh, B0 = i["shots"], tl.song(i["song"])["beats"]; b0 = [b for b in B0 if b >= i["start"] - .02]; tot = b0[sum(x[1] for x in sh)] - b0[0]; n = len(i["react"]); ex = dict(tag_x=640, bob=bpm / 120, poses=[[tot * q / n, tot * (q + 1) / n - .02, p, 420, 65, 1195] for q, (p, _) in enumerate(i["react"])])
        tl.make(i["shots"], i["song"], i["start"], tmp, sfx=.35 if i["channel"] == "C" else 1.0, mus=1.0 if i["channel"] == "C" else .8, extra=ex, **kw)
    os.rename(tmp, out); return out
if __name__ == "__main__":
    if sys.argv[1] == "plan": plan()
    else:
        from multiprocessing.pool import ThreadPool as Pool
        I = [i for i in json.load(open(S + "plan.json")) if len(sys.argv) < 3 or sys.argv[2] in ("all", i["channel"], i["id"])]
        # Films being made again (one name a line in refilm.txt) are left for the next run.
        wait = set(open(S + "refilm.txt").read().split()) if os.path.exists(S + "refilm.txt") else set()
        def clips(i): return {os.path.basename(m[0]["clip"])[:-4] for m in i["shots"]} | ({os.path.basename(i["run"]["clip"])[:-4]} if i.get("run") else set())
        I = [i for i in I if not clips(i) & wait]
        def safe(i):
            try: return render(i)
            except Exception as e: return f"FAILED {i['id']} {str(e)[-300:]}"
        with Pool(int(sys.argv[3]) if len(sys.argv) > 3 else 2) as p:
            for r in p.imap(safe, I): print(os.path.basename(r) if "FAILED" not in r else r, flush=True)
