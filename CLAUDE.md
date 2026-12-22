# Bipolar — coding assistant instructions

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyMcBoodle is the creative studio.

## Studio and credits
Bipolar is a joint project by SpankyMcCracken (PseudoGod) and MinkyBoodle (PawPaw), under their shared creative brand SpankyMcBoodle. MinkyBoodle's original music motivates the initial gameplay/music-video concept. Credit both collaborators; do not infer legal ownership, equity, or formal roles.

## Mission
Create an original 2D elemental platformer that feels great to move in. Do not reproduce third-party game art, characters, level geometry or exact UI. Prioritize core movement and modular test levels over content volume.

## Read before coding
Read GAME_DESIGN.md, MOVEMENT_AND_COMBAT.md, ART_AND_ANIMATION.md, PRODUCTION_ROADMAP.md and BRAND.md (in the Git repository, snapshots live in docs/design/; the Drive 00_Design folder is the master copy). Those specs are version 0.1: agreed direction vs proposed mechanics are identified. Ask SpankyMcCracken about unresolved design choices only when they block an implementation; otherwise make tunable reversible assumptions and document them. Do not treat speculative upgrades as committed.

## Current milestone
Build Level 0, the Thermal Nexus greybox, with a shared player and independent test modules. Start with purple movement and one simple arena. Test movement and collisions before integrating final art. Use separate component for five discrete thermal states; terminal endpoints kill; ice and fire spend toward opposite ends; purple stays central on standard actions. See spec for proposed tap/hold behavior. Preserve input consistency, momentum, jump buffering and coyote time. Rebound targets provide traversal and thermal units.

## Work style
- Use Godot 4.8 stable (pinned). Do not upgrade the engine without SpankyMcCracken's approval. Use small, reviewable commits in a private Git repository. Never write into Drive's live sync folder as the engine project.
- Keep movement/controller, temperature rules, abilities, visual state, target/pickup/hazard logic, and level definitions modular.
- Make tuning values configurable rather than hardcoded. Favor deterministic physics and clear names.
- Add per-mechanic test scenes and regression tests for temperature transitions and collision behavior.
- Only use approved reusable sprites and HUD art. Keep game physics independent of animation and VFX. Do not generate different player sprite scales per level.
- If MCP is configured, scope it to project/editor tasks; verify capabilities before use. No MCP server has been set up yet.
- Record test results, bugs, design decisions and changed files after each milestone. Never claim tests passed if they were not run.

## First implementation request
Create a blank playable side-scrolling test room with runway, jump gap, stair-step platforms, wall-jump shaft and reset. Implement only purple movement initially. Expose tunable parameters and concise controls. Run it, report verification, and wait for SpankyMcCracken's feel feedback before expanding the scope.
