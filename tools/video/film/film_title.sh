#!/bin/sh
# film_title.sh <song file in the filming copy's songs/> <name>: films the animated title moving to that song, whole and on black, into builds/video_library/title.
R="$(cd "$(dirname "$0")/../../.." && pwd)"; L="$R/builds/video_library"; mkdir -p "$L/title"
for bare in "" 1; do
	o="$L/title/$2${bare:+_bare}"
	SONG="res://songs/$1" BARE=$bare /Applications/Godot.app/Contents/MacOS/Godot --path "$L/game" --write-movie "$o.avi" --fixed-fps 60 --disable-vsync --resolution 1080x1920 -s "$R/tools/video/film/film_title.gd" || exit 1
	"$L/ff" -loglevel error -y -i "$o.avi" -c:v h264_videotoolbox -b:v 24M -pix_fmt yuv420p -color_range tv -c:a aac -b:a 192k "$o.mp4" && rm "$o.avi"
done
rm -rf "$HOME/Library/Application Support/Godot/app_userdata/Bipolar/test_film_title_"*
