# Open issues

Contradictions and gaps found in the v0.1 specs and art on 2026-12-21.
"Suggested" entries are proposals, not decisions. Move an item to Resolved once
SpankyMcCracken decides, log it in DECISIONS.md and update the matching doc.

## Design rules

### D4. Jumping during a held elemental dash is undefined
The skate, jump, absorb, skate test depends on whether a jump ends the held dash,
pauses its 2-second timer, or lets it continue.
Needed before: ice and fire dashes.

### D6. Already listed as open in GAME_DESIGN
Damage direction and knockback, environmental heat and cold, invulnerability time,
pits and wrong-form water or lava, pickups near an extreme.
Needed before: hazards and enemies.

## Naming

### N3. "Rebound" needs a clearer name
The move grabs a target, absorbs its element and launches Kelvin in a chosen direction.
Suggested: Thermal Sling, or "sling" for short. Docs keep saying rebound until
SpankyMcCracken chooses.

## Going public

### L1. No license chosen
Without one, people can view the code but have no clear right to reuse it.
Suggested: MIT for code and CC BY 4.0 for art and docs. MinkyBoodle chooses separate
terms for the music. AI-generated work may have limited copyright protection, so a
license on it may not be fully enforceable.
Needed before: making the repository public.

### L2. Commit history contains personal details
Existing commits carry SpankyMcCracken's real name and email address.
Suggested: switch to the creator alias and a private GitHub email address, and rewrite
the existing commits.
Needed before: the first upload to GitHub.

## Art

### A1. Concept screens show outdated meters
Thermal Nexus screens use the old dots; Luminous Wilds screens use a continuous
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

- 2026-12-21: D1 rebound chains, D2 milestone scope, D3 holding dash in Balance, D5 holding dash and attack
  together, N1 purple form name, N2 forest level name, and the engine version. See
  DECISIONS.md.
