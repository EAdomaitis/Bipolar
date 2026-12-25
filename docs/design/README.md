# Bipolar — Project Hub
Updated: 2026-12-22

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyLabs is the studio.

Bipolar is an original fast-paced 2D pixel-art elemental platformer built around movement, thermal balance, combat, and environmental puzzles. MinkyBoodle's original Mega Man X-inspired track is the intended starting point for the music-driven concept video. The original game itself uses distinct characters, environments, UI and assets.

## Studio and credits
Bipolar is a joint project by SpankyMcCracken (PseudoGod) and MinkyBoodle (PawPaw), released under the studio name SpankyLabs. MinkyBoodle's original music motivates the initial gameplay/music-video concept. Credit both collaborators; do not infer legal ownership, equity, or formal roles.

## North star
Make Kelvin so satisfying to control that moving around an empty room is fun. Art and content build upon a foundation of responsive platforming.

## Read first
- GAME_DESIGN.md — agreed concept, states, temperature rules, level roadmap, unresolved decisions.
- MOVEMENT_AND_COMBAT.md — controls, ability behavior, prototype implementation and playtest criteria.
- ART_AND_ANIMATION.md — visual direction, sprite-sheet specifications, HUD, effects and music-video workflow.
- PRODUCTION_ROADMAP.md — phased development and modular level strategy.
- DECISIONS.md — what has been decided, by whom and why.
- OPEN_ISSUES.md — known contradictions, gaps and unanswered questions.
- ART_REQUESTS.md — the only list of art to make right now.
- ENEMY_DESIGN.md — enemy and boss rules, ideas and open questions.
- FROST_CITADEL.md — the ice world: its ten levels, enemies, traps and bosses.
- BRAND.md — studio identity, credits, mascot and usage guidance.
- CLAUDE.md — concise instructions for coding assistants; copy to the actual repository root.

## For any AI joining the project
1. Read Current status below, then DECISIONS.md and OPEN_ISSUES.md. Read other docs as the task needs.
2. Do not edit these docs or treat your own suggestions as decided. Put suggestions in one new file in 00_Design/Inbox, named YYYY-MM-DD_topic.md. If you cannot save to Drive, give SpankyMcCracken the text instead.
3. Save art drafts directly to 01_Art/Sprites/Drafts if you can. If not, say so clearly; never claim a file was saved without checking.
4. Claude reads the Inbox and Drafts folders, and updates the docs after SpankyMcCracken decides. Git keeps every version, and this Drive folder holds the latest published copy.

## Drive organization
- 00_Design: project specs, design decisions and handoff.
- 01_Art: Character_References, Concept_Screens, Logo, UI, Sprites, Tilesets, VFX.
- 02_Audio: original music, sound effects, timing maps.
- 03_Animation: ComfyUI workflows, music video scenes, transparent effects and renders.
- 04_Builds: distributable playtest builds and patch notes.
- 05_Brand: SpankyLabs studio-logo drafts and approved brand assets.

Use this Drive folder for portable reference material and shared asset delivery. Keep the live game-engine project and source code in a version-controlled Git repository (recommended: private), not a simultaneously edited Drive-synced engine workspace. Store test builds here. The engine is Godot 4.8 stable (pinned); the local project exists. No MCP server has been configured yet.

## Current status (2026-12-23)
- **Playable:** title screen, world map, Tutorial Island with six timed levels, and the Experimental Arena with every slider. Settings and About the Creator work.
- **Kelvin:** run, jump, wall jump, dash, sprint, rebound and quick shots, in Ice, Flow and Fire State. SpankyMcCracken likes how the movement feels; the newest levels and shots still need their playtest.
- **Temperature:** the bar, both deaths, both dashes, water, ice walls, thorns, moths, and hot and cold rooms.
- **Enemies:** one, the flame drone, which is also a puzzle tool.
- **Time trials:** every level is timed, with ghosts and route lines. No creator times are published yet.
- **Art:** all four worlds, Kelvin's moves, his three states, the moth and the drone are approved. The richer lighting and reflections are approved too. The new music reaction waits for feedback.
- **Sound:** a first set of 25 effects, not yet judged by ear.
- **Built 2026-12-24, waiting for feedback:** all four worlds, the fortress, nine bosses, speedruns, achievements, and the level editor (Build on the title).
- **Touch controls (built 2026-12-25):** buttons on the screen for phones and tablets, held sideways. SpankyMcCracken tried them on a real phone and says the game plays well.
- **Not started:** pickups, and a place to browse levels other people made.
- **Game project:** Godot 4.8, in Git, with a private GitHub repository at github.com/EAdomaitis/Bipolar. SpankyMcCracken opens only the main folder.
