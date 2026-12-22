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
- Bioluminescent, richly layered pixel art and music-synchronized visual effects. Kelvin has fire, ice and purple speed forms.
- Theme: extremes have real powers and vulnerabilities; adaptive balance is important. This is a metaphor, not a clinical simulation of bipolar disorder.

## Base temperature system (agreed)
Five discrete checkpoints. The two endpoints are terminal death states; no secondary health bar.
| Checkpoint | State | Play |
|---|---|---|
| 1 | Frozen solid | Death |
| 2 | Ice | Freezing, ice skating, water traversal |
| 3 | Purple / Speed | Default movement, quick dash, standard energy blasts |
| 4 | Fire | Flamethrower, burn obstacles, heat propulsion |
| 5 | Overheated | Death |

Normal running and jumping do not consume temperature. Fire powers shift the index left; ice powers shift it right. Purple's default attacks and dashes do not shift it. Fire sources move right; ice sources move left. A tap elemental move costs one checkpoint; sustained moves can continue to shift temperature, with a target prototype interval of ~2 seconds per checkpoint. Holding can temporarily preserve the starting move while traversing other forms; release switches to actual current form. Death occurs immediately on an endpoint. See movement spec for provisional timing.

Open decisions: physical damage direction and knockback rules, whether hot/cold environments shift temperature over time or only on clearly marked hazard contacts, invulnerability duration, hazards outside the meter (fall pits, wrong-form water/lava contact), and rules at pickup/absorption when at a nearby extreme. Keep damage predictable and clearly telegraphed.

## Form abilities
- Purple (default): quicker run/dash, ground/air dash, standard ranged blast, charged blast.
- Ice: ice-skating dash on ground/water, freezing attack and later sustained freeze; temporary ice stepping surfaces.
- Fire: fire propulsion dash, brief fire burst and continuous flamethrower, burn organic barriers / melt ice.
- Elemental Rebound (working name): player aims and launches off a compatible enemy or projectile, absorbing one unit of the target's element and potentially redirecting it. An original move inspired by directional rebound mechanics. Combat encounters can be traversal puzzles.

## Progression
Later thermal capacity upgrade: seven points, with two additional playable states (deep ice / inferno) inside the new terminal extremes. Reuse existing inputs. Potential Thermal Overdrive threshold: reach three consecutive safe temperature increments using a continuous elemental dash after the upgrade, then trigger enhanced velocity. Treat this as a future experiment rather than current milestone. Additional moves (double jumps, stronger abilities, etc.) are deferred until movement feels excellent.

## Levels
- 00 Thermal Nexus: reusable test arena (movement, ice, fire, rebound, combination modules).
- 01 Ember Sanctum: volcano, heat hazards, burn obstacles, fire propulsion.
- 02 Frost Citadel: ice palace, freezing, skating, timed pickups.
- 03 Luminous Wilds: glowing forest, shifting forms, fire/ice environmental puzzles.
- 04 Astral Ruins: purple crystal ruins, fast traversal and advanced rebound chains.
Stage selection should support independent loading and restarting. Aim for short playable stages at first; replayable challenge/time-trial variants can follow.

## Definition of first milestone
Move smoothly in a simple greybox level; tune controller with feedback. Validate five-state system, attacks, basic rebound and all three dash behaviors independently. Do not require final artwork, a complete campaign, music synchronization or boss fights to meet this milestone.
