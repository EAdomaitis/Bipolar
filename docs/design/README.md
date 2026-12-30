# Bipolar — Project Hub
Updated: 2026-12-28

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyLabs is the studio.

Bipolar is an original fast-paced 2D pixel-art elemental platformer built around movement, thermal balance, combat, and environmental puzzles. MinkyBoodle's original Mega Man X-inspired track is the intended starting point for the music-driven concept video. The original game itself uses distinct characters, environments, UI and assets.

## Studio and credits
Bipolar is a game by SpankyMcCracken (PseudoGod), released under the studio name SpankyLabs. The music is by MinkyBoodle (PawPaw), whose original music motivated the first gameplay/music-video concept. Always credit it that way: game by SpankyMcCracken, music by MinkyBoodle, never a joint project. Do not infer legal ownership, equity, or formal roles.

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
- RELEASE_PLAN.md — where the game is published, hosting and what is left to do.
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
- 06_ProgressUpdatesForSocials: progress clips, post drafts, Reddit posts and SpankyMcCracken's own recordings.
- 07_MakingOfFootage: photos and films of how the game was made.
- 08_Marketing: the trailer, the current shorts (Best_Trailers and Shorts) and the campaign notes.

Use this Drive folder for portable reference material and shared asset delivery. Keep the live game-engine project and source code in a version-controlled Git repository, not a simultaneously edited Drive-synced engine workspace. The engine is Godot 4.8 stable (pinned). No MCP server has been configured.

## Current status (2026-12-28): version 1.0
- **Live:** spankylabs.com/play, free, in the browser, on computers and phones.
- **The main game:** Tutorial Island, four worlds of ten levels, and The Equinox. 53 timed levels and nine bosses.
- **Extra islands:** Break the Targets (7 rooms), One-Room Riddles (9) and the Experimental Arena (7 challenges won by changing the rules, and two free-play rooms).
- **Racing:** every level is timed, with ghosts, Claude's times and speedruns. Online leaderboards cover everything except the arena.
- **Build:** a level editor, with levels shared by code or online.
- **Also in:** 32 achievements, 44 sounds, nine songs, touch controls, controller support and Google sign-in to keep progress.
- **Not in 1.0:** pickups, and building levels by touch.
- **Code:** Godot 4.8, public at github.com/EAdomaitis/Bipolar since 2026-12-28. SpankyMcCracken opens only the main folder.
- **Still to decide:** OPEN_ISSUES.md.
