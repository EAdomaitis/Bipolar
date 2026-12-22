# Bipolar — Game Design Document
Version: 0.1 | 2026-12-21 | Concept / preproduction

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyMcBoodle is the creative studio.

## Studio and credits
Bipolar is a joint project by SpankyMcCracken (PseudoGod) and MinkyBoodle (PawPaw), under their shared creative brand SpankyMcBoodle. MinkyBoodle's original music motivates the initial gameplay/music-video concept. Credit both collaborators; do not infer legal ownership, equity, or formal roles.

## Vision and pillars
- Original 2D side-scrolling action platformer inspired by the responsiveness of classic action platformers and graceful traversal games, without copying any existing assets or levels.
- Temperature is health, ability access and puzzle resource in a single readable mechanic.
- Every enemy may also be a traversal opportunity; managing temperature and momentum makes fights richer than simply eliminating threats.
- Bite-sized independently selectable levels; each introduces or combines one or two mechanics.
- Bioluminescent, richly layered pixel art and music-synchronized visual effects. Kelvin has three states: **Ice State, Flow State** (purple, the default) and **Fire State**. Always say "state", never "form" or "mode".
- Theme: extremes have real powers and vulnerabilities; adaptive balance is important. This is a metaphor, not a clinical simulation of bipolar disorder.

## Long-term vision
Bipolar is free and intended to be open source. It should bring the most interesting moves
in 2D platformers together in one game, each with its own Bipolar twist, name and art. The
end goal is a level editor that lets the community share maps, then add enemies, power-ups
and art styles.

## Base temperature system (agreed)
Five discrete checkpoints. The two endpoints are terminal death states; no secondary health bar.
| Checkpoint | State | Play |
|---|---|---|
| 1 | Frozen solid | Death |
| 2 | Ice | Freezing, ice skating, water traversal |
| 3 | Flow (purple) | Default movement, quick dash, sprint, standard energy blasts |
| 4 | Fire | Flamethrower, burn obstacles, heat propulsion |
| 5 | Overheated | Death |

Normal running and jumping do not consume temperature. Fire powers shift the index left; ice powers shift it right. Purple's default attacks and dashes do not shift it. Fire sources move right; ice sources move left. A tap elemental move costs one checkpoint; sustained moves can continue to shift temperature, with a target prototype interval of ~2 seconds per checkpoint. Holding can temporarily preserve the starting move while passing through other states; release switches to the actual current state. Death occurs immediately on an endpoint. See movement spec for provisional timing.

Open decisions: physical damage direction and knockback rules, whether hot/cold environments shift temperature over time or only on clearly marked hazard contacts, invulnerability duration, hazards outside the meter (fall pits, wrong-state water/lava contact), and rules at pickup/absorption when at a nearby extreme. Keep damage predictable and clearly telegraphed.

## State abilities
- Flow State (purple, default): quicker run/dash, sprint while dash is held, ground/air dash, standard ranged blast, charged blast.
- Ice: ice-skating dash on ground/water, freezing attack and later sustained freeze; temporary ice stepping surfaces.
- Fire: fire propulsion dash, brief fire burst and continuous flamethrower, burn organic barriers / melt ice.
- Elemental Rebound (working name): a mid-air launch off an enemy or projectile. Kelvin grabs a nearby target, the player picks a direction, and he shoots off that way. The player aims and launches off a compatible enemy or projectile, absorbing one unit of the target's element and potentially redirecting it. An original move inspired by directional rebound mechanics. Combat encounters can be traversal puzzles.

## Progression
Later thermal capacity upgrade: seven points, with two additional playable states (deep ice / inferno) inside the new terminal extremes. Reuse existing inputs. Potential Thermal Overdrive threshold: reach three consecutive safe temperature increments using a continuous elemental dash after the upgrade, then trigger enhanced velocity. Treat this as a future experiment rather than current milestone. Additional moves (double jumps, stronger abilities, etc.) are deferred until movement feels excellent.

## Levels
- 00 Thermal Nexus: reusable test arena (movement, ice, fire, rebound, combination modules).
- 01 Ember Sanctum: volcano, heat hazards, burn obstacles, fire propulsion.
- 02 Frost Citadel: ice palace, freezing, skating, timed pickups.
- 03 Luminous Wilds: glowing forest, shifting states, fire/ice environmental puzzles.
- 04 Astral Ruins: purple crystal ruins, fast traversal and advanced rebound chains.
Stage selection should support independent loading and restarting. Aim for short playable stages at first; replayable challenge/time-trial variants can follow.

## Milestones
See PRODUCTION_ROADMAP.md, which is the only place milestones are defined.
