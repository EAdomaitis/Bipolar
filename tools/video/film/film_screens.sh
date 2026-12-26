#!/bin/sh
# film_screens.sh <map|build|paste> [beat in seconds]: films film_screens.gd's scene, 1920x1080, into builds/video_library/trailer.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; o="$L/trailer/screen_$1"; mkdir -p "$L/trailer"
SCENE=$1 BEAT=${2:-0.535640} LEVEL_FILE="${LEVEL_FILE:-$R/tools/video/film/dragon_bridge.json}" sh "$R/tools/video/film/quiet.sh" --path "$L/${GAME:-tr}" --write-movie "$o.avi" --fixed-fps 60 --disable-vsync --resolution 1920x1080 -s "$R/tools/video/film/film_screens.gd" > "$o.log" 2>&1
grep -E "ERROR|^AT" "$o.log" | sort | uniq -c | head -12; "$L/ff" -loglevel error -y -i "$o.avi" -c:v h264_videotoolbox -b:v 40M -pix_fmt yuv420p -color_range tv -c:a aac -b:a 192k "$o.mp4" && rm "$o.avi"
