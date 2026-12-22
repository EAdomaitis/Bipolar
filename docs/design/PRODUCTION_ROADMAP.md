# Bipolar — Production Roadmap
Version 0.1 | 2026-12-21

## Phase 0 — Lock direction (now)
- Correct studio credits: SpankyMcCracken and MinkyBoodle, collectively SpankyMcBoodle. Approve the joint mascot/logo before final splash screens.
- Consolidate design specs and character art in a shared Drive folder.
- Finalize the five-point HUD and single standard silhouette.
- Choose intended resolution, sprite pixel density and pivot; prototype a tiny sprite batch rather than mass-generating assets.

## Phase 1 — Playable movement lab (next)
Engine: Godot 4.8 stable (pinned) for a focused 2D prototype. No final art required. Set up private Git repository, install Godot on main dev machine and pin version. Open project's folder in Claude Code with CLAUDE.md and Markdown design references. Test controls in a greybox runway / platform / wall shaft. Use a simple collision rectangle and placeholder sprite.
- Run, jump, variable height, coyote time, buffer, wall jump, ground/air dash, momentum.
- Debug physics sliders, instantaneous reset, consistent frame rate.
- Validate feel with SpankyMcCracken playtesting; tune until movement is fun.
- Add purple blast and charged blast; five discrete temperature nodes and death states.
- Add fire/ice abilities, tap/hold costs, pickups, target drones and rebound; verify unit transitions.
- Load individual test modules as separate scenes from a minimal stage selector. Use a shared player controller and configurable level data.

MCP is optional: use Claude Code's normal local project and terminal capabilities first. Add a vetted Godot-compatible MCP bridge only when it demonstrably improves editor tasks, scene inspection, capture, or running the project. Verify compatibility with the pinned Godot version, permissions, source, and available tools before granting access. No MCP server chosen or installed yet.

## Phase 2 — Asset pilot and integration
- Validate a few purple sprite clips, then repeat for ice/fire with common timing and anchors.
- Artify test arena with approved tile sets and separate parallax layers.
- Integrate single temperature meter, three portraits, marker, labels.
- Add reusable projectile, dreamlike glow and environment interactions.

## Phase 3 — First playable stage
Ember Sanctum: short stage on the selection screen. Introduce heat, flamethrower and thermal shifts. Iterate one full section at a time. Frost Citadel follows when movement and thermal actions work reliably.

## Phase 4 — Music-driven vertical slice
Animate the strongest moments from actual gameplay or clean engine/ComfyUI compositing. Keep UI, sprites, background, emissive masks and FX independent for TouchDesigner. Use the original track as a timing/design source; confirm music file and permission before distributing.

## Phase 5 — Expansion
Luminous Wilds, Astral Ruins; optional extra thermal states, Overdrive and additional movement unlocks. Test existing stage compatibility before adding new content.

## Technical architecture (proposed)
Shared Player scene; Temperature component/state; Movement controller; Ability definitions; Rebound target interface; Hazard and Pickup data; HUD scene; Level loader; test rooms and campaign modules. Keep collisions independent from art and use reusable scene resources. Store engine files in Git; Drive is the asset and documentation exchange. Commit small tested changes. Avoid simultaneous automated edits across machines.

## Links
Godot sprite animation: https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html
Godot tilesets: https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html
Claude Code project access and MCP: https://code.claude.com/docs/en/how-claude-code-works
