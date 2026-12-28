# Bipolar — Production Roadmap
Version 1.0 | 2026-12-28

## The bar
Bipolar aims to be the greatest 2D platformer ever made. That is earned through feel, so
each milestone ends with SpankyMcCracken playing it. If it is not fun yet, we keep tuning
before adding more.

## Milestones
| Milestone | Status |
|---|---|
| **M1. Movement room:** run, jump, wall jump, dash, sprint, live tuning | Built. SpankyMcCracken likes how it feels |
| **M2. Rebound:** launching off targets, moths and shots | Built |
| **M3. Temperature:** the bar, both deaths, the Ice and Fire dashes, water, ice walls, hot and cold rooms | Built. Pickups were left out of 1.0 |
| **M4. Combat:** quick and charged shots, enemies that help you move | Built |
| **M5. One finished level** | Passed by: every world is finished |
| **M6. Level editor:** build, play and share levels | Built. Levels are shared by code and online. Building by touch is not possible yet |
| **M7. More levels** | Built: four worlds, The Equinox, nine bosses, three extra islands |

**Version 1.0 (2026-12-28):** SpankyMcCracken called the game ready. It is live at spankylabs.com/play. See RELEASE_PLAN.md.

## After 1.0
Nothing here is promised. Ideas that were left out so far:
- Pickups, and the seven-step meter with deep ice and inferno states.
- Building levels by touch, and an AI helper inside the editor (OPEN_ISSUES E2).
- Enemies, power-ups and art styles made by the community.

## Later ideas
- **Break the Targets** (SpankyMcCracken). **Built**, now with seven rooms. Next, if it is fun: more rooms.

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
