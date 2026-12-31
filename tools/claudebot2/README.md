# Claude Optimized
Makes the fastest runs we know how to make. The usual bot (`tools/level_bot.gd`) plays like an average player. This one starts
from a finished run and tries thousands of small changes in the real game, keeping what is faster.

For a new or changed level, from the main folder, with `G="/Applications/Godot.app/Contents/MacOS/Godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s"`:
1. `LEVELS=<id> $G tools/claudebot2/record.gd` lets the usual bot play and keeps its buttons. For a boss, try `TURN_COST=25`, `45`, `90` and `120`, and keep the quickest.
2. Remove the level's old tape from `builds/claudebot2/best`, then `LEVELS=<id> SECONDS=240 $G tools/claudebot2/improve.gd`. Several copies can work side by side.
3. `SHIP=1 LEVELS=<id> $G tools/claudebot2/check.gd` plays it once as a player finds the level, and puts it in the game if it is faster.

For a boss, `LEVELS=<id> SECONDS=150 $G tools/claudebot2/finish.gd` follows a person's run and lets the usual bot finish the fight, because a
fight never repeats exactly. Its tapes go to `builds/claudebot2/finished`: copy one to `best` when it is shorter, polish it with step 2, then try
`FROM=best` with `finish.gd` again. Taking turns works better than either alone.

`WHO=spankymccracken LEVELS=<id> $G tools/claudebot2/rebuild.gd` starts from a person's recorded run instead of step 1.

## The rivals
`LEVELS=<id> SECONDS=40 $G tools/claudebot2/rivals.gd` makes the easier runs of the eight bot rivals. It starts from every finished run in
`builds/claudebot2`, adds the stops a less practiced player makes, and keeps what still finishes. `tools/pack_rivals.gd` puts them in the game.

## Where it stands (2026-12-30)
- 68 of the 70 runs began as SpankyMcCracken's own and were improved. Break the Targets' Tipping Point and The Portal Climb began with the usual bot alone.
- Alone, it is much better than the usual bot but not as fast as a good person: it polishes a route and rarely finds a new one.
- Bosses follow a person's fight and are polished from there. SpankyMcCracken is still ahead on The Imbalance, where following their run is lost when he changes phase, and on Twins.
- Next: let it try different routes, and fight with a plan of its own.
