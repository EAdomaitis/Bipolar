# How to build a Bipolar level

This guide is for an AI that has been asked to make a level for Bipolar, a free 2D platformer by SpankyLabs. A level is one JSON object. The player pastes it at spankylabs.com/play/make, or in the game (Build > Paste a level or a code), plays it, and can share it once they have beaten it.

**What to give back:** the JSON, in one code block, with no comments inside it. After the block, write this one line and nothing else: *To play it: copy the whole block, paste it at spankylabs.com/play/make under step 3, and press Play it.* Use double quotes. Leave out lists you do not use.

## Space

- Units are pixels. x goes right. **y goes down, so up is negative.** The main floor is usually at y = 0.
- The screen shows 640 by 360 at once. A short level is about 1,500 to 3,000 wide. A one-room puzzle fits in 640 by 360.
- Kelvin, the hero, is 16 wide and 40 tall. A place `[x, y]` for him means the point between his feet.
- Boxes are `[left, top, width, height]`. A floor whose surface is at y = 0 has top 0 and a height such as 96.
- For anything with one point, `at` is its **middle**, unless this guide says it stands on a floor.
- He sees about 230 above the floor he stands on, so keep switches, signs and moths lower than that.
- Nothing closes the sides or the top by itself. Put a wall 16 wide at each end.
- Every gap needs a bottom: star mist, lava or water. All three send him back to the last checkpoint.

## What Kelvin can do

- Run at 180 a second, sprint at 280.
- Jump 72 high. Keep steps to 60 or less and they always feel fair.
- Clear a gap of about 110 at a run, 170 at a sprint, and 230 with a sprint, a jump and a dash in the air. Keep gaps under 200 unless the level is meant to be brutal.
- Climb any wall by wall jumping, even a single one. **A wall alone never stops him.** To close a way off, use a ceiling, a gate with stone above it, or a gap too wide to cross.
- Rebound: launch off a moth or an orb within 72 of him, in any of eight directions, and also get his air dash back. Holding right carries him from one to the next when they are 75 to 130 apart, at about the same height. Put the first about 80 to 110 past the edge and 70 to 100 above the floor, and land him within 130 of the last. A chain can be any length. A used moth comes back after a few seconds.
- Shoot straight ahead, 20 above his feet, as far as the screen reaches. Stone stops shots, and thin platforms do not matter. Holding the button gives a charged shot, which ends his Ice or Fire State.
- Dash: a tap is a burst of about 70. Holding it is the sprint. In Ice or Fire State the same button is his ice or fire dash.
- He is always in one of three states. **Flow** (purple) is where he starts and is the fastest. **Ice**: his dash skates over water, his small shots freeze waterfalls, his charged shot bursts into four pieces that freeze enemies. **Fire**: his dash and shots burn vines, his dash or charged flame burns thorns and ice walls.
- An ice moth or cold air moves him one step colder. A fire moth, a lantern, a flame or hot air moves him one step hotter. Two steps from Flow kills him, so **never make him take two of the same kind in a row** without a stretch of about 350 to sprint, or a place to fire a charged shot, between them. Flow moths are always safe: they launch him and change nothing about his state.
- **Sprinting spends ice and fire.** Tapping dash is free: he keeps his state, and a tapped dash is enough to burn thorns or an ice wall. Holding it uses the state up: about 2 seconds in all, added up over several sprints, and then he is back in Flow. **A charged shot takes all of it at once.** Running, jumping and small shots are free. So give him a new moth or lantern after anything that needs a charged shot of ice or fire, and before the next thing that needs one.

## The level

| Key | What it is |
|---|---|
| `name` | Up to 24 letters |
| `theme` | `"luminous_wilds"` (jungle), `"ember_sanctum"` (fire), `"frost_citadel"` (ice), `"astral_ruins"` (space) or `"the_equinox"` (a fortress between ice and fire, under a split moon). Only the look: any part works in any of them |
| `spawn` | `[x, y]`, standing on a floor |
| `goal` | `[x, y]`, standing on a floor. Needed. Touching it ends the level |
| `solids` | Boxes of stone: floors, walls, ceilings |
| `platforms` | `[left, top, width]`: thin ledges he can jump up through |
| `checkpoints` | `[x, y]` on a floor. One before every hard part |
| `signs` | `[x, y, "WORDS"]` in the air, 120 letters at most. `{jump}`, `{dash}`, `{attack}` and `{rebound}` show the player's own keys |

Everything else goes in the list named beside it below. The numbers shown are only a starting point: change every place and size to fit.

## Every part

<!-- PARTS -->

## Connecting things

- Give a switch and a gate the same `link`, any short word. The gate opens while **every** switch with its link is on. `"shut": true` turns a gate around, so it is open until then.
- A gate can also wait for enemies: `{"kind": "gate", "box": [900, -130, 16, 130], "guards": [0, 1]}` opens once the first two in `enemies` are beaten.
- A gate needs stone above it that joins a ceiling, or he climbs over it.
- A small shot stops at the first switch it hits. A charged Flow shot goes through several.
- A mirror leaning `/` sends a shot going right up, and one going left down. `\` (written `"\\"` in JSON) does the opposite. It is 40 wide and 40 tall. Put it 20 above the floor to catch his shots. On the ground it is also a small ramp he can run over. With `"hangs": true` it is cut the other way up, for the bottom of a stone pillar.
- A switch is about 26 across. `"stays": 0` means it stays on for good.
- Mirror, switch and gate together: `{"kind": "mirror", "at": [600, -20], "lean": "/"}, {"kind": "switch", "at": [600, -150], "link": "a", "stays": 0, "needs": ""}, {"kind": "gate", "box": [760, -130, 16, 130], "link": "a"}`. He shoots right at the mirror, and the shot goes up into the switch. Without stone beside it, he can also jump and shoot the switch directly.
- A fuse burns every vine bridge with its `link`.

## Things that go wrong

- Lava, water, mist, vine bridges and cracked ice do **not** dig their own hole here. Leave a gap between two floors and put them in it. Lava, mist and water start about 20 below the floors beside them, and vines sit level with them.
- Anything marked "on a floor" must have a box in `solids` or `platforms` whose top is exactly its y.
- Water can only be crossed by dashing in Ice State, so put an ice moth just before it. He skates at sprint speed, so 2 seconds of ice cross about 500 at most. Keep each pool to 300 or less, with the ice moth within 200 of its edge, and give him another ice moth before the next pool. Hop off the ground onto the water or run straight onto it: both work, and he can jump from it. If he falls in, he goes back to the last checkpoint.
- An ice wall stands on its point, about 100 tall and 48 wide. Put stone above it so he cannot jump over, and give him fire first. Any fire dash melts it.
- One step of heat is Fire State. A lantern never overheats him. With `"full": true` it takes him to Fire even from Ice, so it is the safe choice.
- Enemies need room: no walls inside their roaming distance.
- If the player asks for several things in one level, bring them in one at a time, then combine two near the end.
- Check every jump against the numbers above, from the start to the goal, before you answer.

## A small level that works

```json
{"name": "FIRST SPARK", "theme": "ember_sanctum", "spawn": [60, 0], "goal": [1500, 0],
 "solids": [[-16, -400, 16, 500], [0, 0, 420, 96], [560, 0, 460, 96], [860, -400, 48, 300], [1160, 0, 420, 96], [1580, -400, 16, 500]],
 "platforms": [[1055, -50, 70]],
 "checkpoints": [[600, 0], [1200, 0]],
 "ice_walls": [[884, 0]],
 "pieces": [{"kind": "lantern", "at": [700, -30], "every": 4, "full": true}, {"kind": "lava", "box": [420, 24, 140, 72]}, {"kind": "lava", "box": [1020, 24, 140, 72]}],
 "enemies": [{"kind": "drone", "at": [1340, -32], "roam": 60}],
 "crystals": [[120, 0, 34], [980, 0, 28]],
 "signs": [[240, -90, "HOLD {dash} TO SPRINT, THEN {jump}"], [720, -110, "TAKE THE FIRE, THEN {dash} INTO THE ICE"]]}
```

He sprints over the first lava, warms up at the lantern, dashes through the ice wall, crosses the second lava by the ledge, and gets past a drone.

## Making it good

- One idea per level. Show it somewhere safe, use it, then twist it.
- Let him keep his speed. Long flat stretches with nothing to do are dull, and so are stops every few steps.
- Make the way forward clear from where he stands. No blind jumps.
- Match the player's words. Easy: gaps up to 110, a checkpoint every 400. Medium: gaps up to 160, a checkpoint every 600. Hard: gaps up to 200, two or three checkpoints. Brutal: up to 230, one or none. Never hidden traps.
