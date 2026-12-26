#!/bin/sh
# film_ad.sh <out name> <width>x<height>: films film_ad.gd's scene into builds/video_library/ads. Settings are in the environment, see film_ad.gd.
# It uses its own copy of the game, builds/video_library/mkt, or the one named in GAME. FOLDER is where in the library films go, normally ads.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; D="$L/${FOLDER:-ads}"; o="$D/$1"
mkdir -p "$D"; OUT="$o.json" sh "$R/tools/video/film/quiet.sh" --path "$L/${GAME:-mkt}" --write-movie "$o.avi" --fixed-fps 60 --disable-vsync --resolution "$2" -s "$R/tools/video/film/film_ad.gd" > "$o.log" 2>&1 || { tail -20 "$o.log"; exit 1; }
"$L/ff" -loglevel error -y -i "$o.avi" -c:v h264_videotoolbox -b:v 30M -pix_fmt yuv420p -color_range tv -c:a aac -b:a 192k "$o.mp4" && rm "$o.avi"
grep -E "ERROR|gave up" "$o.log" | sort | uniq -c | head -5
# A film must not stand still: this prints any stretch of half a second or more without a change.
"$L/ff" -hide_banner -i "$o.mp4" -vf "scale=480:-1,freezedetect=n=0.0003:d=0.5" -an -f null - 2>&1 | grep -E "freeze_(start|duration)" | sed "s|.*lavfi.|$1 |"
