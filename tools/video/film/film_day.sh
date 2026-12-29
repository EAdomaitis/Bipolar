#!/bin/sh
# film_day.sh <day number> <commit> [level]: films an old version of the game into builds/video_library/story/day<number>.mp4.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; C="$L/day$1"; G=/Applications/Godot.app/Contents/MacOS/Godot
if [ ! -d "$C" ]; then git clone -q "$R" "$C" && git -C "$C" checkout -q "$2" && "$G" --headless --path "$C" --import; fi
SONG="$R/songs/rebalance_2.mp3" LEVEL="$3" "$G" --path "$C" --write-movie "$L/day$1.avi" --fixed-fps 60 --disable-vsync --resolution 1080x960 -s "$R/tools/video/film/film_day.gd" > "$L/day$1.log" 2>&1
"$L/ff" -loglevel error -y -i "$L/day$1.avi" -c:v h264_videotoolbox -b:v 20M -pix_fmt yuv420p -color_range tv -c:a aac "$L/story/day$1.mp4" && rm "$L/day$1.avi"
printf '{"song_at": %s}' "$(sed -n 's/^song at //p' "$L/day$1.log")" > "$L/story/day$1.json"
