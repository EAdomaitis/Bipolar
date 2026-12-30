# Bipolar — Game Design Document
Version: 1.0 | 2026-12-28 | Released on spankylabs.com/play

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyLabs is the studio.

## Studio and credits
Bipolar is a game by SpankyMcCracken (PseudoGod), released under the studio name SpankyLabs. The music is by MinkyBoodle (PawPaw), whose original music motivated the first gameplay/music-video concept. Always credit it that way: game by SpankyMcCracken, music by MinkyBoodle, never a joint project. Do not infer legal ownership, equity, or formal roles.

## Vision and pillars
- Original 2D side-scrolling action platformer inspired by the responsiveness of classic action platformers and graceful traversal games, without copying any existing assets or levels.
- Temperature is health, ability access and puzzle resource in a single readable mechanic.
- Every enemy may also be a traversal opportunity; managing temperature and momentum makes fights richer than simply eliminating threats.
- Bite-sized independently selectable levels; each introduces or combines one or two mechanics.
- Bioluminescent, richly layered pixel art and music-synchronized visual effects. Kelvin has three states: **Ice State, Flow State** (purple, the default) and **Fire State**. Always say "state", never "form" or "mode".
- Theme: extremes have real powers and vulnerabilities; adaptive balance is important. This is a metaphor, not a clinical simulation of bipolar disorder.

## Long-term vision
Bipolar is free, and its code is public on GitHub. It should bring the most interesting moves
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

Running, jumping, small shots and tapped dashes do not consume temperature. Fire powers shift the index left; ice powers shift it right. Purple dashes do not shift it. Fire sources move right; ice sources move left. **Flow State is the goal:** using ice or fire up brings Kelvin back to Flow, after ~2 seconds of sprinting in all, or at once with a charged shot, and stops there. What he has used stays used until his temperature changes. The power ends with its state, and Flow is the fastest. Death occurs immediately on an endpoint. See movement spec for provisional timing.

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
Title screen: Start, Records, Settings, Music, About the Creator, Quit. **Records** holds level times, speedruns and achievements. Start opens the **world map**, where Kelvin walks between worlds. Each
world opens its own smaller map of levels. Symbols there show what each level is about: platforming, combat, puzzle or boss.
Maps and levels are plain data (`data/worlds.json` and `data/levels/`). The level editor (Build on the title) uses the same format.

## The shape of the game (decided by SpankyMcCracken, 2026-12-23)
1. **Tutorial Island** sits in the middle of the map and comes first. The four worlds around it are hidden in clouds.
2. **The four worlds** open once Tutorial Island is beaten, in any order (the order and "beaten means every level finished" are Claude's
   assumptions).
3. **The floating fortress** comes down from the sky once all four are beaten. It combines every world's key mechanic and everything
   built so far. Its working name is **The Equinox** (Claude's).
4. **The Experimental Arena** rises from the sea only after the fortress is beaten. Its challenges are won by changing the rules: float, bounce, flap.
5. **The endgame is time.** Beating the game adds **Level times** to Records: every level in one list, your time beside SpankyMcCracken's and Claude's,
   with totals for each world and for the whole game. The aim is to beat SpankyMcCracken.

All of it is built: 53 timed levels and 9 bosses in the main game, plus three extra islands with 23 more timed levels: Break the
Targets (7, after one world is beaten), One-Room Riddles (9, after two) and the Experimental Arena (7, after the fortress).

**Settings > Open everything** opens all of it. Whether players should keep it is still open (OPEN_ISSUES R1).
Progress is kept apart from best times, so changing a level or erasing times never locks a world again.

### What each world is about
| World | Focus | Main ideas |
|---|---|---|
| **Frost Citadel** (ice) | Movement, going **down** | Ice slides and long launches, skating, the storm |
| **Ember Sanctum** (fire) | Movement, going **up** | Hot floors: sprinting in Fire State charges the dash, then one huge blast straight up ends in Flow State |
| **Astral Ruins** | Flow State **combat**, close to a bullet hell | Portals with no button: walk in and come out. Shots go through them too, and can hit switches or enemies elsewhere. Some rooms open only when linked enemies are beaten |
| **Luminous Wilds** (jungle) | **Puzzles** | The obvious answer is a trap: burn the vine and the gap can no longer be crossed. Put a fire out with ice before time runs out. Freeze a waterfall to make a wall to climb |
| **The fortress** (The Equinox) | Everything | All four mechanics together, in a fortress where ice and fire are held in balance and it is coming apart |

## Level directions
Levels do not all have to run left to right. A level can go right to left, climb, drop, or turn around partway. Enemies face the
way Kelvin comes from, and the camera should show more of the way ahead. Icefall Bridge is the first that does: down to the right, then down to the left.

## Time trials and ghosts
Every level is timed from the first move to the gate at the end. Falling or dying before the first checkpoint starts the level and its clock over. The player's best run is saved on their computer. It can be:
- **raced:** a see-through Kelvin runs it beside you
- **watched:** at normal, slower or faster speed

Both draw the line he took, in the color of his state, thicker where dash was held, with jumps, dashes and rebounds marked.
SpankyMcCracken's best runs ship with the game once published (`tools/publish_times.py`).
All timed levels use the Blazing speed.

**Claude times:** every level also ships with a run by the test bot, shown as "Claude (a bot)" and never as a person or a creator. It can be
raced and watched like any ghost. The bot plays to finish, not to be fast, but it never hesitates, so it is hard to
beat. After changing a level, make its run again: `RECORD=1 LEVELS=<ids>` with `tests/test_levels.gd`.

**Claude Optimized:** a second run on every level except the arena's, as fast as we know how to be, for showing speed tricks. Claude
and Claude Optimized take turns in one place: the attack button or a click on the name switches the list of levels, and left and
right switch it on a level's own leaderboard. The choice is remembered, and the map and the finish screen follow it.
Achievements about Claude's times mean the usual Claude.

## Speedruns
Records > Speedrun plays one beaten world, or the whole beaten game, back to back.
- One clock counts all play, with falls and restarts. It waits at the start of each level until Kelvin moves.
- The next level starts by itself. Each goal is a split, compared with your best run and with Claude's times.
- The best run is saved. It stops counting when any of its levels change.

## Achievements
Thirty-two, listed in `data/achievements.json`: worlds and bosses beaten, enemies beaten, moves used, levels finished without a fall or without
leaving Flow State, SpankyMcCracken's times beaten (1, 5, every level), Claude times beaten (1, 25, every level) and speedruns. They show in the corner
when won, and erasing times keeps them. "Something We Can't Beat" needs a SpankyMcCracken time on every level, so it cannot be won until they are all set.

## Levels
The worlds and what each is about are in "The shape of the game" above. Frost Citadel is described in FROST_CITADEL.md.
**Every world after the tutorial has ten levels** (decided): four fairly straightforward ones, a combat-focused mini-boss, four harder
ones that mix the world's mechanics, and an epic boss. Bosses must be a real challenge, with clear cues that make them fair.
Stage selection should support independent loading and restarting. Aim for short playable stages at first; every level is also a time trial.

## Milestones
See PRODUCTION_ROADMAP.md, which is the only place milestones are defined.
