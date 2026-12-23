# Movement and Combat — Prototype Specification
Version 0.1 | 2026-12-21
All physical tuning values are draft parameters, not locked. Target: 60 physics updates/s, keyboard/controller input abstraction; tune by feel.

## Input actions
| Logical action | Initial keyboard suggestion | Behavior |
|---|---|---|
| move_left / move_right | A/D or arrows | Accelerate, decelerate, turn, air steering |
| jump | Space, W or Up | Variable height; wall jump when eligible. While aiming a rebound, Up and W aim instead of jumping |
| dash | Shift | Tap for short dash. Hold to sprint in Flow State, or for sustained elemental movement in Ice and Fire |
| attack | J or F | Tap standard attack, hold to charge/sustain |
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

## Temperature and dashes
State index 1..5. Initial state 3. Only 2, 3 and 4 are playable. **Flow State (3) is the goal.**
- Using ice or fire carries Kelvin back toward Flow: at once for a tapped dash, or after ~2 seconds of holding.
- At Flow the power ends and holding on is a normal, free sprint. A dash can never kill him.
- Ice only skates in Ice State, and fire only burns in Fire State.
- Dash can be held through jumps, rebounds and state changes, and uses whatever state he is in.
- Flow is the fastest: a held Ice or Fire dash runs at 90% of sprint speed.
- Rebounds, pickups and damage can shift the state mid-dash, for a skilled refill or a fatal overcorrection. He counts as being at the step his marker is nearest to.
- Dash and attack can be used together in Ice and Fire. They share one timer, so both together still cost one step.
- Flow State's standard blast, dash and sprint do not shift temperature. Fire/ice attacks and dashes shift toward Flow State; ordinary running/jumping do not.
- Ice dash temporarily creates solid skating footing on water while active. Keep water behavior accessible in tests.

**Built so far (room 3), all adjustable in the "Ice and Fire" sliders:**
- The rules above. The bar's marker slides toward Flow while a power is held.
- Skating holds Kelvin up on water, and for 0.12 s after letting go. Without skating he falls in.
- Any Fire dash burns ice walls. Everything else is blocked by them.
- Not built yet: pickups and lava.

## Attacks and damage
**Built (room 4), all adjustable in the "Attacks" sliders. Numbers and details are Claude's starting choices:**
- **Flow State:** a tap fires a blast. Holding charges, and letting go fires a big blast that goes through everything in a row. Both are free.
- **Ice State:** freezing breath. A frozen enemy becomes a block of ice that Kelvin can stand on for 4 s. Any hit shatters it.
- **Fire State:** a flamethrower. It burns enemies and ice walls.
- A tap of ice or fire gives a short burst and costs one step. Holding lasts about 2 seconds, then he is in Flow State.
- Attacks never slow him down. They aim forward, and bend toward an enemy that is almost straight ahead.
- **Damage is temperature.** An ice enemy's hit cools him one step and a fire enemy's hit heats him one step. He is knocked back and cannot be hit again for 1 s. Two hits of the same kind from Flow State are deadly.
- After a rebound nothing can hit him for 0.35 s. A Fire dash burns enemies it touches.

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
