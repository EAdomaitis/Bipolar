# Bipolar art requests for ChatGPT
Updated: 2026-12-21

This is the only list of art to make right now. ART_AND_ANIMATION.md describes the
long-term direction; if the two differ on what to make next, follow this file.

## Rules for ChatGPT
1. Make only the request SpankyMcCracken names, and only if its status is READY.
2. Make one image per reply, then stop and wait. Do not add variations, extra poses,
   alternate outfits or bonus assets.
3. If a request is unclear or a reference image is missing, ask before generating.
4. When fixing an image, change only what was asked and keep everything else the same.

## Status

| ID | Asset | Frames | Status |
|---|---|---:|---|
| K1 | Kelvin base pose | 1 | DRAFT v01 DONE: Claude recommends it, SpankyMcCracken to approve |
| K2 | Idle | 4 | WAITING: K1 approved |
| K3 | Run | 8 | WAITING: K1 approved |
| K4 | Jump, fall and land | 5 | WAITING: K3 approved and movement room tested |
| K5 | Dash | 4 | WAITING: K3 approved and movement room tested |
| K6 | Wall slide and wall kick | 4 | WAITING: K3 approved and movement room tested |

These six images cover all of Kelvin's movement in his Balance (purple) form. Claude checks each
draft, and SpankyMcCracken approves it and updates the status.

## Style for every Kelvin image
- **Look:** 2D pixel art for a retro side-scroller, matching the small in-game Kelvin
  in Thermal_Nexus_Balance.png.
- **Detail:** draw him as a sprite about 48 pixels tall, enlarged with hard square
  pixels. Use large, clear shapes. No smooth gradients, blur or painted texture.
- **Design:** spiky white-violet hair, long pale lavender scarf, charcoal outfit,
  and violet crystal gauntlets and boots. Simplify the character sheet: a few large
  crystal shapes, not many small shards.
- **View:** exact side view, facing right. The game mirrors him to face left.
- **Hands:** empty. He carries no weapon.
- **Background:** one flat, solid green, #00FF00, filling the whole image. No green
  on Kelvin.
- **Leave out:** scenery, ground, shadows, glow, speed trails, particles, text,
  labels, borders and grid lines. The game adds effects separately.

## Extra rules for animation sheets
- Use the approved K1 image as the reference for his design, proportions and size.
- Match K1's level of detail: large, even, square pixels and the same dark outline.
- Space the frames evenly, in order from left to right, then top to bottom.
- Show his whole body in every frame, including scarf and hair, with clear green
  space around it. Frames must not touch or overlap.
- Keep his size, outfit and colors the same in every frame.
- He animates in place. In grounded frames, his standing foot stays at the same height
  within each row.

## Requests

### K1. Base pose
Attach: Kelvin_balance_character_reference.png and Thermal_Nexus_Balance.png.
One full-body figure, standing relaxed but ready: feet slightly apart and flat, arms
loose at his sides, scarf hanging behind him with a slight lift.
Image: portrait, with Kelvin filling about 80% of the height.
File: kelvin_balance_base_v01.png

### K2. Idle
Attach: the approved K1 image.
Four frames in one row, forming a loop: neutral, breathing in, fullest breath,
breathing out. Feet do not move. Only the chest, shoulders and scarf move, slightly.
Image: landscape.
File: kelvin_balance_idle_v01.png

### K3. Run
Attach: the approved K1 image.
Eight frames in two rows of four, forming one fast, forward-leaning run loop:
1. Right foot lands in front
2. Weight drops onto right leg
3. Left leg passes under the body
4. Pushes off right foot, body at its highest
5. Left foot lands in front
6. Weight drops onto left leg
7. Right leg passes under the body
8. Pushes off left foot, body at its highest

Arms swing opposite the legs. The scarf streams behind him.
Image: landscape.
File: kelvin_balance_run_v01.png

### K4. Jump, fall and land
Attach: the approved K1 and K3 images.
Five frames in one row: rising, top of jump, falling, landing crouch, recovering to
standing.
Image: landscape.
File: kelvin_balance_air_v01.png

### K5. Dash
Attach: the approved K1 and K3 images.
Four frames in one row: launch, full-stretch low dash, holding the dash, braking.
Image: landscape.
File: kelvin_balance_dash_v01.png

### K6. Wall slide and wall kick
Attach: the approved K1 and K4 images.
Four frames in one row. Do not draw the wall.
- Frames 1-2: sliding down a wall on his right, facing it, one hand and foot against it.
- Frames 3-4: kicking off a wall behind him on his left, leaping to the right.

Image: landscape.
File: kelvin_balance_wall_v01.png

## Saving files
- Put every serious candidate in 01_Art/Sprites/Drafts. Use v02, v03 and so on for new
  attempts; never overwrite an old version.
- Download the original PNG. Do not use a screenshot, crop it or resize it.
- Approved images go in 01_Art/Sprites/Approved.
- If three attempts at a request fail for the same reason, stop and bring them to
  Claude so the method can change.

## Do not make yet
These are planned, but making them now risks throwing them away.

| Later asset | What it is waiting for |
|---|---|
| Purple blast, charged blast and rebound poses | Those moves working in the game |
| Ice and Fire Kelvin | Approved purple set; recoloring it comes first |
| Ice and Fire special moves | Those moves working in the game |
| Thermal Nexus ground, walls and platforms | Final tile size and room layout |
| Thermal Nexus background layers | Final camera size |
| Crystals, burnable barrier, water, lava and pickups | Their gameplay rules |
| Drone enemy and projectiles | Rebound working in the game |
| Portraits and temperature marker | HUD layout |
| Art for the other four levels | Thermal Nexus finished |

Never needed from ChatGPT: left-facing sprites, dash afterimages, screen glow, or a new
temperature meter. The game handles the first three, and the meter already exists.
