"""Moves the browser version's big files to their own address, so a crowd does not use up the website's traffic.
    python3 tools/host_files.py builds/web builds/files https://files.spankylabs.com
The page keeps index.html and index.js. The engine, the game and the songs go to builds/files, in folders named
after what is in them. A changed file gets a new address, so browsers may keep every file for good.
tools/upload_files.sh sends builds/files there."""
import hashlib, json, os, re, shutil, sys

web, out, address = sys.argv[1], sys.argv[2], sys.argv[3].rstrip("/")
page = open(f"{web}/index.html").read()
found = re.search(r"const GODOT_CONFIG = (\{.*\});", page)
if not found or "bipolarSong" in page:
    sys.exit("index.html is not a fresh web build")
shutil.rmtree(out, ignore_errors=True)


def mark(*paths):
    total = hashlib.sha256()
    for path in paths:
        total.update(open(path, "rb").read())
    return total.hexdigest()[:12]


parts = [f"{web}/index.{end}" for end in ("wasm", "pck", "audio.worklet.js", "audio.position.worklet.js")]
folder = "game/" + mark(*parts)
os.makedirs(f"{out}/{folder}")
config = json.loads(found.group(1))
config["fileSizes"] = {f"{address}/{folder}/{name}": size for name, size in config["fileSizes"].items()}
config["executable"] = f"{address}/{folder}/index"
for path in parts:
    shutil.move(path, f"{out}/{folder}/")

songs = {}
os.makedirs(f"{out}/songs")
for name in sorted(os.listdir(f"{web}/songs")):
    path = f"{web}/songs/{name}"
    if name.endswith(".song"):
        kept = f"{name[:-5]}-{mark(path)}.song"
        songs[name[:-5]] = f"{address}/songs/{kept}"
        shutil.move(path, f"{out}/songs/{kept}")
shutil.rmtree(f"{web}/songs")
page = page.replace(found.group(0), f"window.bipolarSong = {json.dumps(songs)};\nconst GODOT_CONFIG = {json.dumps(config)};")
open(f"{web}/index.html", "w").write(page)
print(f"{folder} and {len(songs)} songs are ready in {out}")
