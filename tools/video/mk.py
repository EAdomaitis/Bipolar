"""Builds one vertical short from a spec. Text is the trailer's: the game's own pixel letters, black and white."""
import os, re, sys, json, subprocess, hashlib
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
S = os.environ.get("VIDEO_LIBRARY", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../builds/video_library"))) + "/"
sys.path.insert(0, S + "py")
FF = S + "ff"
END = 2.4

WHITE, BLACK = (255, 255, 255), (0, 0, 0)

def _glyphs():
    """The game's own letters, read from the game so both always match."""
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/ui/pixel_letters.gd")).read()
    g = {}
    for k, v in re.findall(r'"((?:\\.|[^"\\]))": \[([\d, ]+)\]', src): g[k[-1]] = [int(n) for n in v.split(",")]
    g.update({"$": [4, 15, 20, 14, 5, 30, 4], "=": [0, 0, 31, 0, 31, 0, 0], "#": [10, 10, 31, 10, 31, 10, 10]})
    return g
GLYPHS = _glyphs()

def rows_of(text):
    """[[(letter, boxed?)]] for each line. *starred* words are black on a white box."""
    rows = []
    for row in text.upper().split("\n"):
        on, r = False, []
        for ch in row:
            if ch == "*": on = not on
            else: r.append((ch, on))
        rows.append(r)
    return rows

def text_image(text, size=8, most=1000, gap=6):
    """`size` is how many video pixels wide one letter pixel is. It shrinks if a line would be wider than `most`."""
    rows = rows_of(text); longest = max(len(r) for r in rows); size = min(size, int(most // (longest * 6 + 3)))
    grow = max(3, round(size * .6)); lh = size * (7 + gap); pad = grow * 3 + size * 2
    im = Image.new("RGBA", ((longest * 6 - 1) * size + pad * 2, lh * len(rows) - gap * size + pad * 2)); d = ImageDraw.Draw(im)
    for part in ("edge", "box", "letter"):
        for i, r in enumerate(rows):
            x0 = pad + ((longest - len(r)) * 6 * size) // 2; y0 = pad + i * lh
            for j, (ch, on) in enumerate(r):
                if part == "box" and on:
                    d.rectangle((x0 - (size * 2 if j == 0 or not r[j - 1][1] else 0), y0 - size * 2, x0 + size * (7 if j + 1 == len(r) or not r[j + 1][1] else 6) - 1, y0 + size * 9 - 1), fill=WHITE)
                g = GLYPHS.get(ch, GLYPHS["?"])
                for y in range(7):
                    for x in range(5):
                        if g[y] & (16 >> x):
                            px, py = x0 + x * size, y0 + y * size
                            if part == "edge": d.rectangle((px - grow, py - grow, px + size + grow - 1, py + size + grow - 1), fill=BLACK)
                            elif part == "letter": d.rectangle((px, py, px + size - 1, py + size - 1), fill=BLACK if on else WHITE)
                x0 += size * 6
    return im

def shade(h=560):
    """A soft dark band behind the words, as in the trailer, so they read on any picture."""
    a = (np.sin(np.linspace(0, np.pi, h)) ** .8 * 150).astype(np.uint8); im = np.zeros((h, 1080, 4), np.uint8); im[..., :3] = 0; im[..., 3] = a[:, None]
    return Image.fromarray(im)

def chip(text): return text_image(text, 5, 900, gap=4)

_poses = {}
def pose(name, h):
    """v1_00 .. v3_33 (sheet, row, column), cut from the white with a white sticker edge; or pg_wave etc."""
    k = (name, h)
    if k in _poses: return _poses[k]
    cache = f"{S}pg/cut_{name}.png"
    if not os.path.exists(cache):
        if name.startswith("pg_"): im = Image.open(f"{S}pg/{name}.webp").convert("RGBA")
        else:
            sh = Image.open(f"{S}pg/CutePseudoGod_SpriteSheet_V{name[1]}.png").convert("RGB"); r, c = int(name[3]), int(name[4])
            cw, ch = sh.width / 4, sh.height / 4; im = sh.crop((int(c * cw) + 2, int(r * ch) + 2, int((c + 1) * cw) - 2, int((r + 1) * ch) - 2)).resize((880, 440), Image.LANCZOS)
            g = Image.new("RGB", (im.width + 2, im.height + 2), "white"); g.paste(im, (1, 1)); ImageDraw.floodfill(g, (0, 0), (255, 0, 255), thresh=36)
            a = np.array(g); keep = ~((a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)); m = Image.fromarray((keep * 255).astype("uint8"))
            base = Image.new("RGB", (im.width + 2, im.height + 2), "white"); base.paste(im, (1, 1)); edge = m.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.2))
            im = base.convert("RGBA"); im.putalpha(edge)
        im = im.crop(im.getbbox()); im.save(cache)
    im = Image.open(cache).convert("RGBA"); im = im.resize((int(im.width * h / im.height), h), Image.LANCZOS); _poses[k] = im; return im

def end_card(mission=False, pose_name="pg_wave", line=None):
    """Where to play. The animated name from the game's title screen goes above it, see `name` in build()."""
    im = Image.new("RGBA", (1080, 1920), (0, 0, 0, 205))
    def put(t, y): im.alpha_composite(t, ((1080 - t.width) // 2, y)); return y + t.height
    y = put(text_image("*PLAY FREE AT*\nSPANKYLABS.COM", 11, 1000), 640)
    put(text_image(line or ("ONE OPEN-SOURCE IDEA EACH\n$1 = 1 VOTE" if mission else "IN YOUR BROWSER. NO DOWNLOAD"), 5, 940), y)
    p = pose(pose_name, 520); im.alpha_composite(p, ((1080 - p.width) // 2, 1090)); return im

def bars_file(music, at, total, out):
    """36 mirrored bars that follow the song, as small raw pictures (30 a second)."""
    from scipy.io import wavfile
    sr, x = wavfile.read(music, mmap=True); x = np.asarray(x[int(at * sr):int((at + total) * sr) + sr // 10]).astype(np.float32); x = x.mean(1) if x.ndim > 1 else x
    N = 4096; w = np.hanning(N); f = np.geomspace(45, 9000, 19); idx = (f * N / sr).astype(int); n = int(total * 30); E = np.zeros((n, 18))
    for i in range(n):
        c = x[int(i / 30 * sr):][:N]; c = np.pad(c, (0, N - len(c))); m = np.abs(np.fft.rfft(c * w)); E[i] = [m[a:max(b, a + 1)].max() for a, b in zip(idx[:-1], idx[1:])]
    lo, hi = np.percentile(E, 20, 0), np.percentile(E, 98, 0) + 1e-6; E = np.clip((E - lo) / (hi - lo), 0, 1) ** .8
    for i in range(1, n): E[i] = np.maximum(E[i], E[i - 1] - .09)
    F = np.zeros((n, 26, 144, 4), np.uint8); H = (E * 24).astype(int) + 1
    for i in range(n):
        for b in range(18):
            for x0 in (72 + b * 4, 68 - b * 4): F[i, 26 - H[i, b]:, x0:x0 + 3] = (255, 255, 255, 235)
    F.tofile(out)

def build(spec, out):
    """spec: segs [[file, start, length, speed?, zoom?]], caps [[from, to, text, where, size?]], tag, poses [[from, to, name, h, x, y]], music, music_at, sfx, mission, end_pose, end_line"""
    tmp = f"{S}tmp/{hashlib.md5(out.encode()).hexdigest()[:10]}"; os.makedirs(tmp, exist_ok=True)
    segs = spec["segs"]; total = sum(s[2] / (s[3] if len(s) > 3 else 1) for s in segs); inp, fc, n = [], [], 0
    # "calm": {piece: how loud its game sounds may ever get, in dB}. Bursts of effects are held down to that and their sharp top is taken off. None is silence.
    def calm(i):
        if i not in spec.get("calm", {}): return ""
        most = spec["calm"][i]
        return "volume=0," if most is None else f"highpass=f=90,lowpass=f=6500,acompressor=threshold=0.05:ratio=8:attack=3:release=180,alimiter=limit={max(.0625, 10 ** (most / 20)):.4f}:level=0,"
    # Whole frames counted from the start of the video, so cuts never drift away from the beat or the words.
    cut = [0]; run = 0.0
    for s in segs: run += s[2] / (s[3] if len(s) > 3 else 1); cut.append(round(run * 60))
    for i, s in enumerate(segs):
        sp = s[3] if len(s) > 3 else 1; z = s[4] if len(s) > 4 else 1
        inp += ["-ss", f"{s[1]:.3f}", "-t", f"{s[2]:.3f}", "-i", s[0]]
        crop = f",scale={int(1080*z/2)*2}:{int(1920*z/2)*2},crop=1080:1920:(iw-1080)/2:(ih-1920)*0.6" if z != 1 else ",scale=-2:1920,crop=1080:1920" if "/wide/" in s[0] else ",scale=1080:1920"
        fc.append(f"[{i}:v]setpts=(PTS-STARTPTS)/{sp},fps=60,tpad=stop_mode=clone:stop_duration=1,trim=end_frame={cut[i+1]-cut[i]},setpts=PTS-STARTPTS{crop},setsar=1,format=yuv420p[v{i}]")
        fc.append(f"[{i}:a]asetpts=PTS-STARTPTS,atempo={min(max(sp,0.5),2)},aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:{(cut[i+1]-cut[i])/60:.5f},{calm(i)}afade=t=in:d=0.02,afade=t=out:st={(cut[i+1]-cut[i])/60-.03:.5f}:d=0.03[a{i}]")
    n = len(segs); inp += ["-ss", f"{spec.get('music_at', 0):.3f}", "-t", f"{total:.3f}", "-i", spec["music"]]
    fc.append("".join(f"[v{i}][a{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[cat][game]"); n += 1
    fc.append("[cat]null[base]")  # The picture never zooms or shakes to the beat: only the cuts follow the song.
    last = "base"; pics = []
    if spec.get("bars"):
        bars_file(spec["music"], spec["music_at"], total, f"{tmp}/bars.raw"); pics.append(f"{tmp}/bars.raw")
        inp.extend(["-f", "rawvideo", "-pix_fmt", "rgba", "-s", "144x26", "-r", "30", "-i", f"{tmp}/bars.raw"]); fc.append(f"[{n}:v]scale=1080:260:flags=neighbor[vb]"); n += 1
        fc.append(f"[base][vb]overlay=0:1360[based]"); last = "based"
    def lay(im, x, y, a, b, pop=True, bob=None):
        nonlocal last, n
        f = f"{tmp}/{len(pics)}.png"; im.save(f); pics.append(f); inp.extend(["-i", f]); k = f"o{len(pics)}"
        yy = f"{y}+70*exp(-14*(t-{a:.3f}))" if pop else str(y)
        if bob: yy += f"-26*abs(sin(PI*(t)*{bob:.4f}))"
        fc.append(f"[{last}][{n}:v]overlay=x={x}:y='{yy}':enable='between(t,{a:.3f},{b:.3f})':eval=frame:shortest=0[{k}]"); last = k; n += 1
    stop = total - spec.get("end", END)
    if spec.get("clock"):
        a, b = spec["clock"]; k = int((b - a) * 30) + 2; big = text_image("0" * 6, 13, 900).size
        with open(f"{tmp}/clock.raw", "wb") as o:
            for i in range(k):
                pic = Image.new("RGBA", big); t = text_image(f"{min(i / 30, b - a):.2f}", 13, 900); pic.alpha_composite(t, ((big[0] - t.width) // 2, 0)); o.write(pic.tobytes())
        pics.append(f"{tmp}/clock.raw"); inp.extend(["-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{big[0]}x{big[1]}", "-r", "30", "-i", f"{tmp}/clock.raw"])
        fc.append(f"[{n}:v]setpts=PTS+{a:.3f}/TB[ck];[{last}][ck]overlay=(W-w)/2:365:eof_action=repeat:enable='between(t,{a:.3f},{stop:.3f})'[clk]"); last = "clk"; n += 1
    if spec.get("tag"): lay(chip(spec["tag"]), spec.get("tag_x", 65), 1180, 0, stop, False)
    for a, b, name, h, x, y in spec.get("poses", []): p = pose(name, h); lay(p, x if x is not None else (950 - p.width) // 2, y, a, min(b, stop), a > 0, spec.get("bob"))
    if spec.get("title"): t = text_image(spec["title"], 6, 940); lay(t, (1080 - t.width) // 2, 1640 - t.height, 0, stop, False)
    if spec.get("dim"): lay(Image.new("RGBA", (1080, 1920), (0, 0, 0, 175)), 0, 0, *spec["dim"], False)
    # Words sit low, over a soft shade, as in the trailer. "title" is the big name, "small" is for longer lines.
    for c in spec["caps"]:
        a, b, text, where = c[:4]; size = {"small": 6, "held": 7, "big": 14, "huge": 30}.get(where, 8)
        im = text_image(text, size, 960); mid = c[4] if len(c) > 4 else spec.get("text_y", 1430)
        if len(c) < 5: g = shade(im.height + 200); lay(g, 0, mid - g.height // 2, a, min(b, stop), False)
        lay(im, (1080 - im.width) // 2, mid - im.height // 2, a, min(b, stop), False)
    if spec.get("end", END) > .1: lay(spec.get("end_image") or end_card(spec.get("mission"), spec.get("end_pose", "pg_wave"), spec.get("end_line")), 0, 0, stop, total + 1, False)
    if spec.get("name"):  # [film of the title on black, where to start]: black is cut away and the rest sits on the end card.
        inp.extend(["-ss", f"{spec['name'][1]:.3f}", "-t", f"{total - stop + .5:.3f}", "-i", spec["name"][0]])
        fc.append(f"[{n}:v]fps=60,setpts=PTS-STARTPTS+{stop:.3f}/TB,colorkey=0x000000:0.09:0.10[nm];[{last}][nm]overlay=0:-215:enable='gte(t,{stop:.3f})':eof_action=pass[nmd]"); last = "nmd"; n += 1
    # One clear sound at a time: the song dips while somebody talks ("talk": [[from, to], ...]), and the game goes silent from "game_until".
    hush = "1"
    for a, b in spec.get("talk", []): hush += f"*(1-0.9*clip(min((t-{a:.3f}+0.15)/0.15,({b:.3f}+0.3-t)/0.3),0,1))"
    fc.append(f"[game]volume={spec.get('sfx', 0.9)},volume=0:enable='gte(t,{spec.get('game_until', total + 1):.3f})',apad,atrim=0:{total:.3f}[g];[{len(segs)}:a]aresample=48000,aformat=channel_layouts=stereo,volume={spec.get('mus', 0.85)},volume='{hush}':eval=frame,afade=t=out:st={total-0.7:.3f}:d=0.7,apad,atrim=0:{total:.3f}[m]")
    fc.append(f"[g][m]amix=inputs=2:duration=first:normalize=0,{spec.get('level', 'loudnorm=I=-12:TP=-1.0:LRA=7')},aresample=48000[aud]")
    if spec.get("crop"): fc.append(f"[{last}]crop={spec['crop']}[crp]"); last = "crp"
    cmd = [FF, "-hide_banner", "-loglevel", "error", "-y"] + inp + ["-filter_complex", ";".join(fc), "-map", f"[{last}]", "-map", "[aud]", "-t", f"{total:.3f}", "-threads", "4", "-r", str(spec.get("fps", 60)), "-c:v", "h264_videotoolbox", "-profile:v", "high", "-b:v", spec.get("rate", "9M"), "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out]
    r = subprocess.run(cmd, capture_output=True, text=True)
    for f in pics: os.remove(f)
    os.rmdir(tmp)
    if r.returncode: raise RuntimeError(out + "\n" + r.stderr[-900:])
    return total
