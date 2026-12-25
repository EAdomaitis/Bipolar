# Songs
The game's songs go here. They are not in Git, because the music has its own rights. The originals are in
Drive, in `02_Audio`. Without them the game still works, but it is silent.
The first song in the list is the one new players hear.

To add a song: put the MP3, OGG or WAV here, then add it to `data/music.json` with its beat:
- `bpm`: beats per minute. For songs over 170, use half.
- `first_beat`: when the first beat lands, in seconds
- `accents`: how strong each beat of the bar is, from 0 to 1

Without a `bpm` the game listens for the beat, which is less exact. A new artist needs an entry there too:
- `name`: exactly how they want to be credited
- `kind`: `person` for a real artist, or `ai` for music made with an AI tool (then add `made_with`)
- `about`: one short line

The music page groups songs by artist. Two more things a song can have:
- `cover_by`: the AI tool that made this version, for a cover of a person's song. The game then marks it as made with AI
- `gain`: how much louder (or quieter, below 0) to play it, in decibels, so songs match. The aim is about -16 dB

Only add music its artist has agreed to.
