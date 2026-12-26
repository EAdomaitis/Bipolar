#!/bin/sh
# film_card.sh <open|end> <frames> [beat in seconds]: films the fire and ice picture coming to life, 1920x1080, into builds/video_library/trailer. No sound.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; o="$L/trailer/card_$1"; mkdir -p "$L/trailer"
MODE=$1 FRAMES=$2 BEAT=${3:-0.535640} sh "$R/tools/video/film/quiet.sh" --path "$L/${GAME:-tr}" --write-movie "$o.avi" --fixed-fps 60 --disable-vsync --resolution 1920x1080 -s "$R/tools/video/film/film_card.gd" > "$o.log" 2>&1
grep -E "ERROR" "$o.log" | sort | uniq -c | head; "$L/ff" -loglevel error -y -i "$o.avi" -c:v h264_videotoolbox -b:v 40M -pix_fmt yuv420p -color_range tv -an "$o.mp4" && rm "$o.avi"
