# Claude Optimized
Makes the fastest runs we know how to make. The usual bot (`tools/level_bot.gd`) plays like an average player. This one starts
from a finished run and tries thousands of small changes in the real game, keeping what is faster.

For a new or changed level, from the main folder, with `G="/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s"`:
1. `LEVELS=<id> $G tools/claudebot2/record.gd` lets the usual bot play and keeps its buttons. For a boss, try `TURN_COST=25`, `45`, `90` and `120`, and keep the quickest.
2. Remove the level's old tape from `builds/claudebot2/best`, then `LEVELS=<id> SECONDS=240 $G tools/claudebot2/improve.gd`. Several copies can work side by side.
3. `SHIP=1 LEVELS=<id> $G tools/claudebot2/check.gd` plays it once as a player finds the level, and puts it in the game if it is faster.

`WHO=spankymccracken LEVELS=<id> $G tools/claudebot2/rebuild.gd` starts from a person's recorded run instead of step 1.

## Where it stands (2026-12-29)
- 64 of the 69 runs began as SpankyMcCracken's own and were improved. Five began with the usual bot alone.
- Alone, it is much better than the usual bot but not as fast as a good person: it polishes a route and rarely finds a new one.
- Bosses are its weakest part. Next: let it try different routes, and fight with a plan.
