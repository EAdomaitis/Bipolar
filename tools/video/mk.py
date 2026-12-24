"""Builds one vertical short from a spec. Text is Fredoka Bold, purple outline, yellow and white."""
import os, sys, json, subprocess, hashlib
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
S = os.environ.get("VIDEO_LIBRARY", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../builds/video_library"))) + "/"
sys.path.insert(0, S + "py")
FF = S + "ff"
YEL, WHI, PUR, DARK = (255, 221, 51), (255, 255, 255), (91, 33, 182), (24, 8, 54)
END = 2.4

def font(n):
    f = ImageFont.truetype(S + "fonts/Fredoka.ttf", n); f.set_variation_by_axes([700, 100]); return f

def lines_of(words, f, most):
    out, cur = [], []
    for w in words:
        if cur and f.getlength(" ".join(x[0] for x in cur + [w])) > most: out.append(cur); cur = []
        cur.append(w)
    return out + [cur]

def words_of(text):
    """*starred* words are yellow. A newline breaks the line."""
    rows = []
    for row in text.split("\n"):
        ws, on = [], False
        for w in row.split():
            a = w.startswith("*"); b = w.rstrip("!?.,").endswith("*") and len(w) > 1
            on = on or a; ws.append((w.replace("*", ""), YEL if on else WHI)); on = on and not b
        rows.append(ws)
    return rows

def text_image(text, size, most, stroke=None):
    while True:
        f = font(size); rows = [l for r in words_of(text) for l in lines_of(r, f, most)]
        wide = max(f.getlength(" ".join(w for w, _ in r)) for r in rows)
        if (wide <= most and len(rows) <= 4) or size <= 40: break
        size -= 4
    st = stroke or max(8, size // 8); lh = int(size * 1.12)
    im = Image.new("RGBA", (int(wide) + st * 4 + 20, lh * len(rows) + st * 4 + 16)); d = ImageDraw.Draw(im)
    sh = Image.new("RGBA", im.size); ds = ImageDraw.Draw(sh)
    for pas in (0, 1):
        for i, r in enumerate(rows):
            w = f.getlength(" ".join(x for x, _ in r)); x = (im.width - w) / 2; y = st * 2 + i * lh
            for word, c in r:
                if pas == 0: ds.text((x, y + 7), word, font=f, fill=DARK + (170,), stroke_width=st + 2, stroke_fill=DARK + (170,)); d.text((x, y), word, font=f, fill=c, stroke_width=st, stroke_fill=PUR)
                else: d.text((x, y), word, font=f, fill=c)
                x += f.getlength(word + " ")
    sh = sh.filter(ImageFilter.GaussianBlur(4)); sh.alpha_composite(im); return sh

def chip(text):
    f = font(34); w = int(f.getlength(text)); im = Image.new("RGBA", (w + 44, 58)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, w + 43, 57), 18, fill=(91, 33, 182, 225), outline=(255, 255, 255, 235), width=3); d.text((22, 6), text, font=f, fill=WHI); return im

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
    im = Image.new("RGBA", (1080, 1920), (14, 4, 34, 178)); logo = f"{S}pg/logo.png"; y = 330
    if os.path.exists(logo):
        l = Image.open(logo).convert("RGBA"); l = l.resize((820, int(l.height * 820 / l.width)), Image.LANCZOS); im.alpha_composite(l, (130, y)); y += l.height + 20
    t = text_image("*Play Free At*\nspankylabs.com", 118, 900); im.alpha_composite(t, ((1080 - t.width) // 2, 560)); y = 560 + t.height
    t = text_image(line or ("One Open-Source Idea Each\n$1 = 1 Vote. Help Save Humanity" if mission else "In Your Browser. No Download"), 52, 800); im.alpha_composite(t, ((950 - t.width) // 2, y + 6))
    p = pose(pose_name, 520); im.alpha_composite(p, (max(20, (950 - p.width) // 2), 1090)); return im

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
            for x0 in (72 + b * 4, 68 - b * 4): F[i, 26 - H[i, b]:, x0:x0 + 3] = (255, 221, 51, 235) if b % 2 == 0 else (150, 92, 246, 235)
    F.tofile(out)

def build(spec, out):
    """spec: segs [[file, start, length, speed?, zoom?]], caps [[from, to, text, where, size?]], tag, poses [[from, to, name, h, x, y]], music, music_at, sfx, mission, end_pose, end_line"""
    tmp = f"{S}tmp/{hashlib.md5(out.encode()).hexdigest()[:10]}"; os.makedirs(tmp, exist_ok=True)
    segs = spec["segs"]; total = sum(s[2] / (s[3] if len(s) > 3 else 1) for s in segs); inp, fc, n = [], [], 0
    for i, s in enumerate(segs):
        sp = s[3] if len(s) > 3 else 1; z = s[4] if len(s) > 4 else 1
        inp += ["-ss", f"{s[1]:.3f}", "-t", f"{s[2]:.3f}", "-i", s[0]]
        crop = f",scale={int(1080*z/2)*2}:{int(1920*z/2)*2},crop=1080:1920:(iw-1080)/2:(ih-1920)*0.6" if z != 1 else ",scale=-2:1920,crop=1080:1920" if "/wide/" in s[0] else ",scale=1080:1920"
        fc.append(f"[{i}:v]setpts=(PTS-STARTPTS)/{sp},fps=60{crop},setsar=1,format=yuv420p[v{i}]")
        fc.append(f"[{i}:a]asetpts=PTS-STARTPTS,atempo={min(max(sp,0.5),2)},aresample=48000,aformat=channel_layouts=stereo[a{i}]")
    n = len(segs); inp += ["-ss", f"{spec.get('music_at', 0):.3f}", "-t", f"{total:.3f}", "-i", spec["music"]]
    fc.append("".join(f"[v{i}][a{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[cat][game]"); n += 1
    hits = spec.get("hits", []); wave = "+".join(f"between(t,{h:.3f},{h+0.34:.3f})*{a}*exp(-11*(t-{h:.3f}))" for h, a in hits)
    fc.append(f"[cat]scale=w='2*trunc(540*(1+{wave}))':h='2*trunc(960*(1+{wave}))':eval=frame:flags=fast_bilinear,crop=1080:1920:(iw-1080)/2:(ih-1920)*0.58,setsar=1[base]" if hits else "[cat]null[base]")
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
        a, b = spec["clock"]; e = f"min(max(t-{a:.3f},0),{b-a:.3f})"
        fc.append(f"[{last}]drawtext=fontfile={S}fonts/FredokaBold.ttf:fontsize=104:fontcolor=0xFFDD33:borderw=11:bordercolor=0x5B21B6:x=(w-240)/2:y=1500:text='%{{eif\\:floor({e})\\:d}}.%{{eif\\:floor(mod({e}*100\\,100))\\:d\\:2}}':enable='lt(t,{stop:.3f})'[clk]"); last = "clk"
    if spec.get("tag"): lay(chip(spec["tag"]), spec.get("tag_x", 65), 1180, 0, stop, False)
    for a, b, name, h, x, y in spec.get("poses", []): p = pose(name, h); lay(p, x if x is not None else (950 - p.width) // 2, y, a, min(b, stop), a > 0, spec.get("bob"))
    if spec.get("title"): t = text_image(spec["title"], 54, 900, 7); lay(t, (1080 - t.width) // 2, 1640 - t.height, 0, stop, False)
    for c in spec["caps"]:
        a, b, text, where = c[:4]; size = c[4] if len(c) > 4 else (100 if where == "hook" else 86)
        im = text_image(text, size, 940)
        x, y = (1080 - im.width) // 2, 425
        lay(im, x, y, a, min(b, stop), a > 0)
    if spec.get("end", END) > .1: lay(end_card(spec.get("mission"), spec.get("end_pose", "pg_wave"), spec.get("end_line")), 0, 0, stop, total + 1, False)
    fc.append(f"[game]volume={spec.get('sfx', 0.9)},apad,atrim=0:{total:.3f}[g];[{len(segs)}:a]aresample=48000,aformat=channel_layouts=stereo,volume={spec.get('mus', 0.85)},afade=t=out:st={total-0.7:.3f}:d=0.7,apad,atrim=0:{total:.3f}[m]")
    fc.append(f"[g][m]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-12:TP=-1.0:LRA=7,aresample=48000[aud]")
    if spec.get("crop"): fc.append(f"[{last}]crop={spec['crop']}[crp]"); last = "crp"
    cmd = [FF, "-hide_banner", "-loglevel", "error", "-y"] + inp + ["-filter_complex", ";".join(fc), "-map", f"[{last}]", "-map", "[aud]", "-t", f"{total:.3f}", "-threads", "4", "-r", str(spec.get("fps", 60)), "-c:v", "h264_videotoolbox", "-profile:v", "high", "-b:v", spec.get("rate", "9M"), "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out]
    r = subprocess.run(cmd, capture_output=True, text=True)
    for f in pics: os.remove(f)
    os.rmdir(tmp)
    if r.returncode: raise RuntimeError(out + "\n" + r.stderr[-900:])
    return total
