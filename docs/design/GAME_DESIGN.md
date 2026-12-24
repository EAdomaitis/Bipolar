# Bipolar — Game Design Document
Version: 0.1 | 2026-12-21 | Concept / preproduction

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyLabs is the studio.

## Studio and credits
Bipolar is a joint project by SpankyMcCracken (PseudoGod) and MinkyBoodle (PawPaw), released under the studio name SpankyLabs. MinkyBoodle's original music motivates the initial gameplay/music-video concept. Credit both collaborators; do not infer legal ownership, equity, or formal roles.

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
| 2 | Ice | Ice skating, water traversal |
| 3 | Flow (purple) | Default movement, quick dash, sprint |
| 4 | Fire | Burn obstacles, heat propulsion |
| 5 | Overheated | Death |

Running, jumping and shooting do not consume temperature. Fire powers shift the index left; ice powers shift it right. Purple dashes do not shift it. Fire sources move right; ice sources move left. **Flow State is the goal:** using ice or fire brings Kelvin back to Flow, at once for a tap or after ~2 seconds of holding, and stops there. The power ends with its state, and Flow is the fastest. Death occurs immediately on an endpoint. See movement spec for provisional timing.

Hot and cold rooms shift temperature over time. Open decisions: lava, and rules at pickup/absorption when at a nearby extreme. Keep damage predictable and clearly telegraphed.

## State abilities
- Flow State (purple, default): quicker run/dash, sprint while dash is held, ground/air dash.
- Ice: ice-skating dash on ground/water; temporary ice stepping surfaces later.
- Fire: fire propulsion dash that burns thorns and melts ice.
- Every state shoots small, free shots in its own look, and has its own free charged attack (MOVEMENT_AND_COMBAT.md).
- Elemental Rebound (working name): a mid-air launch off an enemy or projectile. Kelvin grabs a nearby target, the player picks a direction, and he shoots off that way. The player aims and launches off a compatible enemy or projectile, absorbing one unit of the target's element and potentially redirecting it. An original move inspired by directional rebound mechanics. Combat encounters can be traversal puzzles.

## Progression
Later thermal capacity upgrade: seven points, with two additional playable states (deep ice / inferno) inside the new terminal extremes. Reuse existing inputs. Potential Thermal Overdrive threshold: reach three consecutive safe temperature increments using a continuous elemental dash after the upgrade, then trigger enhanced velocity. Treat this as a future experiment rather than current milestone. Additional moves (double jumps, stronger abilities, etc.) are deferred until movement feels excellent.

## Screens and maps
Title screen: Start, Settings, About the Creator, Quit. Start opens the **world map**, where Kelvin walks between worlds. Each
world opens its own smaller map of levels. The worlds so far are **Tutorial Island** (eight levels: movement first, then
combat and a puzzle), **Frost Citadel** (two of its ten levels are open), three "coming soon" worlds, and the **Experimental Arena**, which has every slider and practice key and no timer. The arena has a small map of its own, with a second room for ice slides.
Symbols on a level map show what each level is about: platforming, combat, puzzle or boss.
Maps and levels are plain data (`data/worlds.json` and `data/levels/`), ready for the later editor.

## Level directions
Levels do not all have to run left to right. A level can go right to left, climb, drop, or turn around partway. Enemies face the
way Kelvin comes from, and the camera should show more of the way ahead. No level does this yet.

## Time trials and ghosts
Every level is timed from the first move to the gate at the end. The player's best run is saved on their computer. It can be:
- **raced:** a see-through Kelvin runs it beside you
- **watched:** at normal, slower or faster speed

Both draw the line he took, in the color of his state, thicker where dash was held, with jumps, dashes and rebounds marked.
SpankyMcCracken's and MinkyBoodle's best runs ship with the game once they have set them (`tools/publish_times.py`).
All timed levels use the Blazing speed.

## Levels
- 00 Thermal Nexus: reusable test arena (movement, ice, fire, rebound, combination modules).
- 01 Ember Sanctum: volcano, heat hazards, burn obstacles, fire propulsion.
- 02 Frost Citadel: ice palace, freezing, skating. Being built first; see FROST_CITADEL.md.
- 03 Luminous Wilds: glowing forest, shifting states, fire/ice environmental puzzles.
- 04 Astral Ruins: purple crystal ruins, fast traversal and advanced rebound chains.
**Every world after the tutorial has ten levels** (decided): four fairly straightforward ones, a combat-focused mini-boss, four harder
ones that mix the world's mechanics, and an epic boss. Bosses must be a real challenge, with clear cues that make them fair.
Stage selection should support independent loading and restarting. Aim for short playable stages at first; every level is also a time trial.

## Milestones
See PRODUCTION_ROADMAP.md, which is the only place milestones are defined.
