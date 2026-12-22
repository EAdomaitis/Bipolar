# Bipolar — Project Hub
Updated: 2026-12-22

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyMcBoodle is the creative studio.

Bipolar is an original fast-paced 2D pixel-art elemental platformer built around movement, thermal balance, combat, and environmental puzzles. MinkyBoodle's original Mega Man X-inspired track is the intended starting point for the music-driven concept video. The original game itself uses distinct characters, environments, UI and assets.

## Studio and credits
Bipolar is a joint project by SpankyMcCracken (PseudoGod) and MinkyBoodle (PawPaw), under their shared creative brand SpankyMcBoodle. MinkyBoodle's original music motivates the initial gameplay/music-video concept. Credit both collaborators; do not infer legal ownership, equity, or formal roles.

## North star
Make Kelvin so satisfying to control that moving around an empty room is fun. Art and content build upon a foundation of responsive platforming.

## Read first
- GAME_DESIGN.md — agreed concept, forms, temperature rules, level roadmap, unresolved decisions.
- MOVEMENT_AND_COMBAT.md — controls, ability behavior, prototype implementation and playtest criteria.
- ART_AND_ANIMATION.md — visual direction, sprite-sheet specifications, HUD, effects and music-video workflow.
- PRODUCTION_ROADMAP.md — phased development and modular level strategy.
- DECISIONS.md — what has been decided, by whom and why.
- OPEN_ISSUES.md — known contradictions, gaps and unanswered questions.
- ART_REQUESTS.md — the only list of art to make right now.
- ENEMY_DESIGN.md — enemy and boss rules, ideas and open questions.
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
- 05_Brand: SpankyMcBoodle studio-logo drafts and approved brand assets.

Use this Drive folder for portable reference material and shared asset delivery. Keep the live game-engine project and source code in a version-controlled Git repository (recommended: private), not a simultaneously edited Drive-synced engine workspace. Store test builds here. The engine is Godot 4.8 stable (pinned); the local project exists. No MCP server has been configured yet.

## Current status
- **Milestone:** M1, the movement room. Playable. SpankyMcCracken's first playtest was very positive; wall jumps have since been made easier, and more playtesting is under way.
- **Rebound prototype:** on the sling-prototype branch, with neutral targets only. Waiting for SpankyMcCracken's playtest before it joins the main game.
- **Art preview:** the art-preview branch shows Kelvin's run and idle art, the Luminous Wilds scenery, and the rebound prototype with its absorption effect together. Jump, dash and wall poses borrow run frames until K4-K6 are made. SpankyMcCracken still approves the final art.
- **Movement Lab:** 25 sliders inside the game change movement live, with presets and two setups to compare. Default values are starting points, not decisions.
- **Music and glow:** crystals, platform edges, particles, the moon and dash trails react to any WAV, MP3 or OGG song. This is visual only and never affects movement.
- **Game project:** Godot 4.8, in Git, with a private GitHub repository at github.com/EAdomaitis/Bipolar. Kelvin is a code-drawn placeholder.
- **Art:** K1, Kelvin's base pose, is approved for now. The run and idle drafts wait for SpankyMcCracken's approval. The overnight batch, N1-N8, is done. The Luminous Wilds scenery, W1-W5, is done and waits for their approval. See ART_REQUESTS.md.
- **Reference art:** three character sheets and six concept screens. Their temperature meters are outdated; use 01_Art/UI/Kelvin_Thermal_Meter_Master_v01.png.
