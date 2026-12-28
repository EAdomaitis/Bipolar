"""Moves the browser version's big files to their own address, so a crowd does not use up the website's traffic.
    python3 tools/host_files.py builds/web builds/files https://files.spankylabs.com
The page keeps index.html and index.js. The engine, the game and the songs go to builds/files, in folders named
after what is in them. A changed file gets a new address, so browsers may keep every file for good.
tools/upload_files.sh sends builds/files there.
If a player's network cannot reach that address, the page starts the copy that is still next to it on the website.
That copy may be an older build, but must come from the same version of Godot."""
import hashlib, json, os, re, shutil, sys

# Tries the smallest file for real, not from the browser's cache.
CHOOSE = """// The files next to this page, if the file host cannot be reached.
async function chooseFiles() {
	try {
		const answer = await fetch(GODOT_CONFIG.executable + '.audio.position.worklet.js', { cache: 'no-store', signal: AbortSignal.timeout(6000) });
		if (answer.ok) {
			return {};
		}
	} catch (err) {
		console.warn('The file host is out of reach, so the game comes from here.', err);
	}
	window.bipolarSong = {};
	return NEAR;
}

"""

# The game itself is too big for the browser's usual storage, so it was downloaded again on every visit. This keeps it
# in the storage meant for big files. Only files with their own address are kept, because those never change.
KEEP = """// The game's big file, from this browser's own storage if it is there. Otherwise it is downloaded and kept.
async function keptFetch(file) {
	if (!file.startsWith('ADDRESS') || !file.endsWith('.pck') || !window.caches) {
		return fetch(file);
	}
	let shelf = null;
	try {
		shelf = await caches.open('bipolar-game');
		const kept = await shelf.match(file);
		if (kept) {
			return kept;
		}
	} catch (err) {
		return fetch(file);
	}
	const answer = await fetch(file);
	if (answer.ok) {
		// Keeping it can fail, on a full phone or in a private window. The game starts all the same.
		shelf.put(file, answer.clone()).then(async () => {
			for (const older of await shelf.keys()) {
				if (older.url !== file) {
					await shelf.delete(older);
				}
			}
		}).catch((err) => console.warn('The game could not be kept for next time.', err));
	}
	return answer;
}

"""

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
near = {"executable": config["executable"], "fileSizes": config["fileSizes"]}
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
for old, new in (
    ("(function () {\n\tconst statusOverlay", CHOOSE.replace("NEAR", json.dumps(near)) + KEEP.replace("ADDRESS", address) + "(function () {\n\tconst statusOverlay"),
    ("\t\tengine.startGame({\n", "\t\tchooseFiles().then((files) => engine.startGame({\n\t\t\t...files,\n"),
    ("\t\t}).then(() => {\n\t\t\tsetStatusMode('hidden');", "\t\t})).then(() => {\n\t\t\tsetStatusMode('hidden');"),
):
    if page.count(old) != 1:
        sys.exit(f"Godot's page has changed: {old!r}")
    page = page.replace(old, new)
open(f"{web}/index.html", "w").write(page)
script = open(f"{web}/index.js").read()
if script.count("\t\treturn fetch(file).then(") != 1:
    sys.exit("Godot's index.js has changed: it no longer downloads with fetch(file)")
open(f"{web}/index.js", "w").write(script.replace("\t\treturn fetch(file).then(", "\t\treturn (window.keptFetch || fetch)(file).then("))
print(f"{folder} and {len(songs)} songs are ready in {out}")
