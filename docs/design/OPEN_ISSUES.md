# Open issues

Contradictions and gaps found in the v0.1 specs and art on 2026-12-21.
"Suggested" entries are proposals, not decisions. Move an item to Resolved once
SpankyMcCracken decides, log it in DECISIONS.md and update the matching doc.

## Design rules

### D6. Already listed as open in GAME_DESIGN
Environmental heat and cold, lava, pickups near an extreme. Damage, knockback and safe time have a first version
in room 4 to judge by feel. Water and falling are settled for now: back to the last checkpoint.
Needed before: hazards and enemies.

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

### N4. Drone enemy choice
SpankyMcCracken chose the moth (B) for the Luminous Wilds and wants flying enemies to carry the rebound.
Still open: whether the drone (item 7) is also wanted, or the moth replaces it as the first enemy.

## Going public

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
rather than clearly deadly, which ART_AND_ANIMATION asks for. The bar itself is now in the game (press C).

### A3. Kelvin's size varies between concept screens
Do not take sprite scale from them. Choose one size from the movement prototype.

### A4. Logo is stored twice
01_Art/Logo/SpankyMcBoodle.png and 05_Brand/SpankyMcBoodle_Mascot_Logo_v01.png are
identical files. Suggested: keep the 05_Brand copy.

### A5. Decorations must not look like hazards or targets
Ember Sanctum has harmless braziers and Frost Citadel has harmless icicles. Real fire and spikes must
look clearly different, for example with a bright outline and motion.
Needed before: hazards.

## Setup

- S3. Git LFS is not installed. Needed before: committing large art or audio.
- S4. Godot export templates are not installed. Needed before: shareable builds.

## Resolved

- 2026-12-22: S2, MinkyBoodle's track is in 02_Audio/MinkySongs.
- 2026-12-21: D1 rebound chains, D2 milestone scope, D3 holding dash in Balance, D5 holding dash and attack
  together, N1 purple form name, N2 forest level name, and the engine version. See
  DECISIONS.md.
