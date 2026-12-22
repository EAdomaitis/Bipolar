# Open issues

Contradictions and gaps found in the v0.1 specs and art on 2026-12-21.
"Suggested" entries are proposals, not decisions. Move an item to Resolved once
SpankyMcCracken decides, and update the matching design doc in Drive.

## Design rules

### D1. Five-rebound chain needs a rule for spending temperature
MOVEMENT_AND_COMBAT asks for at least five rebounds without landing, and says each
rebound shifts temperature one unit. Only states 2-4 are playable, so from Purple
two same-element rebounds in a row are fatal unless Kelvin spends a unit between
them (for example with an elemental air dash). The spec does not say which is meant.
Suggested: build the test course with alternating elements first, then a harder
same-element version that requires an air dash between rebounds.
Needed before: rebound.

### D2. "First milestone" has different scopes
CLAUDE.md starts with purple movement only. GAME_DESIGN's first milestone also
includes temperature, attacks, rebound and all three dashes.
Suggested: call them milestone 1A (purple movement) and 1B (everything else).
Needed before: planning past the movement room.

### D3. Holding dash in Purple is undefined
The spec says hold means sustained *elemental* movement; Purple has no element cost.
Suggested: hold behaves the same as tap.
Needed before: dash (the suggestion is the working assumption).

### D4. Jumping during a held elemental dash is undefined
The skate, jump, absorb, skate test depends on whether a jump ends the held dash,
pauses its 2-second timer, or lets it continue.
Needed before: ice and fire dashes.

### D5. Holding dash and attack together is undefined
Two held elemental moves could each charge temperature.
Suggested: one sustained elemental move at a time.
Needed before: elemental attacks.

### D6. Already listed as open in GAME_DESIGN
Damage direction and knockback, environmental heat and cold, invulnerability time,
pits and wrong-form water or lava, pickups near an extreme.
Needed before: hazards and enemies.

## Naming

### N1. Purple form has two names
"Speed Form" in the docs and Thermal Nexus screen; "Balance Form" on the character
sheet and Forgotten Forest Speed screen. The HUD needs one label.

### N2. Forest level has two names
"Luminous Wilds" in the docs; "Forgotten Forest" in the concept screen filenames.

## Art

### A1. Concept screens show outdated meters
Thermal Nexus screens use the old dots; Forgotten Forest screens use a continuous
bar. Neither matches Kelvin_Thermal_Meter_Master_v01.png. Do not copy HUD from them.

### A2. Meter master needs cleanup before import
About 11% of its pixels are a nearly invisible haze reaching the image edges, so
automatic trimming will not work. The end nodes also read as strong ice and fire
rather than clearly lethal, which ART_AND_ANIMATION asks for.

### A3. Kelvin's size varies between concept screens
Do not take sprite scale from them. Choose one size from the movement prototype.

### A4. Logo is stored twice
01_Art/Logo/SpankyMcBoodle.png and 05_Brand/SpankyMcBoodle_Mascot_Logo_v01.png are
identical files. Suggested: keep the 05_Brand copy.

## Setup

- S1. No private Git remote yet, so the repository exists only on this Mac.
- S2. MinkyBoodle's track is not in 02_Audio/MinkySongs. Needed before: music video.
- S3. Git LFS is not installed. Needed before: committing large art or audio.
- S4. Godot export templates are not installed. Needed before: shareable builds.

## Resolved

- 2026-12-21: Engine pinned to Godot 4.8 stable; design docs updated.
