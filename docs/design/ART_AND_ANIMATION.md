# Bipolar — Art & Animation Pipeline
Version 0.1 | 2026-12-21

## Studio brand
Use SpankyLabs for studio splash screens and shared creative identity; Bipolar remains the game title. Keep the original PawPaw/PseudoGod mascot separate from gameplay assets. See BRAND.md.

## Visual identity
Original high-detail retro side-scroller pixel art, charcoal armor and elemental hair/scarf/gauntlets/boots. Same silhouette, collision footprint and scale in all three states. Bioluminescent cyan/violet plants, crystal blooms, layered parallax backgrounds, appropriate colored trails. Original characters/enemies/levels only. Concept screens are visual targets, not baked playable art.

## HUD (single source of truth)
**Since 2026-12-25:** the bar is a glass tube of moving ice, violet energy or fire between the master picture's two crystals, and Kelvin's face in his state's colors is the marker. It is drawn in `scripts/ui/temperature_meter.gd`. A new shooting picture for Kelvin also needs its palm point in `KelvinSprites.PALMS`.

The old five dots on a line are replaced by a visually designed, horizontal thermometer-like track with five spaced checkpoints. Ice crystal/frost effects at left endpoint and flame effects at right endpoint, purple center. Outer endpoints visually indicate lethal extremes. Active node gets a bright ring or marker. Unframed Kelvin portrait, matching preferred Fire screen; name and current state label (ICE STATE, FLOW STATE or FIRE STATE). Use one reusable transparent master meter PNG across every scene. Portraits, dynamic labels, active marker and effects are independently layered. Do not ask AI to redraw the full HUD for every screenshot. 5 and future 7 checkpoints are separate master artwork layouts rather than arbitrarily stretching current art. UI art in 01_Art/UI.

## Asset convention (proposed)
For the first animation tests, choose one logical sprite resolution after viewing a small pilot. Proposed initial cell: 96x96 or 128x128 logical px (not total enlarged dimensions), transparent BG, consistent baseline/foot anchor and pivot center, same silhouette extents at idle and same scale for Ice/Purple/Fire. Anchor at feet; allow generous padding for scarf, hair or poses without injecting arbitrary offsets. Use nearest-neighbor scaling for pixel art. Capture one approved side-facing neutral base pose, not a crowded concept screenshot.
- Package: PNG spritesheet or individual transparent PNG frames, frame count, fps, cell width/height, pivot, frame order and loop flag.
- A 4x4 grid can be useful for generating pose ideas, but use animation-specific strips or separate frames for import so frames are sequential and have explicit timing.
- Each frame must be manually inspected for height drift, weapon/limb continuity, pixel density, silhouette, baseline, accidental duplicates and clipping. Remove baked backgrounds.
- Name: kelvin_<state>_<action>_<version>.png. New purple files use "flow". Approved files that already say "balance" keep their names. Store approved canonical masters separately from experiments.
- Use a single master sprite set across levels. Recolor or overlay FX where possible, rather than regenerating independent character art per level.

## Pilot sheets (start with Flow State / purple)
| Clip | Frames (draft) | Loop |
|---|---:|---|
| Idle | 4 | yes |
| Run | 8 | yes |
| Jump up / apex / fall | 1–2 each pose | no or fall hold |
| Landing | 2–3 | no |
| Dash | 4–6 | no |
| Wall slide / wall kick | 2–4 each | optional |
| Standard blast | 4 | no |
| Charge / charged blast | 4–6 | charge loop |
| Rebound windup / launch | 4–6 | no |
Only generate the first two or three clips before evaluating the scale and fit, then iterate. Ice and Fire versions of the run, idle and rebound sheets are recolored from the approved purple ones by tools/build_states.py. Changing state sweeps the new colors up from boots to hair, with an ice, fire or violet burst. Keep big elemental trails and effects separate.

## Environment assets
- Tilesets: solid ground, corners/ledges, walls, one-way floating platforms.
- Separate backgrounds: distant scenery, midground, foreground particles and plants.
- Interactive assets: crystals, barriers (intact/burning/destroyed), water and lava overlays, pickups, checkpoints.
- Walls are never cut straight. scripts/level/stone_shape.gd gives every block worn stones, rounded corners and a hanging underside, and
  each world has its own round stones for corners, sides and undersides (wall_edges_v01.png, cut by tools/build_edges.py). Tops stay flat, and collisions do not change.
- The Equinox moves more than the other worlds (scripts/level/equinox_backdrop.gd): the moon's halves, the crack of light, snow and embers, loose stones, and scales that tip with Kelvin's temperature. Its fire is dim and its crystal fades out high up, so neither passes for something he can use. A world with a `_stone_glow` picture also gets light in its stone that follows the music (scripts/level/stone_light.gd). A stone sheet 328 tall has plain pieces too, laid between the busy ones.
- Decorations and crystals are background: faded, behind the ground's edge and never brighter than drawn. Bright means
  usable or dangerous.
- Fire is ragged, always-moving flame with no hard edges. Ice is snowflakes in twelve different designs. Both are made by tools/build_effects.py.
- Light is added by the game, not painted into the art: reflections and glow in scripts/level/scene_polish.gd, mist in scripts/effects/air.gdshader. Each world sets its own `shine`, `ripple` and `mist` in scripts/level/scenery_theme.gd. Marble and ice reflect most, Ember stone least. The top edge of the ground is never blurred, so the place to stand stays sharp.
- Anything new that glows must ask `WorldPulse.light_at(x)` or `pulse_at(x)` (scripts/music/world_pulse.gd), and never react to the raw music. That keeps the world one system. Things Kelvin can wake go in WakeField (scripts/level/wake_field.gd).
- **The beat comes from each song's BPM** (beats per minute), kept with its first beat and accents in `data/music.json` and read by `BeatClock` (scripts/music/beat_clock.gd). It follows the song's real position, so it stays right after a pause or a jump. A beat must never come more than three times a second: use half the BPM for very fast songs.
- `SongEar` (scripts/music/song_ear.gd) listens to the song. It sets how strong the steady light is, and finds the beat for a song with no BPM. Everything is relative to the song, so never add fixed loudness limits.
- On each beat, light jumps off the ground at Kelvin and rolls outward, crossing the screen well inside one beat so everything reads as one hit. Between beats it is nearly dark. Crystals stretch and flash, plants dip, the title's letters hop and the map's surf and signs light up. Floating lights twinkle between beats. There are **no light rays**. Light on an edge is always rounded off at both ends and fades softly upward, never a box. Keep whole-screen changes small (measured with Kelvin standing still, now under 4%) for people sensitive to flashing.
- The world map is drawn by scripts/ui/map_screen.gd over a sea and coast shader (scripts/effects/map.gdshader). Each world has one landmark, from map_landmarks_v01.png. Worlds that are not open yet are darker, under mist. In `data/worlds.json`, `&` places a landmark.
- A frozen drone uses drone_frozen_v01.png: frost, ice, glint, cracks, burst. Kelvin stands on the flat snowy top, so the solid step and the picture must stay at the same height.
- **Cracks and breaking.** `tools/build_breaks.py` makes them from kelvin_ice_death_v01.png and kelvin_shatter_v01.png in art/source. The cracks are masks that match every frame of every Kelvin sheet, so a new or changed sheet needs it run again. A break always goes strike, spread, a held breath, burst, and pieces that land; the pieces are parts of him and start where they belong. `Fragments` throws them.
- The first drone is design D from drone_designs_v01.png (decided 2026-12-23).
- Doors and switches: yellow belongs to switches, red to enemies, and a door always shows what is left. Drawn by code in scripts/pieces/gate_art.gd.
- **Never like decoration:** anything that helps, hurts or holds Kelvin has to move, glow or stand out clearly from the background, and show it when it acts on him.
- Fast things: draw them at `shown_at()` (scripts/effects/smooth.gd), never at the position the rules use, or they look doubled on a 120 Hz screen. A trail never overlaps Kelvin.
- Mirrors: the back is the world's own stone and only the slanted face is polished. Pieces do not float: hang them from a pillar, or stand them on a ledge or the floor.
- Checkpoints: one build for every world, with its own colors and bar ends (LOOKS in scripts/level/checkpoint_spinners.gd).
- Rebounds: gold always means "you can rebound off this" (outline, circling sparks, trail, arrowheads in reach). Never use gold like that on anything else. Code: scripts/rebound/rebound_glow.gd.
- Enemies: reusable drone base with ice/fire cores and projectile variants; idle/motion, shoot, absorb/rebound, defeat.
- Each enemy lists its sheets in `pictures()`. A level loads only those, because all of them together use over 200 MB.
- A regular enemy has about eight drawings in one 1536 x 1024 sheet (four by two): idle, moving, wind-up, attack, recovery and hurt. `eight()` in tools/build_enemies.py cuts it, `look()` picks the drawing, and `is_hurt()` says when to show the hurt one. Drawing never changes a rule. Film one doing everything with tools/video/film/film_foes.gd (`KIND=crab`).
- FX: emissive maps, flame jets, ice track, purple afterimages, projectile glow, transformations and impact effects. Prefer separate alpha and/or grayscale masks for programmable glow.

## From concept animation to playable assets
1. Generate or hand-refine a canonical side-profile Purple Kelvin reference and idle/run/jump strip. Approve before generating dozens of poses.
2. Use ComfyUI image-to-video to explore motion and timing, constrain camera/scale, and extract candidate frames if useful. I2V outputs often distort the silhouette or introduce baked background; do not treat raw video frames as production sprites automatically.
3. Normalize each frame to exact cell alignment, consistent pivot and alpha; trim only if sprite metadata preserves origin. Test loop at intended game speed.
4. Import pilot frames into engine AnimatedSprite2D / equivalent; test while visualizing plain collision shape.
5. Once movement is good, create clean tiling environment, enemies and separate visual effects; use reusable HUD overlay.
6. Render music video from composited scene layers or deterministic engine gameplay; synchronize glow, particles, transitions and environment pulses to MinkyBoodle's music in TouchDesigner. Avoid changing actual physics or collision geometry on beat until specifically designed.

## Software roles
ChatGPT: design, concept visuals, reference sheets and asset planning. ComfyUI: candidate animation loops and visual exploration, with manual cleanup/validation. Godot: game runtime, animation state, tilemaps, collisions, UI. Claude Code: implementation, scripts, tests and iteration in the local Git project. TouchDesigner: music-reactive visual effects, real-time compositing and cinematic layer exports.
