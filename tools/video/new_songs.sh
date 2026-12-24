#!/bin/sh
# Turns every new song in the music folder into its own batch of videos. Add --list to only see what is new.
cd "$(dirname "$0")" || exit 1
exec python3 new_songs.py "$@"
