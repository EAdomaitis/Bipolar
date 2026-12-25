# Frost Citadel: the ice world
Updated: 2026-12-24

The first full world. SpankyMcCracken set its shape: ten levels, a combat mini-boss at 5, harder mixes at 6 to 9, and a
giant minotaur at 10. **All ten levels are built** (2026-12-24). The details are Claude's and wait for feel feedback.

**Direction (decided):** this world is about movement and mostly goes **down**: slopes, slides and long launches.

**The idea of the world:** ice is a tool before it is a danger. You freeze things to stand on them, and the cold itself
can be useful. Only some levels are cold rooms, and those are easy to spot: frost on the edges of the screen, a blue
tint and thick snow. The rest are ordinary air.

## Pieces
| Piece | What it does | Status |
|---|---|---|
| **Warden** | A robot that hovers in place. Plates on its left and right stop every shot, flame and dash. It cannot be rebounded. Ice that arrives on a slant freezes it for 6 seconds, and then you can stand on it | Built, with its own art |
| **Frost vent** | A grate that blows cold on a steady beat, with a hiss and a glow half a second before. A blast cools you one step: a trap when you are cold, a free way into Ice State when you are not | Built |
| **Ice shard** | The Ice State charge. It bursts on whatever it hits, and four pieces fly out diagonally | Built |
| **Icicles** | Hang from the ceiling, shake for half a second when you pass, then drop. A shot drops them early. Once stuck in the floor they are a step | Built |
| **Cracking ice** | A floor that breaks shortly after you land on it, and grows back | Built |
| **Mirror block** | A shard that hits it leaves again at a right angle | Built |
| **Snow hopper** | A small animal in a snow shell. It leaps at where you were. Fire melts the shell, and then it can be rebounded | Built |
| **Frost lancer** | A robot that aims a thin blue line, waits, then fires an icicle along it. The icicle can be rebounded | Built |
| **Ice slide** | Water running down a 45 degree slope. In Ice State it freezes under Kelvin and he slides, faster and faster. The lip at the bottom launches him, and jumping right at the lip sends him about a third farther. In other states he wades slowly, up or down | Built, with its own art. Used in Icefall Bridge, with a practice room beside the arena. SpankyMcCracken's idea |
| **Fire lantern** | A big live fire in an iron bowl. Touching it heats you one step, then it takes time to burn again | Built |

## Ten levels
| # | Level | Focus | Cold? | What it is about |
|---|---|---|---|---|
| 1 | **The Frozen Gate** | Platforming | No | Vents on a beat, a skate across water, a climb past a vent, a chain of moths |
| 2 | **The Warden's Gap** | Puzzle | No | A warden over a gap too wide to jump. Rebound up to a ledge, burst the ice on the red target to freeze it, use it as a step. Then one shot has to freeze two |
| 3 | **The Cold Barracks** | Combat | No | Rooms of drones, hoppers and lancers. Freeze one to reach the others |
| 4 | **Icefall Bridge** | Platforming | **Yes** | The first storm, and four ice slides down a mountain: two right, two left. The storm gives you Ice State, the slides need it, and a dash saves you from freezing. A perfect jump off the second slide reaches a high road.  |
| 5 | **The Gatekeeper** | Mini-boss | No | See below |
| 6 | **Hall of Slants** | Puzzle | No | Bounce shots off slanted mirrors to open doors. The first is a ramp: shoot, run up it and jump through as the door opens |
| 7 | **Avalanche** | Platforming | **Yes** | A wall of snow follows you over cracking ice. Never stop |
| 8 | **The Stolen Forge** | Combat | **Yes**, until the slide | Hoppers and lancers between fire lanterns. Reach the next flame before the cold wins |
| 9 | **The Long Dark** | Puzzle | **Yes** | Everything together while the storm cools you. Vents and lanterns decide your state |
| 10 | **The Minotaur** | Boss | From phase 2 | See below |

## The Gatekeeper (level 5)
A warden the size of a door, in a small square room. It teaches the two things the last boss needs: reading a warning, and
hitting from the right side.
- **Its plates turn.** They cover left and right, then top and bottom. The open sides glow before each turn.
- **You never need to attack upward,** because every shot Kelvin has flies level (SpankyMcCracken asked). Plates on the top and
  bottom leave its sides open: shoot it. Plates on its sides stop every level shot. Then you dodge and wait, or burst an ice
  shard above or below it, so that a slanted piece gets in. Waiting is always enough to win. The shard is the faster way.
- **It attacks in three ways,** each with its own color and sound beforehand: a floor sweep (jump), an icicle fan (stand in
  the gap between), and a charge across the room (climb a wall).
- **After a charge it is stuck in the wall for two seconds.** That is the big opening.
- Below half health two vents switch on, so the safe floor changes on a beat.

## The Minotaur (level 10)
**Decided by SpankyMcCracken:** a giant minotaur of ice with glowing neon blue eyes. He charges up blizzard winds in his
hand. Only fire hurts him. His attacks make the platforms that lead up to a source of fire. Staying in Fire State is the challenge.

**His look:** minotaur_v01.png in 01_Art/Explorations, about six times as tall as Kelvin. SpankyMcCracken approved it.
Watch his eye, his raised hand and the ice on his chest: warning, attack and weak spot.
His poses, his damage and his blue fire look are approved too (2026-12-24).

**Glow (decided by SpankyMcCracken):** the neon parts of a boss pulse to the beat, the way the ground's edge does. On him that
is his eyes, the cracks in his body and the blue fire. A warning always outshines the beat, so the two are never confused.

**Why it is hard:** sprinting burns your fire away, and a charged flame spends it all at once, so the strongest moves cost you your
weapon. Dodge by tapping dash, jumping and wall jumping. Small fire shots are free, so once you are hot you can keep hurting him
for as long as you stay clean. Taking fire twice overheats you, so you cannot store it.

**The loop** (*proposed from here on*)
1. He attacks. Each blast leaves ice behind: a wave becomes steps, and a wall of wind becomes a tall pillar.
2. Climb the ice to the lantern above his shoulder. Now you are in Fire State.
3. Use the flamethrower on his chest. His ice cracks and glows orange where he is hurt.
4. A hit or a dash cools you, and the lantern needs about ten seconds to relight. Dodge, and climb again.

**His attacks and their warnings.** One look, one sound and one safe answer each, always the same:
| Attack | Warning | Answer | Leaves behind |
|---|---|---|---|
| Low blizzard | Palm down, snow gathers at the floor, eyes narrow, 1.0 s | Jump, or be on any ledge | A row of low steps |
| High blizzard | Palm raised, snow gathers above, 1.0 s | Stay low | An overhang to stand on |
| Hoof stomp | Lifts one leg, dust falls from the ceiling, 0.8 s | Be in the air | Icicles stuck in the floor |
| Horn charge | Scrapes the floor twice, eyes flare, 1.2 s | Wall jump over him | A broken wall, and he is stunned for 2 s |

**Three phases**
1. **Calm air.** One attack at a time, long pauses. You learn each warning.
2. **The storm starts.** The room turns cold, so Fire State fades by itself unless you keep hitting. Attacks come in pairs.
3. **His ice is mostly gone,** blue fire shows underneath, and the floor starts to crack. Shorter pauses, but the same warnings.

**Keeping it fair**
- A hit always costs exactly one temperature step, never more.
- No attack starts off screen, and two warnings never overlap in phase 1.
- Fire heats you once, then the lantern goes out, so you cannot overheat by standing there.
- Falling behind never locks you out: he always makes new steps.
- A checkpoint sits right outside the door.

## Questions for SpankyMcCracken
1. Phase 2 makes the room cold, which makes Fire State fade. Is that the right kind of hard, or too much?
2. Should the lantern be the only fire, or should a flame drone fly in during phase 3?
