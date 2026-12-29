# Open issues

Questions still open at version 1.0 (2026-12-28).
"Suggested" entries are proposals, not decisions. Move an item to Resolved once
SpankyMcCracken decides, log it in DECISIONS.md and update the matching doc.

## Before calling it 1.0 for good

### R1. Settings > Open everything
It opens every world at once. It was made for testing, and the plan was to remove or hide it before release. Players can use it
today. Suggested: keep it, but only show it after the game is beaten.

### R2. Times held back need a look
The checker for fake times is on since 2026-12-28. Times that look impossible wait on the website's admin page, unseen by
other players, until someone lets them in or keeps them off. A very careful fake could still pass. After any level changes
or is added, run `tools/leaderboard_facts.gd` and run its file on the database, or that level's times are not checked properly.

### R3. How far shots fly depends on the player's screen
Shots end 80 units past the edge of the screen (`combat.view` in `movement_room.gd`). In the Mirror Knight's room a wide
window lets plain shots come out of the far portal and hit him; a 16:9 one does not. That is unfair on the leaderboards.
Suggested: inside a boss room, let shots live anywhere in the room, whatever the window. Check bosses, cheese and levels after.

## Design rules

### D6. Hazards still open
What a pickup does near an extreme. Pickups are not in 1.0. Lava, hot and cold rooms, damage, water and falling are all in the game.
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

### E1. Who looks after shared levels
Shared levels and names are public as soon as they are shared. Five reports hide a level until someone looks, and the
website's admin page shows every report. Someone has to open that page now and then.

### E2. A box for AI inside the editor
Possible, but each request would cost SpankyLabs money. It needs a key kept on the server, a daily limit for each player
and a spending cap. Decide after seeing how many people use the guide page.

## Going public

### L3. Confirm the art and music terms
LICENSE-ASSETS.md is a starting point. SpankyMcCracken and MinkyBoodle should both agree to
it. AI-generated work may have limited copyright protection, so a license on it may not be
fully enforceable.
The repository became public on 2026-12-28, so this should be confirmed soon.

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

## Resolved

- 2026-12-28: S4, export templates. The web version is built with them.
- 2026-12-24: L5, rights to the Suno songs. SpankyMcCracken is on a paid Suno plan. L4, the tip jar, was dropped.
- 2026-12-23: N4, drone D is the attacking enemy and moths are only for rebounds. Part of D6, hot and cold rooms.
- 2026-12-22: S2, MinkyBoodle's track is in 02_Audio/MinkySongs.
- 2026-12-21: D1 rebound chains, D2 milestone scope, D3 holding dash in Balance, D5 holding dash and attack
  together, N1 purple form name, N2 forest level name, and the engine version. See
  DECISIONS.md.
