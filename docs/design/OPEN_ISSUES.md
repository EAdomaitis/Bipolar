# Open issues

Contradictions and gaps found in the v0.1 specs and art on 2026-12-21.
"Suggested" entries are proposals, not decisions. Move an item to Resolved once
SpankyMcCracken decides, log it in DECISIONS.md and update the matching doc.

## Design rules

### D6. Hazards still open
Pickups near an extreme. Lava has a first version: it ends the try at once. Hot and cold rooms, damage and knockback have a first version to judge by feel. Water and
falling are settled for now: back to the last checkpoint.
Needed before: pickups.

### D7. Thermal Overdrive no longer fits
The idea was to chain three temperature steps with one long elemental dash. Held dashes now stop at
Flow State, so that can no longer happen. Suggested: earn Overdrive by reaching Flow several times in a row
without letting go of dash.
Needed before: the seven-step meter.

## Naming

### N3. "Rebound" needs a clearer name
The move grabs a target, absorbs its element and launches Kelvin in a chosen direction.
Suggested: Thermal Sling, or "sling" for short. Docs keep saying rebound until
SpankyMcCracken chooses.

## Level editor

### E1. Where shared levels live
Levels are shared as text codes, by chat or comments. Suggested: later, a page on spankylabs.com where people post codes and
SpankyMcCracken records attempts. It would need someone to check what gets posted.
Needed before: inviting the public to send levels.

## Going public

### L4. Tip jar link
About the Creator and the music page say "coming soon". The link goes in `data/music.json`. It needs a page, and MinkyBoodle's OK on how tips are shared.
Needed before: a public build.

### L5. Rights to the Flow songs
They were made with Suno, which says songs from its free plan are for non-commercial use only. Were they made
while on a paid plan?
Needed before: a public build.

### L3. Confirm the art and music terms
LICENSE-ASSETS.md is a starting point. SpankyMcCracken and MinkyBoodle should both agree to
it. AI-generated work may have limited copyright protection, so a license on it may not be
fully enforceable.
Needed before: making the repository public.

## Art

### A1. Concept screens show outdated meters
Thermal Nexus screens use the old dots; Luminous Wilds screens use a continuous
bar. Neither matches Kelvin_Thermal_Meter_Master_v01.png. Do not copy HUD from them.

### A2. Meter ends do not look lethal
The end nodes also read as strong ice and fire
rather than clearly deadly, which ART_AND_ANIMATION asks for. The bar itself is now in the game (press V in the arena).

### A3. Kelvin's size varies between concept screens
Do not take sprite scale from them. Choose one size from the movement prototype.

### A4. The logo needs the new studio name
The studio is now SpankyLabs, but the mascot picture has the old name drawn in it. It needs a new version.
The old one is also stored twice: 01_Art/Logo/SpankyMcBoodle.png and 05_Brand/SpankyMcBoodle_Mascot_Logo_v01.png are
identical files. Suggested: keep the 05_Brand copy as a reference.

### A5. Decorations must not look like hazards or targets
Ember Sanctum has harmless braziers and Frost Citadel has harmless icicles. Real fire and spikes must
look clearly different, for example with a bright outline and motion. Decorations and crystals now fade into the
background (2026-12-23), so hazards can be the bright ones.
Needed before: hazards.

## Setup

- S3. Git LFS is not installed. Needed before: committing large art or audio.
- S4. Godot export templates are not installed. Needed before: shareable builds.

## Resolved

- 2026-12-23: N4, drone D is the attacking enemy and moths are only for rebounds. Part of D6, hot and cold rooms.
- 2026-12-22: S2, MinkyBoodle's track is in 02_Audio/MinkySongs.
- 2026-12-21: D1 rebound chains, D2 milestone scope, D3 holding dash in Balance, D5 holding dash and attack
  together, N1 purple form name, N2 forest level name, and the engine version. See
  DECISIONS.md.
