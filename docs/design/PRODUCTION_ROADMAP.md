# Bipolar — Production Roadmap
Version 0.1 | 2026-12-21

## The bar
Bipolar aims to be the greatest 2D platformer ever made. That is earned through feel, so
each milestone ends with SpankyMcCracken playing it. If it is not fun yet, we keep tuning
before adding more.

## Milestones

### M1. Movement room (next)
Kelvin as a plain rectangle in a simple room: run, jump, wall slide and jump, dash, sprint,
instant reset and live tuning controls.
**Done when:** moving around an empty room is fun.

### M2. Rebound
Launch off floating targets, then off moving projectiles. Neutral targets first, so the
launch feels right before temperature is involved.
**Done when:** chaining rebounds feels great and players can tell what they can grab.

### M3. Temperature
The five-step meter, both death states, Ice and Fire dashes, pickups, and rebounds that
absorb an element.
**Started early** on 2026-12-22 at SpankyMcCracken's request. Built: the bar, both deaths, both dashes, water,
ice walls, moths, and hot and cold rooms. Still to do: pickups.
**Done when:** players understand why their temperature changed, and why they died.

### M4. Combat
Quick shots, and one drone enemy that is also a puzzle tool.
**Started early** on 2026-12-22 at SpankyMcCracken's request. Built: shots, the flame drone and
thorn puzzles, and a first set of sounds. Still to do: more enemies.
**Done when:** enemies are useful for movement as well as worth fighting.

### M5. One finished level
Ember Sanctum, short and fully polished, with final art, sound and HUD. This is also the
source for the music video, using MinkyBoodle's track.
**Done when:** a new player finishes it and wants to play again.

### M6. Level editor
Build, play and share levels inside the game.
**Built** on 2026-12-24, waiting for feedback: every ground piece, danger, puzzle, enemy and boss, undo, trying a level
from any point, and sharing by code. Mouse and keyboard only. Still to do: a place to find other people's levels, and touch.
**Done when:** a new player can make and share a small level without help.

### M7. More levels and community content
Frost Citadel, Luminous Wilds and Astral Ruins, made with the editor. Then upgrades such as
the seven-step meter and Overdrive, and community-made enemies, power-ups and art styles.

### Built early at SpankyMcCracken's request (2026-12-23)
Title screen, world map, Tutorial Island, settings, About the Creator, and time trials with ghosts. Charged attacks, and the first two
levels of Frost Citadel (FROST_CITADEL.md).

On 2026-12-24 SpankyMcCracken asked for the complete game to test: all four worlds, the fortress, nine bosses, speedruns, Claude times
and achievements. All of it is built and a bot can finish every level. **Next:** play it, judge the feel, and set creator times.
Until that is done it is a test version, not v1.0.

See RELEASE_PLAN.md for where and how the game goes public.

## Later ideas
- **Break the Targets** (SpankyMcCracken, 2026-12-24). A mode that unlocks after beating the game: break every target as fast
  as you can. Suggested: small rooms with about ten targets each, using the timers and ghosts there already are, and all three
  charged shots. Needed first: targets that break and are counted. Today's targets only burst a shot.

## Checkpoints and updates
| When | Git | Social post |
|---|---|---|
| A change works and its tests pass | Commit and upload | None |
| A build is ready to playtest | Put it on main and tag it `playtest-YYYY-MM-DD`, so we can always go back to it | Draft only if there is something new to see |
| SpankyMcCracken approves a milestone | Tag it `m1`, `m2` and so on | Always draft one |
| A big first: first music video, public repo, first player-made level | Tag it | Always draft one |

- SpankyMcCracken opens one folder, the main one. Anything ready to see goes there, even if it
  is not approved yet; only the `m1`, `m2` tags mean approved. Claude tries unfinished
  experiments elsewhere first.
- Claude writes drafts in 06_ProgressUpdatesForSocials/Drafts, one dated folder each, with the
  text and pictures or a clip. SpankyMcCracken reviews and posts them. Claude never posts.
- Aim for one post a week at most, so each one shows real progress.
- Use creator names only. Check pictures and clips for private details first. Post
  MinkyBoodle's music only with his OK.

## Art alongside the milestones
ART_REQUESTS.md lists what to make now. Test Kelvin's sprites in the game during M1. Make
level art only after that level's layout works with plain shapes. The exception is reusable
scenery for the four worlds, which can dress any room. It settles the game's look early and does
not change the order of the levels.

## Tools
Engine: Godot 4.8 stable (pinned). An MCP bridge to Godot is optional and none is
installed; add one only if it clearly helps, after checking its source and permissions.

## Technical architecture (proposed)
Shared Player scene; Temperature component/state; Movement controller; Ability definitions; Rebound target interface; Hazard and Pickup data; HUD scene; Level loader; test rooms and campaign modules. Keep collisions independent from art and use reusable scene resources. Store engine files in Git; Drive is the asset and documentation exchange. Commit small tested changes. Avoid simultaneous automated edits across machines.

## Links
Godot sprite animation: https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html
Godot tilesets: https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html
Claude Code project access and MCP: https://code.claude.com/docs/en/how-claude-code-works
