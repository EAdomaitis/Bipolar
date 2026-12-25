# Making vertical videos of the game

- `sh tools/video/new_songs.sh` finds new songs in the music folder and cuts a batch of six videos to each. It never posts anything.
- `sh tools/video/film/film_level.sh ember_blast 0` films a bot playing a level, upright and close up.
- `batch.py plan` and `batch.py render all 2` plan and render the big batch.

**How a video is made.** `film_level.gd` writes a list of moments (launches, hits, deaths, boss blows) beside each film. `beats.py` finds the
song's beat. `gen.py` picks moments that show one mechanic, `tl.py` puts every cut and hit on a beat, and `mk.py` adds the captions and the last card.
What the videos say is in `library.py` and `words.py`. Everything there must be true of the game.

**Where the big files are.** Films, songs, fonts and the video program are in `builds/video_library/`, which Git ignores. `settings.json` there names
the song folder, the output folder and the private words to warn about. Songs never go into Git.

**Style, set by SpankyMcCracken on 2026-12-24.** Every short opens with why he made the game, shows one mechanic, then says where to play. Words use the
trailer's pixel letters (read from `scripts/ui/pixel_letters.gd`). The picture never zooms or flashes to the beat. `story.py` makes these:
`python3 tools/video/story.py <out folder> [name ...]`. Its opening clips are private and stay in `builds/video_library/story/`.
`batch.py` still plans the older style without the story opening.

`journey.py` makes the three-day progress video, and `bosses.py` the shorts about the redrawn bosses and charged shots:
`python3 tools/video/bosses.py <out folder> [name ...]`. Both need films in `builds/video_library/rec_now/`, named `<level>_<song>`.
