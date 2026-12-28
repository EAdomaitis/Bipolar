# Movement and Combat — Prototype Specification
Version 1.0 | 2026-12-28
All physical tuning values are draft parameters, not locked. Target: 60 physics updates/s, keyboard/controller input abstraction; tune by feel.

## Input actions
| Logical action | Keyboard | Xbox controller | Behavior |
|---|---|---|---|
| move_left / move_right | Left / Right arrows | Left stick or D-pad | Accelerate, decelerate, turn, air steering |
| jump | Z | A | Variable height; wall jump when eligible |
| aim_up / move_down | Up / Down arrows | Left stick or D-pad | Aim a rebound. Down + jump drops through thin platforms |
| dash | C | Right trigger | Tap for short dash. Hold to sprint in Flow State, or for sustained elemental movement in Ice and Fire |
| attack | X | X | Tap to shoot. Up to three shots at once |
| turbo | A | LB | Hold to keep firing small shots, ten a second. Never charges. On a phone, one tap turns it on or off |
| rebound | S | B | Target and directional launch / elemental absorption |
| reset_room | R | Back, or hold Y (Triangle) for 0.4 s | Restart. It works in the pause menu too, with one press |
| pause | Esc | Start | Pause |

The layout matches Hollow Knight's defaults, with rebound on S (its focus button, B, on a controller). Keys and controller buttons can be changed in Settings; the stick always moves, and Esc and Start always pause.
The controller has not been tried by hand yet. Signs in levels name actions in braces, such as `{jump}`, and show the player's own key.

## Movement foundation
- Coyote time and jump buffer: initial ~0.10 s each; tunable.
- Variable jump height: releasing jump early reduces ascent.
- Responsive ground acceleration/deceleration and responsive air control; very little lag when reversing direction.
- Wall slide and wall jump; brief directional control on rebound; test spacing and wall-jump cadence.
- Shaft assist: when another wall is close, a wall jump carries Kelvin to it even if the old direction is still held. He also grips a wall briefly while steering away. A lone wall can still be climbed by jumping repeatedly.
- Dash can be ground or air; provisionally one air dash per airborne interval, restored on landing or successful rebound. Test dash-to-jump and attack transitions.
- A dash pressed while aiming a rebound comes right after the launch.
- Frozen enemies can be stood on, and wall jumped from while he is in the air.
- Flow State sprint: keep holding dash after the initial burst to run faster until release. It costs no temperature, and jumping from a sprint keeps its speed. Starting assumption: a sprint starts only on the ground. Later experiment: replace it with a short teleport on a brief cooldown.
- Preserve momentum from dash, wall jump and rebound where useful; avoid unsafe clipping through thin walls.
- Use deterministic fixed physics delta, separate animations from collisions; sprites can change without collision changes.

## Temperature and dashes
State index 1..5. Initial state 3. Only 2, 3 and 4 are playable. **Flow State (3) is the goal.**
- A tapped dash is free and keeps his state. Sprinting uses the state up: ~2 seconds in all, in one go or in parts, and he is back in Flow. What is used stays used until his temperature changes, and the bar's marker shows it.
- A charged shot uses up all of his ice or fire at once.
- At Flow the power ends and holding on is a normal, free sprint. A dash can never kill him.
- Ice only skates in Ice State, and fire only burns in Fire State.
- Dash can be held through jumps, rebounds and state changes, and uses whatever state he is in.
- Flow is the fastest: a held Ice or Fire dash runs at 90% of sprint speed.
- Rebounds, pickups and damage can shift the state mid-dash, for a skilled refill or a fatal overcorrection. He counts as being at the step his marker is nearest to.
- Only Ice and Fire sprints and charged shots use temperature. Small shots, tapped dashes, running, jumping and Flow sprints are free.
- Ice dash temporarily creates solid skating footing on water while active. Keep water behavior accessible in tests.

**Built so far (room 3), all adjustable in the "Ice and Fire" sliders:**
- The rules above. The bar's marker slides toward Flow while a power is held.
- Skating holds Kelvin up on water, and for 0.12 s after letting go. Without skating he falls in.
- Any Fire dash burns ice walls. Everything else is blocked by them.
- Not in 1.0: pickups. Lava is built, and ends the try at once.

## Attacks and damage
**Built (Thorns and Drones level), adjustable in the arena's "Attacks" sliders:**
- **Tap** fires a small shot straight ahead that keeps going until it leaves the screen. It looks like his state: a violet pulse,
  an icicle or a fireball. The damage is the same. Up to three can be in the air, and one that hits frees the next, so fast
  tapping up close does the most damage.
- **Hold for 0.55 s, then let go** for a charged attack. It ends his Ice or Fire State:
  - **Flow:** a heavy bolt that goes through every enemy in line. Three damage.
  - **Fire:** a flamethrower for 0.8 s with a short reach (165). All of it hurts four times as much as the Flow bolt, because he has to stand close. It also burns thorns and melts ice walls.
  - **Ice:** a spinning shard that bursts on whatever it hits and sends four pieces out diagonally. The pieces freeze enemies
    for 6 s without hurting them. A frozen enemy cannot attack, and its top is a step to stand on.
- Only charged Fire burns things. Every ice shot freezes: a small one for 3 s, and it still does its damage; the pieces of a
  charged one for 6 s.
- **Wardens** block everything that arrives level, from either side. Ice from a slant gets through.
- Small shots are free. A charged shot takes all of his ice or fire.
- **Enemy height:** a drone's middle sits about 28 to 36 px above the ground, so a standing shot always lands, or about 92 px
  up, level with Kelvin at the peak of a full jump. Drones over a gap may differ, because they are stepping stones.
  `tests/test_combat.gd` checks every level. Three older drones still sit wrong (two in Thorns and Drones, one in the
  Magma level), because moving them would clear those levels' creator times.
- **Ice slides** (`scripts/level/slide_field.gd`): Ice State alone starts the slide, with no key to hold, and sliding does not use
  up ice. Hold back to brake. A jump partway keeps the speed and lands on the ice again. A slide with a 320 px drop reaches
  about 830 px/s and throws him about 890 px, or 1,220 px with a jump within about 0.1 s of the lip. Dashing waits until he is off the
  slope, and a dash in the air never slows him. The numbers are fixed in that file, because a new slider would clear every
  saved time. In a level file: `"slides": [{"at": [x, y], "way": "right", "drop": 320, "lip": 35, "base": y}]`.
- **Damage is temperature.** A flame heats him one step and knocks him back, and he cannot be hit again for 1 s. Touching a
  drone only knocks him back.
- **A plain hit costs time, in every state.** It has no element, so his temperature stays put. It knocks him down for 0.8 s
  instead: he cannot dash, jump, rebound or shoot. Nothing can hit him then, or for 0.6 s after. All told it costs 1.0 to
  1.2 s, so going around is faster than running through. Stars around his head go out one by one until he is up.
- **Two plain hits without a change of state shatter him.** The first one cracks him: light splits his body and the glass of
  the temperature bar, and pulses with the song. There is no timer. Any change of state seals him, hotter or colder, and so
  does a checkpoint. A second plain hit while he is cracked ends the try. Coming back makes him whole. Until a player has
  sealed him once, a sign over his head says "CRACKED! CHANGE STATE TO SEAL IT". Shooting no longer ends the 0.6 s in which
  nothing can hit him. The rule is in `Player.hurt()` and `Player.seal()`, not in the tuning, so saved times stand.
- After a rebound nothing can hit him for 0.35 s. A Fire dash burns drones it touches.

## Hot and cold rooms
**Built (Magma Chamber and Whiteout levels).** A hot room moves Kelvin one step hotter every 3.5 s, and a cold room one step
colder. The bar's marker slides so players can see it coming. Two steps from Flow State is deadly. Ways to fight it: dash with
the element, absorb the opposite one, or in the cold, let a drone heat you.
**How to tell:** a hot room has a warm tint, embers and air that shimmers. A cold one has a blue tint, thick snow and frost creeping in
from the edges of the screen. Ordinary rooms have none of these, whatever world they are in.
**Frost vents** blow a blast of cold on a steady beat. Each one cools him a step.

## Rebound (working name)
Detect valid targets near Kelvin (enemy/projectile); telegraph target eligibility. On action, aim directional launch using movement inputs. On confirmation, apply launch velocity and one thermal unit in the target's element direction, consuming or redirecting the target based on target type. Give brief controllable momentum recovery and test air-dash refresh. Preserve clear risk: absorption at a near-death state can be dangerous. Diagonal aim is forgiving: direction keys can be pressed one after the other, and a key released just before launch still counts. Time-slow/aim window and projectiles' redirection rules are experiments, not final.
**Which targets:** only certain enemies and projectiles work. They need one consistent visual cue, so players never have to guess.
**Feedback:** a regular enemy is destroyed, and its energy visibly streams into Kelvin. See ENEMY_DESIGN.md.
**Early game:** keep it simple, with one or two launches at a time and neutral targets where a chain is needed. Long elemental chains come after the seven-step meter is unlocked.
**Level design idea:** mix launches with other actions, such as burning away an obstacle in mid-air to reach the next target.
**After an upward launch:** once Kelvin passes the top and starts to fall, he does one forward somersault. It is animation only.
Test: launch between floating targets and ice pickups above water; chain five launches off neutral targets without landing.

## Greybox arena modules
1. Movement: runway, small gaps, one-way platforms, narrow wall-jump shaft and landing floor.
2. Ice: water channel, staggered ledges, icy pickups and target drones.
3. Fire: destructible wooden barrier, lava gap, fiery drone and pickup.
4. Rebound: reproducible enemy and projectile spawners with adjustable element and cadence.
5. Combination: varied transitions and uninterrupted movement.

## Dev utilities
Room reset, force state, spawn target, play/pause simulation, physics parameter inspector, reset obstacles, show debug collision and speed. No mandatory visible debug UI in shipping game.
Log completion/time, falls, input responsiveness, temperature transition counts and successful chain count. Keep timers and physics parameters data-driven.

## Test acceptance
- Can execute moves reliably, even when inputs overlap; no broken collision at high speed.
- Tap/hold thermal costs occur only once per intended event and death occurs at either endpoint.
- Ice skate + jump + absorb + skate is feasible and readable, with dash held throughout.
- Held fire ability can transition to purple dash without confusing control or animation.
- Rebound and neutral dash momentum feel enjoyable before adding advanced abilities.
