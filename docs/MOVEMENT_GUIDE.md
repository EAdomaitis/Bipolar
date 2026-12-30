# Movement guide

Measured in the real game by `tools/claudebot2/lab.gd`, which plays thousands of button timings. 60 steps make a second. These are the best timings the lab has tried so far, not proof that nothing is faster.

## Skating
**Jump, tap dash right after, land, jump again.** This is how SpankyMcCracken moves: in 453 of their 847 recorded jumps, a dash follows within 0.15 seconds.

| 1,850 pixels of level ground | Time |
|---|---|
| Run | 7.7 s |
| Hold dash (sprint) | 5.0 s |
| Skate | 3.8 s |

- Best rhythm found: dash 3 steps (0.05 s) after the jump, and jump again every 20 steps (a third of a second). SpankyMcCracken's usual rhythm is 24 steps.
- Dashing first and jumping out of it is as fast on level ground (227 steps against 226).

**Over water in Ice State, skating uses none of the ice.** The dash itself is free, and only holding it costs energy. Across 1,500 pixels of water, holding dash ran out of ice and fell in. Skating crossed with a full bar.

## Ice slides
- Jump right at the end of the slide. It saves 0.37 seconds over the next 1,600 pixels.
- The window is 13 steps long (0.22 s), from 7 steps before the end to 5 steps after.
- Too early is worse than not jumping: 8 steps before the end lost up to 1.4 seconds against a good jump.

## Wall jumps
Best time between jumps, by how far apart the walls are, to climb 700 pixels:

| Gap | Jump every | Time |
|---|---|---|
| 48 | 7 steps | 2.2 s |
| 64 | 11 steps | 2.6 s |
| 80 | 16 steps | 3.6 s |
| 96 | 14 steps, with dashes | 3.6 s |
| 128 to 200 | 7 to 10 steps, with dashes | 4.1 to 4.4 s |

One wall alone: a full jump every 24 steps, 6.2 s.

## Turning around
Dash the moment you turn. It saves a quarter of a second over 300 pixels.

## Not measured yet
Steam vents (the lab's own test room is wrong), rebound chains, and fights.

## The portal launch
Dash at a portal and jump just before it. Leaving a sideways portal at 300 or faster keeps his speed and direction for a third of a second, so he comes out climbing.
- At best about 240 up and 260 across. A plain jump is about 72 up, and walking in with a jump gives 66.
- The later the jump, the higher: jump about 2 to 5 steps before the portal. Each step earlier loses about 16.
- It is the same in Flow, Ice and Fire State.
