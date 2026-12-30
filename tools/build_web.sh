#!/bin/sh
# Builds the browser version into builds/web. Needs Godot 4.8's web export files.
cd "$(dirname "$0")/.." || exit 1
mkdir -p builds/web && touch builds/.gdignore
rm -f builds/web/index.* builds/web/songs/*.song
"${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --headless --path . --export-release Web builds/web/index.html || exit 1
# The levels the website adds up for its whole-game board (play/100). Goes live with the other index.* files.
"${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --headless --path . -s tools/level_boards.gd -- builds/web/index.levels.json builds/web/index.boards.json || exit 1
python3 tools/calm_audio.py builds/web || exit 1
python3 tools/steady_memory.py builds/web || exit 1
python3 tools/pack_songs.py builds/web/songs || exit 1
ls -lh builds/web builds/web/songs
