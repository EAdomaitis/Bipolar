#!/bin/sh
# film_level.sh <level> <seed> <song>: films a bot playing one level, upright, into builds/video_library/rec.
# The floor lights follow <song>, an mp3 in the filming copy's songs folder (copied there from songs/ and imported). It is not heard.
# Seed 0 is a clean run, 1 to 3 are clumsy, 4 and up are reckless (real deaths). Uses a separate copy of the game.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; C="$L/game"; n="$1_$2_$3"; G=/Applications/Godot.app/Contents/MacOS/Godot
if [ ! -d "$C" ]; then git clone -q "$R" "$C" && git -C "$C" apply "$R/tools/video/film/upright_camera.patch" && "$G" --headless --path "$C" --import; fi
mkdir -p "$L/rec"; LEVEL=$1 SEED=$2 SONG="res://songs/$3.mp3" OUT="$L/rec/$n.json" "$G" --path "$C" --write-movie "$L/rec/$n.avi" --fixed-fps 60 --disable-vsync --resolution 1080x1920 -s "$R/tools/video/film/film_level.gd" || exit 1
"$L/ff" -loglevel error -y -i "$L/rec/$n.avi" -c:v h264_videotoolbox -b:v 24M -pix_fmt yuv420p -color_range tv -c:a aac -b:a 192k "$L/rec/$n.mp4" && rm "$L/rec/$n.avi"
rm -rf "$HOME/Library/Application Support/Godot/app_userdata/Bipolar/test_film_$1_"*
