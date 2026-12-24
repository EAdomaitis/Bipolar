"""Finds each song's beat and its most energetic starting places. Writes songs/<name>.beat.json"""
import sys, os, json, glob
S = os.environ.get("VIDEO_LIBRARY", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../builds/video_library"))) + "/"; sys.path.insert(0, S + "py")
import numpy as np
from scipy.io import wavfile
from scipy.signal import stft
def analyse(f):
    sr, x = wavfile.read(f); x = x.astype(np.float32).mean(1) / 32768; x = x[:len(x) // 2 * 2].reshape(-1, 2).mean(1); sr //= 2
    hop = 240; fr = sr / hop
    _, _, Z = stft(x, sr, nperseg=1024, noverlap=1024 - hop, boundary=None); M = np.log1p(80 * np.abs(Z))
    d = np.maximum(np.diff(M, axis=1), 0); low = d[:9].sum(0) * 2.2; full = d.sum(0) / 8; on = low + full
    k = int(fr * .5); on = np.maximum(on - np.convolve(on, np.ones(2 * k) / (2 * k), "same"), 0); on /= on.std() + 1e-9
    ac = np.correlate(on, on, "full")[len(on) - 1:]; best = (0, 0)
    for bpm in np.arange(70, 176, .25):
        p = 60 * fr / bpm; s = sum(np.interp(p * m, np.arange(len(ac)), ac) / m ** .5 for m in (1, 2, 4, 8)) * np.exp(-.5 * (np.log2(bpm / 118) / .7) ** 2)
        best = max(best, (s, bpm))
    # Refine tempo and phase together over the whole song, then let beats follow local onsets.
    b0 = best[1]; top = (0, b0, 0)
    for bpm in np.arange(b0 - .5, b0 + .5, .02):
        p = 60 * fr / bpm; n = int(len(on) / p) - 1
        for ph in np.arange(0, p, 2): top = max(top, (np.interp(ph + p * np.arange(n), np.arange(len(on)), on).sum() / n, bpm, ph))
    _, bpm, ph = top; p = 60 * fr / bpm; beats = []; t = ph
    while t < len(on) - p:
        a, b = int(max(t - p * .10, 0)), int(t + p * .10) + 1; j = a + int(np.argmax(on[a:b])); t2 = t + .18 * (j - t) if on[j] > 1 else t; beats.append(t2); t = t2 + p
    beats = np.array(beats) / fr + 512 / sr
    # Bars start where the low end hits hardest.
    lo = np.interp(beats * fr, np.arange(len(low)), low); bar = int(np.argmax([lo[i::4].mean() for i in range(4)]))
    rms = np.sqrt(np.convolve(x ** 2, np.ones(sr) / sr, "same") + 1e-9)
    downs = beats[bar::4]; e = np.array([rms[int(t * sr):int((t + 8) * sr)].mean() if t + 16 < len(x) / sr else 0 for t in downs]); pre = np.array([rms[int(max(t - 3, 0) * sr):int(t * sr) + 1].mean() for t in downs])
    score = e / (e.max() + 1e-9) + .35 * np.clip((e - pre) / (e.max() + 1e-9), 0, 1); order = np.argsort(-score); picks = []
    for i in order:
        if e[i] > 0 and all(abs(downs[i] - q) > 7 for q in picks): picks.append(float(downs[i]))
    json.dump({"bpm": round(float(bpm), 2), "beats": [round(float(b), 3) for b in beats], "bar": bar, "starts": picks[:16], "length": len(x) / sr, "sharp": round(float(top[0]), 2)}, open(f[:-4] + ".beat.json", "w"))
    return os.path.basename(f), round(float(bpm), 2), "strength", round(float(top[0]), 2), "starts", [round(p, 1) for p in picks[:5]]
if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(3) as p:
        for r in p.imap(analyse, sys.argv[1:] or sorted(glob.glob(S + "songs/*.wav"))): print(*r, flush=True)
