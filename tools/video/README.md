# Making vertical videos of the game

- `sh tools/video/new_songs.sh` finds new songs in the music folder and cuts a batch of six videos to each. It never posts anything.
- `sh tools/video/film/film_level.sh ember_blast 0` films a bot playing a level, upright and close up.
- `batch.py plan` and `batch.py render all 2` plan and render the big batch.

**How a video is made.** `film_level.gd` writes a list of moments (launches, hits, deaths, boss blows) beside each film. `beats.py` finds the
song's beat. `gen.py` picks moments that show one mechanic, `tl.py` puts every cut and hit on a beat, and `mk.py` adds the captions and the last card.
What the videos say is in `library.py` and `words.py`. Everything there must be true of the game.

**Where the big files are.** Films, songs, fonts and the video program are in `builds/video_library/`, which Git ignores. `settings.json` there names
the song folder, the output folder and the private words to warn about. Songs never go into Git.
