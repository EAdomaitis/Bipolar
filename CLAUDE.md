# Bipolar — coding assistant instructions

**Naming:** Bipolar is the game title; Kelvin is the protagonist; SpankyLabs is the studio.

## Studio and credits
Bipolar is a game by SpankyMcCracken (PseudoGod), released under the studio name SpankyLabs. The music is by MinkyBoodle (PawPaw), whose original music motivated the first gameplay/music-video concept. Always credit it that way: game by SpankyMcCracken, music by MinkyBoodle, never a joint project. Do not infer legal ownership, equity, or formal roles.

## Mission
Create an original 2D elemental platformer that feels great to move in. Do not reproduce third-party game art, characters, level geometry or exact UI. Prioritize core movement and modular test levels over content volume.

## Read before coding
Read GAME_DESIGN.md, MOVEMENT_AND_COMBAT.md, ART_AND_ANIMATION.md, PRODUCTION_ROADMAP.md, DECISIONS.md, OPEN_ISSUES.md, FROST_CITADEL.md, BRAND.md and RELEASE_PLAN.md. In the Git repository they are in docs/design/. Those specs describe version 1.0: agreed direction vs proposed mechanics are identified. Ask SpankyMcCracken about unresolved design choices only when they block an implementation; otherwise make tunable reversible assumptions and document them. Do not treat speculative upgrades as committed.

## Current milestone
Version 1.0 (2026-12-28). SpankyMcCracken called the game ready, and it is live at spankylabs.com/play. Built: Tutorial Island, four worlds, The Equinox, nine bosses, Break the Targets, One-Room Riddles, the Experimental Arena's challenges, speedruns, ghosts, Claude times, online leaderboards, achievements and the level editor. Pickups are not in it. What is still open is in OPEN_ISSUES.md. Fix problems and polish before adding anything new. Preserve input consistency, momentum, jump buffering and coyote time. The game opens on the title; levels are listed in `data/worlds.json`.

## Work style
- Use Godot 4.8 stable (pinned). Do not upgrade the engine without SpankyMcCracken's approval. Use small, reviewable commits in the Git repository. It is public since 2026-12-28, so never commit anything private. Never write into Drive's live sync folder as the engine project.
- Keep movement/controller, temperature rules, abilities, visual state, target/pickup/hazard logic, and level definitions modular.
- The level editor and the game share one format: store levels as plain data (tiles, objects and settings) that can never contain or run code. Keep each move, enemy and power-up self-contained so new ones can be added without editing the others.
- Make tuning values configurable rather than hardcoded. Favor deterministic physics and clear names.
- Add per-mechanic test scenes and regression tests for temperature transitions and collision behavior.
- Only use approved reusable sprites and HUD art. Keep game physics independent of animation and VFX. Do not generate different player sprite scales per level.
- If MCP is configured, scope it to project/editor tasks; verify capabilities before use. No MCP server has been set up yet.
- Docs: Git holds the history and Drive's 00_Design folder is the published copy. Before editing, compare the two and bring in any changes made in Drive. Then edit in Git, log decisions in DECISIONS.md, copy the changed docs to Drive and confirm they match. CLAUDE.md lives at the repository root.
- SpankyMcCracken opens only the main folder. Put anything ready to see on main, and say which menu, level or key shows it.
- Follow "Checkpoints and updates" in PRODUCTION_ROADMAP.md for Git tags and social post drafts. Never post or publish a draft.
- Record test results, bugs, design decisions and changed files after each milestone. Never claim tests passed if they were not run.
- Run the movement tests after any movement change: `/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_movement.gd`, and the same with `tests/test_rebound.gd`. Run `tests/test_scenery.gd` after any level or art change, `tests/test_states.gd` after any change to Kelvin's art or states, and `tests/test_temperature.gd` after any change to temperature, dashes, water, ice walls or moths, `tests/test_flow.gd` after any change to music reaction, glow or plants, `tests/test_sounds.gd` after any change to sounds or visual effects, `tests/test_combat.gd` after any change to attacks, enemies or damage, `tests/test_game.gd` after any change to menus, maps, the timer or ghosts, `tests/test_touch.gd` after any change to menus, the map or the on-screen buttons, `tests/test_slides.gd` after any change to slides or movement, `tests/test_pieces.gd` after any change to traps, puzzle pieces or enemies, `tests/test_bosses.gd` after any change to bosses (`BOSSES=a,b` for some), `tests/test_cheese.gd` after any change to bosses, damage or shots (mindless players must not win; `BOSSES=a,b` for some), `tests/test_editor.gd` after any change to the level editor, level data, records or a new piece or enemy, and `tests/test_levels.gd` (a bot finishes every timed level, `LEVELS=a,b` for some) after any change to levels or movement.
- Most levels after the tutorial are made by `tools/worlds/<world>.py` with `tools/level_kit.py` (`PYTHONPATH=tools python3 tools/worlds/ember.py`). Change the script, not the JSON. After a level changes, record its Claude time again with `RECORD=1 LEVELS=<ids>` and `tests/test_levels.gd`.
- `tools/video/` films the game and cuts vertical videos to the beat (see its README). Its films, songs and settings are in `builds/video_library/`, never in Git. It never posts.
- Run `tests/test_online.gd` after any change to leaderboards, names, sharing or the online files. Tests never talk to the real server. Run `tests/test_saves.gd` after any change to Google sign-in, online saves, play counts or anything that saves progress. A new kind of saved progress also needs a part in `scripts/online/save_data.gd`.
- After adding a part to the editor, write the AI's level guide again with `tools/level_guide.gd` and copy it to the website.
- The bot must never flip left and right. `tests/test_levels.gd` prints how many flips it held back in each level: a high number means two of its rules are fighting, so fix the rule. `TURN_COST=90` or `120` tries a steadier fighter when a boss time gets slower, and `25` a quicker one. The Astronomer, The Imbalance and the Magma Wyrm are recorded with 25, and Storm Front and the Rootmother with 90. The Astronomer needs it: with the usual 45 the bot loses.
- The Minotaur's ice pillars are drawn by `tools/build_ledges.py`; a new pillar size needs a picture there and in `BriefBlocks.SIZES`.
- Kelvin's cracks, his frozen death and his shattering are made by `tools/build_breaks.py`. Run it again after any change to his sprite sheets, or the cracks will not fit him.
- Claude Optimized's runs are made by `tools/claudebot2` (see its README). After a level changes, make that run again too, or `tests/test_game.gd` fails.
- One-screen puzzle rooms are made by `tools/worlds/puzzles.py`. The bot solves them in `tools/level_bot.gd`.
- The arena's challenges are made by `tools/worlds/arena.py`. Run `tests/test_dials.gd` after any change to them, to the dials, or to `MovementTuning.EXPERIMENTS`: a quick bot must not finish any of them on the usual settings. New settings go in `EXPERIMENTS`, never in `SPECS`, which would clear every saved time.
- Version 2.0 tries live on The Far Side (`next` in `data/worlds.json`), made by `tools/worlds/climb.py`. Its levels are `is_local` until they are finished. A world marked `"in_progress": true` there shows only when the game is run from the project, never in a released build. Every unfinished world needs it.
- Target rooms are made by `tools/worlds/targets.py`, and the bot's way through them is in `tools/level_bot.gd`.
- A new piece or enemy also needs an entry in `scripts/editor/level_parts.gd`, so players can build with it. `tests/test_editor.gd` fails without one.
- An enemy or piece lists every sheet it can show in `pictures()`, so it loads before the level starts. `tests/test_levels.gd` fails when one loads during play.
- Tests and tools must never write to the player's own files in `user://`; point the save paths somewhere else, as `tests/test_game.gd` does.
- Test windows make no sound: use `--audio-driver Dummy`, and `tools/quiet_server.py` for the browser version.
- `tools/build_web.sh` makes the browser version in `builds/web` (never committed). Only the first song in `data/music.json` is built in; the others are packed beside it and download when needed, so a new song also goes in `exclude_filter` in `export_presets.cfg`. Browser-only differences check `OS.has_feature("web")`. The song is played by the browser itself (`scripts/music/browser_song.gd`), and `tools/calm_audio.py` and `tools/steady_memory.py` change Godot's exported code (sound, and the graphics lists that once filled the browser's memory); they stop the build if a new Godot version no longer matches.
- Before each release, run `tools/fetch_creator_times.gd` to put SpankyMcCracken's newest leaderboard runs into the game, and commit what changed.
- Putting a web build live: `python3 tools/host_files.py <copy of builds/web> builds/files https://files.spankylabs.com` on a copy, then `sh tools/upload_files.sh` (Cloudflare R2, bucket `bipolar-files`; needs `npx wrangler login --device` once, which SpankyMcCracken approves), and only then the small `index.*` files to the website. The website keeps one older full copy of the game (`play/game/index.pck`, `index.wasm`, `songs/`) for players who cannot reach the file host: do not delete it, and replace it only when the Godot version changes or the save format does. Never overwrite a file on the file host; each build gets its own folder.
- Songs live in `songs/` and are never committed to Git. Every song needs an artist in `data/music.json`, marked `person` or `ai`, and a `bpm`, `first_beat` and `accents` so the world moves to its beat.
- Changing a level file or the Blazing preset clears every record for it, so say so when it happens.
- The world map hides worlds until earlier ones are beaten (`"after"` in `data/worlds.json`, rules in `scripts/game/progress.gd`). Settings > Open everything shows them all while building.
- Kelvin has states, not forms or modes: Ice State, Flow State (purple) and Fire State
