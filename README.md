# Bipolar

A free 2D action platformer about speed, momentum and temperature, by **SpankyLabs**.

You play Kelvin, who shifts between Ice State, Flow State and Fire State. Temperature is his health, his
power and his way through each puzzle: too cold or too hot, and he's gone.

**Status:** version 1.0. Five worlds, nine bosses, three mini-game islands and a level editor. Every level has a timer, and ghosts to race.

## Play it
Play free in your browser at **[spankylabs.com/play](https://spankylabs.com/play)**. Nothing to install.

To run it from the code:
1. Install [Godot 4.8](https://godotengine.org/download).
2. Download this repository and open `project.godot` in Godot.
3. Press **F5**, or **Cmd+B** on a Mac.

| Key | Xbox controller | Action |
|---|---|---|
| Left / Right | Left stick or D-pad | Move |
| Z | A | Jump, or wall jump |
| C | Right trigger | Tap to dash, hold to sprint. In Ice State, hold to skate over water. In Fire State, burn through ice walls |
| Down + jump | Down + A | Drop through thin platforms |
| S | B | Rebound: hold near a floating target or moth to aim with the arrows or stick, release to launch |
| X | X | Shoot. Three shots at a time, so get close and tap fast. Hold and let go for a charged attack, different in each state |
| A | Left shoulder | Turbo: hold to keep firing small shots, as fast as quick tapping. On a phone, tap it on and off |
| Esc | Start | Pause |
| R | Hold Y, or Back | Restart |
| M | | Music on or off |

The layout follows Hollow Knight, with rebound on S, or B on a controller. Enter, Space or Z picks things in menus.
Change the keys and controller buttons in **Settings > Controls**.

Beat The Equinox to open the **Experimental Arena**: seven challenges you win by changing the rules of the game. **Tab** opens
the settings, even in mid-air. Its last two stops are free play. In the Everything Room, **Tab** shows every slider,
**T** changes the look, and **V** changes Kelvin's state.

Pick a song under **Music** on the title screen or the pause menu. It shows who made each one.

To use your own music, press **Choose song** in the Everything Room's panel or drop a WAV, MP3 or OGG file onto
the window.

## Break the Targets
Beat one of the four worlds, and an island with seven target rooms rises on the world map. Break every target as fast as you can.
Purple targets only break from Flow, blue ones from ice and orange ones from fire.

## One-Room Riddles
Nine puzzles, one screen each. The island rises once you beat two worlds.

## Build your own levels
Pick **Build** on the title. Choose a part on the left and click or drag in the level. What you see is the real level.

| Key or mouse | Action |
|---|---|
| Click, drag | Pick a thing, or move it. White squares change its size or reach |
| Right click | Remove a thing, or put the part in your hand away |
| W A S D, arrows, or Space + drag | Move the view |
| Wheel, + and - | Zoom |
| Tab | Play it, and Tab again to come back |
| Shift + Tab | Play from where the mouse is |
| Ctrl or Cmd + Z, C, V, D | Undo, copy, paste, make a copy |

Beat your level, and you can copy its code: one line of text to send to anyone, with your ghost inside for them to race.
They add it under **Build > Paste a level or a code**. A level is only data and can never run code.

## Where we're headed
Make something SpankyMcCracken can't beat. See the [roadmap](docs/design/PRODUCTION_ROADMAP.md) and
[decision log](docs/design/DECISIONS.md).

## How it's made
Code and artwork are made with substantial help from AI tools, directed and tested by
SpankyMcCracken. The music is by MinkyBoodle, and by Spanky M C Cracken with Suno. The game marks which is which.

## License
Code is under the [MIT License](LICENSE). Art, documents and music have
[separate terms](LICENSE-ASSETS.md).
