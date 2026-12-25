"""Packs the songs in data/music.json for the browser version, which downloads each one when it is needed.
The first is left out: it is built into the game, so it plays at once.
    python3 tools/pack_songs.py builds/web/songs
See scripts/music/song_downloads.gd for the format."""
import json, os, struct, sys, zlib

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for song in json.load(open(f"{root}/data/music.json"))["songs"][1:]:
    name, kind = os.path.splitext(song["file"])
    path = f"{root}/songs/{song['file']}"
    if kind != ".mp3" or not os.path.exists(path):
        sys.exit(f"{song['file']} must be an MP3 in songs/, since the browser version offers it")
    data = open(path, "rb").read()
    with open(f"{out}/{name}.song", "wb") as file:
        file.write(struct.pack("<I", len(data)) + zlib.compress(data, 9))
