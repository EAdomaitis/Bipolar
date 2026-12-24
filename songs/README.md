# Songs
The game's songs go here. They are not in Git, because the music has its own rights. The originals are in
Drive, in `02_Audio`. The game works without them and plays its own demo beat.

To add a song: put the MP3, OGG or WAV here, then add it to `data/music.json` with its beat:
- `bpm`: beats per minute. For songs over 170, use half.
- `first_beat`: when the first beat lands, in seconds
- `accents`: how strong each beat of the bar is, from 0 to 1

Without a `bpm` the game listens for the beat, which is less exact. A new artist needs an entry there too:
- `name`: exactly how they want to be credited
- `kind`: `person` for a real artist, or `ai` for music made with an AI tool (then add `made_with`)
- `about`: one short line
- `tip`: their own tip page, starting with https://. Leave it empty until there is one.
- `wants_tips`: true shows a tip button, or "coming soon" while `tip` is empty

Only add music its artist has agreed to.
