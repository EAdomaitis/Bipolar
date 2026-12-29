#!/bin/sh
# film_lesson.sh <spec.json> <out without ending> [width]x[height]: films film_lesson.gd's scene, without sound from the speakers.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; o="$2"
SPEC="$1" OUT="$o.json" sh "$R/tools/video/film/quiet.sh" --path "$L/les" --write-movie "$o.avi" --fixed-fps 60 --disable-vsync --resolution "${3:-1080x1920}" -s "res://tools/video/film/film_lesson.gd" > "$o.log" 2>&1 || { tail -20 "$o.log"; exit 1; }
"$L/ff" -loglevel error -y -i "$o.avi" -c:v h264_videotoolbox -b:v 30M -pix_fmt yuv420p -color_range tv -c:a aac -b:a 192k "$o.mp4" && rm "$o.avi"
grep -E "ERROR|Error" "$o.log" | grep -v "resources still" | sort | uniq -c | head -5
