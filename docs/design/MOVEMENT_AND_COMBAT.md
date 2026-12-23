# Movement and Combat — Prototype Specification
Version 0.1 | 2026-12-21
All physical tuning values are draft parameters, not locked. Target: 60 physics updates/s, keyboard/controller input abstraction; tune by feel.

## Input actions
| Logical action | Initial keyboard suggestion | Behavior |
|---|---|---|
| move_left / move_right | A/D or arrows | Accelerate, decelerate, turn, air steering |
| jump | Space, W or Up | Variable height; wall jump when eligible. While aiming a rebound, Up and W aim instead of jumping |
| dash | Shift | Tap for short dash. Hold to sprint in Flow State, or for sustained elemental movement in Ice and Fire |
| attack | J | Tap standard attack, hold to charge/sustain |
| rebound | K | Target and directional launch / elemental absorption |
| reset_room | R | Development-only reset |

Map to controller after first keyboard test. Don't lock player-facing key bindings yet.

## Movement foundation
- Coyote time and jump buffer: initial ~0.10 s each; tunable.
- Variable jump height: releasing jump early reduces ascent.
- Responsive ground acceleration/deceleration and responsive air control; very little lag when reversing direction.
- Wall slide and wall jump; brief directional control on rebound; test spacing and wall-jump cadence.
- Shaft assist: when another wall is close, a wall jump carries Kelvin to it even if the old direction is still held. He also grips a wall briefly while steering away. A lone wall can still be climbed by jumping repeatedly.
- Dash can be ground or air; provisionally one air dash per airborne interval, restored on landing or successful rebound. Test dash-to-jump and attack transitions.
- Flow State sprint: keep holding dash after the initial burst to run faster until release. It costs no temperature, and jumping from a sprint keeps its speed. Starting assumption: a sprint starts only on the ground. Later experiment: replace it with a short teleport on a brief cooldown.
- Preserve momentum from dash, wall jump and rebound where useful; avoid unsafe clipping through thin walls.
- Use deterministic fixed physics delta, separate animations from collisions; sprites can change without collision changes.

## Proposed thermal action transaction
State index 1..5. Initial state 3. Only indices 2, 3, 4 are playable.
- On press, remember starting state and start move.
- Elemental tap: cost one checkpoint, applied once at action completion or short release. Fire cost = -1; ice cost = +1.
- Sustained move: apply first checkpoint shift at ~2 seconds held, repeat every ~2 seconds while active. On release before first tick, charge one; after first tick, do not charge another just for release. Prototype alternate first-press cost if it feels better.
- Lock the sustained elemental action's type until release even if temperature index changes; indicator advances immediately, actual state presentation needs clear transition feedback. At endpoint terminate action and die.
- Absorption, pickups and damage can shift the state during a sustained action, allowing skilled replenishment or fatal overcorrection.
- Only one held elemental move can run at a time; the first one held wins until release.
- Flow State's standard blast, dash and sprint do not shift temperature. Fire/ice attacks and dashes shift toward the opposite extreme; ordinary running/jumping do not.
- Ice dash temporarily creates solid skating footing on water while active; decide grace duration or safe ledge at release. Keep water behavior accessible in tests.

**Built so far (room 3), all adjustable in the "Ice and Fire" sliders:**
- Dash in Ice or Fire State costs one step. Keep holding and it costs another every 2 seconds, and the bar's
  marker creeps toward the next step so the change is never a surprise.
- Jumping and rebounding do not end the held dash. Letting go does.
- Skating holds Kelvin up on water, and for 0.12 s after letting go. Without skating he falls in.
- Any Fire dash burns ice walls. Everything else is blocked by them.
- A dash that has not cost anything yet is paid for before a rebound's energy is added.
- Not built yet: pickups, attacks, lava, and enemies that hurt.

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
- Ice skate + jump + absorb + skate is feasible and readable.
- Held fire ability can transition to purple dash without confusing control or animation.
- Rebound and neutral dash momentum feel enjoyable before adding advanced abilities.
