"""Turns every new song in the music folder into its own batch of videos.
python3 new_songs.py            look for new songs and make their batch
python3 new_songs.py --list     only show what is new"""
import os, sys, json, subprocess, re, csv, random
import tl, batch, gen, mk, beats, library as L
S = tl.S; C = json.load(open(S + "settings.json")); DONE = S + "songs_done.json"
RUDE = re.compile(r"fuck|shit|bitch|dick|cock|nigg|wigg|\bho\b|pussy", re.I); PRIVATE = [w.lower() for w in C.get("never_say", [])]
def key(f): return re.sub(r"[^A-Za-z0-9]+", "_", os.path.splitext(f)[0]).strip("_")
def lyrics(wav):
    from faster_whisper import WhisperModel
    m = WhisperModel("small.en", compute_type="int8", cpu_threads=4, download_root=S + "models"); return " ".join(s.text.strip() for s in m.transcribe(wav, language="en", vad_filter=True)[0])
def main():
    done = json.load(open(DONE)) if os.path.exists(DONE) else []; seen = set(done); new = []
    for f in sorted(os.listdir(C["songs_folder"])):
        if f.lower().endswith((".wav", ".mp3", ".m4a")) and key(f) not in seen: seen.add(key(f)); new.append(f)
    print(len(new), "new songs:", new)
    if "--list" in sys.argv: return
    for f in new:
        k = key(f); title = re.sub(r"[_\s]+", " ", os.path.splitext(f)[0]).strip(); wav = f"{S}songs/{k}.wav"
        subprocess.run([mk.FF, "-loglevel", "error", "-y", "-i", os.path.join(C["songs_folder"], f), "-ar", "48000", "-ac", "2", wav], check=True); beats.analyse(wav); words = lyrics(wav)
        warn = (["Strong language"] if RUDE.search(words) else []) + ([f"Says a private name: {w}" for w in PRIVATE if w in words.lower()])
        out = os.path.join(C["output_folder"], k); os.makedirs(out, exist_ok=True); P = gen.Planner(random.randrange(10**6)); rows = []; B = batch.Book(); B.n["C"] = 900
        for j, h in enumerate(random.sample(batch.MUSIC_HOOKS, 6)):
            T = dict(random.choice([L.A[x] for x in ("flip", "combat", "rebound", "bullets", "bossrush", "blast", "slide")])); T["steps"] = [([c], s[1], 3) for c, s in zip(random.choice(batch.MUSIC_LINES), T["steps"])]; L.A["music"] = T; h = h.format(song=title)
            sh = P.plan("music", h, [15, 22, 12, 30, 18, 9][j], k, 0, most_used=99)
            if sh: B.add("C", "Song: " + title, h, sh, k, title, pose=random.choice(batch.POSES))
        batch.OUT = out + "/"
        for i in B.items:
            i["file"] = f"{k}_{i['id'][1:]}.mp4"; os.replace(batch.render(i), out + "/" + i["file"]); rows.append([i["file"], batch.plain(i["hook"]), f"{batch.plain(i['hook'])}\n{title} by Spanky M C Cracken, made with Suno.\nPlay free at spankylabs.com", "#aimusic #indiegame", "; ".join(warn) or "ok"]); print(i["file"], flush=True)
        os.rmdir(out + "/C")
        with open(out + "/captions.csv", "w", newline="") as o: w = csv.writer(o); w.writerow(["file", "title", "caption", "hashtags", "check first"]); w.writerows(rows)
        open(out + "/words_in_the_song.txt", "w").write(words); done.append(k); json.dump(done, open(DONE, "w")); print("Batch ready:", out, warn or "")
if __name__ == "__main__": main()
