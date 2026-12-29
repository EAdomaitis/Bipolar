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

`ads.py` makes the sample shorts for puzzle, speed and boss players: `python3 tools/video/ads.py <out folder> [puzzle|speed|combat]` (`KEEP=1` skips
stacking the films again). Its films come from `film/film_ad.sh`, which has its own cameras, can replay a recorded run, and never goes online or
touches the player's files. It films in `builds/video_library/mkt`, a copy of the game with `upright_camera.patch` applied except for `movement_room.gd`,
and `Z` in `scenery_backdrop.gd` read from `SKY`. The commands used are at the end of `ads.py`.

`formula.py` makes shorts on SpankyMcCracken's formula (hook, problem, story, conclusion), with his recorded run stacked over the bot's: `python3 tools/video/formula.py
<out folder> [name ...]` (`KEEP=1` keeps the stacked pictures). The guide is SHORTS_FORMULA.md, beside the shorts in Drive. The film commands are at the end of the file.

`trailer.py` cuts the wide trailer (1920x1080): `python3 tools/video/trailer.py <out.mp4>` (`KEEP=1` keeps the race and typing scenes from last time). The
list at the top holds every shot, the moment in it that lands on a beat, and the words. Its opening and end come from `film/film_card.sh`, which brings
the fire and ice picture to life using `tools/share_picture.gd` without changing it. The map, level builder and Build menu come from
`film/film_screens.sh`. The commands for the other films are at the end of `trailer.py`.

Every filming script starts Godot through `film/quiet.sh`, a private copy that never takes the keyboard and stays behind other windows. Use it for any
Godot that opens a window: `sh tools/video/film/quiet.sh <Godot's arguments>`. A covered window stops drawing, so a script must force each frame, as `film_ad.gd` does.

## The How to Play shorts
`lesson_specs.py` holds every film: a room or a level, and the buttons pressed on each step. `lessons.py <out folder> [01 02 ...]` films what is
needed and puts the shorts together. `KEEP=1` uses the films already made, and `NO_PRIZE=1` leaves the date off for after a contest.
`film/make_lesson_copy.sh` first makes the upright copy of the game they are filmed in: run it again after a change to the game.
`lesson_specs.py dry [name ...]` plays them without a picture and prints what happens on which step, for finding the right moment.
The lessons are filmed with the game's song turned off, and `lessons.py` adds Rebalance 2, so only one song ever plays.
`lessons.py vs <level ...>` puts his best run above ClaudeBot 2.0's.
