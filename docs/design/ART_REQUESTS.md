# Bipolar art requests for ChatGPT
Updated: 2026-12-22

This is the only list of art to make right now. ART_AND_ANIMATION.md describes the
long-term direction; if the two differ on what to make next, follow this file.

## Rules for ChatGPT
1. Make only the request SpankyMcCracken names, and only if its status is READY.
2. Make one image per reply. Outside the overnight batch, then stop and wait. Do not add
   variations, extra poses, alternate outfits or bonus assets.
3. Open the reference images yourself from the project's Drive folder. SpankyMcCracken should
   not have to attach them. K1 is 01_Art/Sprites/Approved/kelvin_balance_base_v01.png and the
   run (K3) is 01_Art/Sprites/Drafts/kelvin_balance_run_v01.png. If you cannot see an image,
   say so instead of drawing from memory. If a request is unclear, ask before generating.
4. When fixing an image, change only what was asked and keep everything else the same.

## Status

| ID | Asset | Frames | Status |
|---|---|---:|---|
| K1 | Kelvin base pose | 1 | APPROVED: 01_Art/Sprites/Approved/kelvin_balance_base_v01.png |
| K2 | Idle | 4 | DRAFT DONE: kelvin_balance_idle_v01.png. Needs SpankyMcCracken's approval |
| K3 | Run | 8 | DRAFT DONE: kelvin_balance_run_v02.png. Needs SpankyMcCracken's approval |
| K4 | Jump, fall and land | 5 | WAITING: K3 approved and movement room tested |
| K5 | Dash | 4 | WAITING: K3 approved and movement room tested |
| K6 | Wall slide and wall kick | 4 | WAITING: K3 approved and movement room tested |

These six images cover all of Kelvin's movement in his Balance (purple) form. Claude checks each
draft, and SpankyMcCracken approves it and updates the status.

## Luminous Wilds scenery batch
**Status: complete on 2026-12-22.** Claude marked all five KEEP on the first try, and they are in the
art preview. SpankyMcCracken still approves the look. Do not make these again.

How it ran: in order, one image per reply. **Wait for Claude's KEEP in ART_REVIEWS.md before starting the next
image**, because each one must match the last. If it says REDO, remake it once as the next version.

**Goal:** make the playground look like 01_Art/Concept_Screens/Luminous_Wilds_Balance.png. Open
that image before every request and match its colors, pixel size and mood. Ignore its
characters, enemies and meter.

The game stacks these images and moves them at different speeds to create depth. So each
image holds one layer only, never a finished scene.

| ID | Layer | Background | File in 01_Art/Tilesets |
|---|---|---|---|
| W1 | Sky and far ruins | None; fill the image | wilds_sky_v01.png |
| W2 | Forest and waterfalls | Flat magenta #FF00FF | wilds_forest_v01.png |
| W3 | Mossy stone building pieces | Flat magenta #FF00FF | wilds_stone_v01.png |
| W4 | Trees and hanging branches | Flat magenta #FF00FF | wilds_trees_v01.png |
| W5 | Dark plants close to the camera | Flat magenta #FF00FF | wilds_foreground_v01.png |

**For all five:** landscape image, the same large square pixels as the concept screen, no blur,
no characters, creatures, text, labels or HUD. Do not use magenta in the art; lean pinks
toward violet. On W2-W5, magenta must be flat, with no glow or haze over it.

- **W1. Sky and far ruins.** Violet dusk sky fading to pink near the horizon, soft clouds, one
  large pale sun left of center, and hazy blue-violet ruined arches and towers along the
  bottom third. Low contrast, so Kelvin stands out in front of it.
- **W2. Forest and waterfalls.** One wide strip of dark teal treetops and cliffs with one broken
  stone aqueduct and two thin waterfalls. It fills the bottom half; everything above is
  magenta. The left and right edges must join up, so the strip can repeat. Darker and
  clearer than W1, but still quiet.
- **W3. Mossy stone building pieces.** Separate pieces with clear space around each, seen flat
  from the side with no perspective. Top row: a ground block with a mossy top and a finished
  left end, one with a plain middle, and one with a finished right end. Middle row: a square of
  plain stone wall, a square of carved stone wall, and a tall wall edge. Bottom row: a short
  thin floating ledge and a long one. Every walking surface is perfectly flat and level. Moss
  may hang down but must not rise above the surface.
- **W4. Trees and hanging branches.** Three separate pieces: one huge twisted tree trunk with
  roots, one leafy branch reaching in from the left, and one curtain of hanging vines.
- **W5. Dark plants close to the camera.** Four separate clumps of ferns and leaves in one row,
  almost black-teal with a few cyan edges, all with flat bases.

The N8 plants and N3 crystals will be reused, so do not draw them again.

## Overnight batch
**Status: complete on 2026-12-22.** All eight images were made and Claude marked each one KEEP.
Do not make these again.

Work through these in order, one image per reply, and stop after N8. When
SpankyMcCracken says "next", go to the next item without asking questions. If one goes
wrong, note it and move on.

**Claude's reviews:** before each new image, read the latest 00_Design/ART_REVIEWS.md. If a
file is marked REDO, remake it once with only the listed fixes and save it as the next
version (v02, v03). If there is no review yet, keep going; do not wait for one.

N1-N3 are meant for the game. **N4-N8 are design exploration:** they help us choose a
direction and will be redrawn, so make one sheet each and no extra versions.

| ID | Asset | File |
|---|---|---|
| N1 | Run, arm fix (K3) | Sprites/Drafts/kelvin_balance_run_v02.png |
| N2 | Idle (K2) | Sprites/Drafts/kelvin_balance_idle_v01.png |
| N3 | Glowing crystals | Sprites/Drafts/crystals_v01.png |
| N4 | Rebound target designs | Explorations/rebound_targets_v01.png |
| N5 | Drone enemy designs | Explorations/drone_designs_v01.png |
| N6 | Kelvin's rebound poses | Explorations/kelvin_rebound_poses_v01.png |
| N7 | Luminous Wilds creatures | Explorations/wilds_creatures_v01.png |
| N8 | Luminous Wilds plants | Explorations/wilds_plants_v01.png |

All paths start in 01_Art.

**For N3-N8:** use the same pixel art style, dark outline and pixel size as K1. Space items
evenly in the grid given, without overlap. Use a flat, solid background with no scenery,
shadows, glow, text or labels. The background is green #00FF00, except in N7 and N8, which
use magenta #FF00FF because plants and creatures may be green. Do not use the background
color in the art.

- **N1. Run, arm fix.** References: K1 and kelvin_balance_run_v01.png. Keep every leg pose, the
  head, scarf, size and layout from v01. Change only the arms: they must swing opposite the
  legs. In v01 the same arm is forward in all eight frames. In frames 1-2 the far arm is
  forward and the near arm is back; in frames 3-4 they pass the body and swap; in frames 5-6
  the near arm is forward and the far arm is back; in frames 7-8 they swap back.
- **N2. Idle.** Follow request K2 below.
- **N3. Glowing crystals.** Six crystal clusters in two rows of three. Columns: violet, cyan,
  pink. Top row: small clusters of three shards. Bottom row: large clusters of five shards.
  Flat bottoms so they sit on the ground. Bright cores and clear facets.
- **N4. Rebound target designs.** Six different designs for a small floating object that
  Kelvin grabs to launch himself, in two rows of three. Round overall, about half
  Kelvin's height, gold and white with a bright core. It must look inviting to grab, not
  dangerous, and stay readable when tiny.
- **N5. Drone enemy designs.** Four different hovering ancient-stone-and-metal drones in
  one row, each about two thirds of Kelvin's height. Side view, facing left. Each has one
  round, glowing gold core that is easy to recolor for ice or fire later.
- **N6. Kelvin's rebound poses.** Reference: K1. Four poses in one row, facing right: reaching
  for a target, hanging while gripping it with one hand, coiled to launch, and shooting
  up and to the right at full stretch. Do not draw the target.
- **N7. Luminous Wilds creatures.** Four small original forest creatures in one row, side
  view, facing left: one that hops, one that flies, one that crawls along walls, and one that
  floats and drifts. Clear, distinct silhouettes with a few glowing markings.
- **N8. Luminous Wilds plants.** Eight glowing plants in two rows of four: two ferns, two
  mushrooms, two flowers and two hanging vines. Cyan, violet and pink highlights. The
  vines hang from the top; everything else has a flat base.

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
References: Kelvin_balance_character_reference.png and Thermal_Nexus_Balance.png.
One full-body figure, standing relaxed but ready: feet slightly apart and flat, arms
loose at his sides, scarf hanging behind him with a slight lift.
Image: portrait, with Kelvin filling about 80% of the height.
File: kelvin_balance_base_v01.png

### K2. Idle
References: the approved K1 image.
Four frames in one row, forming a loop: neutral, breathing in, fullest breath,
breathing out. Feet do not move. Only the chest, shoulders and scarf move, slightly.
Image: landscape.
File: kelvin_balance_idle_v01.png

### K3. Run
References: the approved K1 image.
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
References: the approved K1 and K3 images.
Five frames in one row: rising, top of jump, falling, landing crouch, recovering to
standing.
Image: landscape.
File: kelvin_balance_air_v01.png

### K5. Dash
References: the approved K1 and K3 images.
Four frames in one row: launch, full-stretch low dash, holding the dash, braking.
Image: landscape.
File: kelvin_balance_dash_v01.png

### K6. Wall slide and wall kick
References: the approved K1 and K4 images.
Four frames in one row. Do not draw the wall.
- Frames 1-2: sliding down a wall on his right, facing it, one hand and foot against it.
- Frames 3-4: kicking off a wall behind him on his left, leaping to the right.

Image: landscape.
File: kelvin_balance_wall_v01.png

## Saving files
- Put every serious candidate in 01_Art/Sprites/Drafts. Use v02, v03 and so on for new
  attempts; never overwrite an old version.
- Download the original PNG. Do not use a screenshot, crop it or resize it.
- Design exploration goes in 01_Art/Explorations. Scenery goes in 01_Art/Tilesets.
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
| Burnable barrier, water, lava and pickups | Their gameplay rules |
| Finished drone, target and projectile sprites | Choosing from N4 and N5, and the rebound's playtest |
| Finished creatures | Choosing from N7 |
| More enemy designs | SpankyMcCracken's answers in ENEMY_DESIGN.md |
| Portraits and temperature marker | HUD layout |
| Art for the other four levels | Thermal Nexus finished |

Never needed from ChatGPT: left-facing sprites, dash afterimages, screen glow, or a new
temperature meter. The game handles the first three, and the meter already exists.
