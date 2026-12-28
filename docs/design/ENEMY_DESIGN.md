# Enemy design ideas
Updated: 2026-12-28

**Status:** every enemy and boss in version 1.0 is built. The table under "First ideas" holds early ideas that were not all used; the
sections marked decided come from SpankyMcCracken.

**Drone** means a small hovering robot made of ancient stone and metal, with a glowing core.
See 01_Art/Explorations/drone_designs_v01.png.

## Rebounding off a regular enemy (decided)
The enemy is **destroyed**, and its energy streams into Kelvin as particles. The effect should
teach the move without text: energy leaves the target, enters Kelvin, and he launches.
Claude's suggestion: the particles take the element's color, and Kelvin's scarf and gauntlets
flash as they arrive. That also explains why his temperature changed.

## Flying enemies carry the rebound (decided)
The Luminous Wilds enemy is the **moth** (design B in 01_Art/Explorations/wilds_creatures_v01.png). Flying
enemies are natural rebound targets. Working idea from Claude: a blue moth carries ice and an orange one carries
fire, so launching off it moves Kelvin's temperature one step.

**Moths never attack (decided 2026-12-23).** They are only for rebounding and absorbing. Shots pass through them, so a
launch point cannot be shot away by accident.

## The flame drone (decided 2026-12-23, built)
Design D in drone_designs_v01.png, with a heat vent in front. It drifts left and right. When it sees Kelvin it stops, glows for
0.6 seconds with a "!" above it, then breathes fire for 0.9 seconds the way it was facing. The flame heats him one step.
Its round core shows what comes next: a dim ember at rest, then red, orange, gold and white as it fills, a blaze while
it fires, and back down as it cools. It takes four shots. A Fire dash destroys it. It cannot be rebounded (Claude's choice).

**It is also a tool.** Its flame burns ice walls and thorns:
- Let it heat you when you need Fire State.
- Stand so that its flame hits what you want burned.
- Light one end of a long line of thorns, and the fire travels to a place you cannot reach.
- The tempting mistake is shooting it first. A drone that a puzzle needs comes back after 6 seconds.

## The warden (idea by SpankyMcCracken, built)
A robot hovering over a gap that cannot be absorbed. Plates block anything that comes at it level, so it has to be frozen by
a piece of an ice shard from above or below. Frozen, it is a step across. Its plates light up when they stop something.

## What every enemy needs
1. **A use for movement.** It gives Kelvin a launch, a path or a reason to move.
2. **One clear job.** Players can tell what it does from its outline.
3. **A visible warning** before it attacks.
4. **The same grab cue.** A bright, exposed round core means "you can rebound off this".
   Closed or covered means you cannot.
5. **A shared body for each element.** The core and markings change color and shape, so
   Ice and Fire can be told apart without relying on color.

## When enemies come back (decided)
An enemy needed to cross a gap comes back after 3 seconds, so a missed jump never leaves
players stuck. Enemies that hold a gate shut, and bosses, stay beaten until the level restarts.
All others stay gone until Kelvin falls or the level restarts.

## First ideas
| Enemy | Art so far | What it does | How it helps movement |
|---|---|---|---|
| Sentry drone | N5, first design | Hovers on a short path and fires slow shots | Rebound off its core or its shots |
| Shield drone | N5, third design | Turns to face Kelvin; its front is blocked | Get past it, then launch from behind |
| Dart drone | N5, second design | Pauses, then charges in a straight line | Grab it mid-charge for a longer launch |
| Moss golem (regular enemy, decided) | Luminous Wilds concept screens | Slow; slams the ground | Its raised arm is a platform; its core opens after a slam |
| Eye bat | Luminous Wilds concept screens | Circles, then swoops | Links platforms that are too far apart to jump |

## Friendly creatures
Not everything alive should attack.
- **Gecko (N7):** climbs walls that Kelvin can climb, so it teaches without text.
- **Floating sprout (N7):** drifts slowly and could be a natural rebound target.

## Bosses (first designs in FROST_CITADEL.md)
Every world has a combat-focused **mini-boss** at level 5 and an epic **boss** at level 10 (decided).
Super Metroid's bosses are the reference for structure, not for characters or arenas.
- Each boss has its own arena, designed together with the fight.
- The layout gives players interesting ways to move, dodge and set up attacks.
- Each boss tests the moves its level taught, and the arena changes partway through the fight.

- **The neon parts of bosses glow to the beat,** like the ground's edge (decided). Warnings stay brighter than the beat.

### The other worlds
SpankyMcCracken approved the jungle, fire and astral designs (E7 to E9) on 2026-12-24. All of them are now **built**. How each one
fights is Claude's version and waits for feel feedback. Every fight works with level shots, because Kelvin cannot shoot up or down.
| World | Enemies | Mini-boss | Boss |
|---|---|---|---|
| **Luminous Wilds** | **Bulb snail:** fire opens its pod, and the pod throws you up. **Vine puppet:** hangs from a string and drops cold seeds. Burning it also burns whatever hangs on the same string, such as a bridge | **The Lockjaw:** three mouths open in turn, purple, blue, orange. Each only feels its own state, and two moths change yours | **The Rootmother:** only fire burns away her bark. Then everything hurts her until it grows back. Her roots come up through the floor |
| **Ember Sanctum** | **Cinder bat:** hangs, dives, then hovers to catch its breath. **Kettle crab:** stand over its steam and it lifts you | **The Bellows:** an iron furnace with a weak grate high in his head. Ride the steam and shoot in from the side. He leaps from wall to wall | **The Magma Wyrm:** only ice hurts him. He dives into the floor and comes up elsewhere, and his fire keeps heating you |
| **Astral Ruins** | **Star turret:** rings of slow stars with gaps, ice and fire in turn. **Linked twins:** one throws ice, one fire. A fallen twin comes back unless the other falls soon after | **The Mirror Knight:** his shield always faces you. Shoot the other way, and the portals bring the shot round behind him | **The Astronomer:** six hands, each with its own pattern. He turns between cold and hot: the opposite state hurts him twice as much, his own does nothing. What he throws goes through the portals once |
| **The Equinox** | A mix from every world | | **The Imbalance:** half ice, half fire. See below |

### The Imbalance: hurt one half with the other (SpankyMcCracken's idea, Claude's details)
- **Its own attacks arm you.** A hit from the fire half pushes Kelvin one step toward Fire State, and Fire State hurts the ice
  half. A hit from the ice half pushes him toward Ice State, which hurts the fire half. In Flow State he does no damage.
- **Both halves share one health bar.**
- **The risk is built in.** A second fire hit while in Fire State overheats him, and the same goes for ice. So he takes one hit on
  purpose, uses it, then dodges that half or lets the other one bring him back.
- **Fair to read:** each half has one slow, bright attack that is easy to catch on purpose, and faster ones to avoid. A half
  glows when Kelvin can hurt it.
- **A safe way in:** launching off one of the big slow orbs also gives you its state.
- **Built.** It starts split in two and joins into one body partway through. SpankyMcCracken was not certain about the rule, so it is the
  first thing to judge.

## Open questions
- Do drones appear in every level, with one or two local enemies added in each?
- Which of the ice world's proposed enemies come first? See FROST_CITADEL.md.
