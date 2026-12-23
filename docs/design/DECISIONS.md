# Bipolar decision log

Newest first. This log says what was decided and why; the linked doc holds the full
rule. If two docs disagree, the newest entry here wins until the doc is corrected.

"Decided by" matters: SpankyMcCracken's decisions stand until they change them. Claude's
are working choices that SpankyMcCracken can overrule at any time.

| Date | Decision | Why | Decided by | Details |
|---|---|---|---|---|
| 2026-12-23 | **Richer visuals:** ground and water reflect, light shafts and mist drift behind the level, bright things glow, and Kelvin lights what is near him. Settings can turn most of it off. | The scenes looked basic because the light was flat. | SpankyMcCracken asked, with reflections; the rest is Claude's | ART_AND_ANIMATION |
| 2026-12-23 | **First sound effects**, all made in code by tools/build_sounds.py, with their own volume. The drone's charge rises for exactly as long as its core fills. | Attacks can be heard coming, and nothing needs a license. | SpankyMcCracken asked; the sounds are Claude's | MOVEMENT_AND_COMBAT |
| 2026-12-23 | **Approved:** Kelvin's jump, dash, wall and shooting art, the Ice and Fire State effects, the moth's wingbeat, the Frost Citadel throne and bridge, and the new decorations. | They look good. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-23 | The drone's **core shows when it will attack**: dim at rest, filling in four steps, blazing while it fires, then cooling. The drone's art is **approved**. | The core was equally bright all the time, so it warned of nothing. | SpankyMcCracken asked for phases; the steps are Claude's | ENEMY_DESIGN |
| 2026-12-23 | Kelvin has his own jump, dash, wall and shooting art, and the drone and moth are animated. All are in the game before approval. | Shots and jumps borrowed running frames, which looked unfinished. | SpankyMcCracken asked for better visuals; Claude chose what to make | ART_REQUESTS |
| 2026-12-23 | Attacks are **small, quick shots, straight ahead, three on screen at a time**, free in every state. Replaces the charged blast, freezing breath, flamethrower and aim help. | Fast tapping up close should be rewarded, as in Mega Man X. Temperature is spent on dashing only. | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-23 | **Moths never attack.** They are only for rebounding and absorbing, and shots pass through them. | A launch point should not also be a threat. | SpankyMcCracken; shots passing through is Claude's | ENEMY_DESIGN |
| 2026-12-23 | **Drone D** (heat vent in front) is the first attacking enemy. It moves left and right and breathes fire. | Its flame hurts, but it can also heat Kelvin on purpose or burn something he cannot reach. | SpankyMcCracken | ENEMY_DESIGN |
| 2026-12-23 | Drones cannot be rebounded. Drones a puzzle needs come back after 6 seconds. | Moths launch and drones burn, so each has one job. Shooting the drone first is the tempting mistake, and it must not end the run. | Claude | ENEMY_DESIGN |
| 2026-12-23 | Luminous Wilds puzzles use **thorns**: they block the way, and fire spreads along them. | It gives the drone's flame something to do, such as lighting a long line from far away. | Claude, from SpankyMcCracken's idea | ENEMY_DESIGN |
| 2026-12-23 | Some rooms are **hot or cold** and move Kelvin one step every 3.5 seconds. | Magma chambers and blizzards should press on the temperature bar. | SpankyMcCracken; timing is Claude's | MOVEMENT_AND_COMBAT |
| 2026-12-23 | Fire is ragged moving flame, and ice is twelve different snowflakes. | Squares and diamonds looked too basic. | SpankyMcCracken | ART_AND_ANIMATION |
| 2026-12-23 | The game opens on a **title screen**, then a world map Kelvin walks around, then a smaller map inside each world. | The Baba Is You style of map suits short levels. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-23 | Sliders and practice keys live only in the **Experimental Arena**. | Levels stay clean and fair to time. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-23 | **Every level is a time trial.** The best run can be raced as a ghost or watched, and it draws the line Kelvin took. | People can learn from each other's movement. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-23 | Timed levels always use the **Blazing** speed. A changed level or speed starts new records. | Times are only fair if everyone plays the same thing. It is what SpankyMcCracken plays on. | Claude | GAME_DESIGN |
| 2026-12-23 | About the Creator tells the "make something I can't beat" story and has the tip jar. The tip link is still to come. | It is why the game exists. | SpankyMcCracken | BRAND |
| 2026-12-22 | Attacks and hostile moths are built now, before the remaining M3 work. | Movement feels right, so it is time for something to fight. | SpankyMcCracken | PRODUCTION_ROADMAP |
| 2026-12-22 | Ice and Fire dash and attack can run together on one shared timer. Replaces "only one held elemental move at a time". | Dash is meant to be held all the time, so attack would never have worked. The cost is still charged once. | Claude | MOVEMENT_AND_COMBAT |
| 2026-12-22 | Enemy hits change temperature by one step instead of taking health. | The bar is already his health, so nothing new to learn. | Claude, from GAME_DESIGN | MOVEMENT_AND_COMBAT |
| 2026-12-22 | Frozen enemies hold Kelvin up. | Makes the ice attack useful for movement as well as fighting. | Claude, from GAME_DESIGN | MOVEMENT_AND_COMBAT |
| 2026-12-22 | **Flow State is the goal.** Holding dash in Ice or Fire State brings Kelvin back to Flow, then stops costing anything. The ice or fire power ends with its state. Replaces "keeps its element until release". | "I love flow state being the goal." | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-22 | Dash can be held the whole time, even through a rebound. It uses whatever state he lands in. | You should not have to dash again to skate. | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-22 | Flow State is the fastest sprint. Ice and Fire run at 90% of it. | Reaching Flow should be a speed boost. | SpankyMcCracken; the 90% is Claude, to test | MOVEMENT_AND_COMBAT |
| 2026-12-22 | A rebound counts Kelvin as being at the step his marker is nearest to. Jumping does not end a held dash. | Catching the next ice moth late in a skate refreshes it. Too early, and he freezes. | Claude, to test | MOVEMENT_AND_COMBAT |
| 2026-12-22 | **Build the trailer's movement and abilities now**: Ice and Fire dashes, the working temperature bar, water, ice walls and moths. Replaces waiting for movement approval. | "It looked really good and flowed really well." | SpankyMcCracken | PRODUCTION_ROADMAP |
| 2026-12-22 | Water only holds Kelvin while he skates. Otherwise he goes back to the last checkpoint. So does dying, always in Flow State. | Quick retries, and one clear rule for water. | Claude, to test | MOVEMENT_AND_COMBAT |
| 2026-12-22 | A moth is used up by a rebound and another arrives 4 seconds later. Touching one does no harm yet. | You can never get stuck without one. Harm belongs to combat. | Claude, to test | ENEMY_DESIGN |
| 2026-12-22 | Kelvin's purple state is **Flow State**, not Balance. Say **state**, never form or mode. | It fits how he moves. Replaces the earlier "Balance" name. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-22 | The **looks of all four worlds are approved**. Frost Citadel swaps its tree and pine branch for giant ice. All worlds need more varied decorations. | The frost tree was too close to the Wilds. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-22 | Rebound target is **design E**. Other kinds can change its color or the shape inside. | A clear, simple base. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-22 | Kelvin's **rebound poses are approved**. After an upward rebound he does a somersault as he starts to fall. | It looks good and shows the top of the launch. | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-22 | The Luminous Wilds enemy is the **moth (B)**. Flying enemies can carry the rebound. | They are already in the air where a launch is needed. | SpankyMcCracken | ENEMY_DESIGN |
| 2026-12-22 | **Ice and Fire art and the change animation can be made now** and shown in demos. The states' rules and moves still wait for movement approval. | The temperature bar is the point of the game, so people need to see it. | SpankyMcCracken | BRAND |
| 2026-12-22 | Trailers lead with the hook and the temperature bar, with small captions, real speed and a small camera in the upper right. Replaces "words and action take turns". | The text covered the game, and the hook came 14 seconds in. | SpankyMcCracken | BRAND |
| 2026-12-22 | The trailer's Float, Sprint, Blink and Slam scene is gone. They were labels Claude put on slider settings, never planned moves. | It confused what the game is. | SpankyMcCracken | BRAND |
| 2026-12-22 | Kelvin's **run (K3, v02) and idle (K2, v01) are approved**. | They look good in the game. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-22 | Art waiting for approval is collected in **one numbered picture**, ART_TO_APPROVE.png, at the top of the Drive folder. SpankyMcCracken answers in chat, and Claude files the results. | There were too many folders to search. | Claude, from SpankyMcCracken's feedback | tools/approval_sheet.py |
| 2026-12-22 | The YouTube channel is **The Spank Bank**. Standard trailers are horizontal and as long as the message needs. Shorts are cut separately afterwards. | Corrects the name and the earlier 30-second limit. | SpankyMcCracken | BRAND |
| 2026-12-22 | The trailer has one point: **"Make something I can't beat."** This replaces "Build a level I can't beat" as the hook. | The first cut said too much, too fast to read. | SpankyMcCracken | BRAND |
| 2026-12-22 | Trailers may briefly show SpankyMcCracken's own play footage of another game, credited in the post. | The story starts with a boss kill in Silksong. | SpankyMcCracken | BRAND |
| 2026-12-22 | In trailers, words and action take turns, one idea per card. | People could not read and watch at the same time. | Claude, from SpankyMcCracken's feedback | BRAND |
| 2026-12-22 | A level names its world (`theme`) and any level can wear any world. Worlds change pictures only, never collisions. **T** switches worlds in the test rooms. | It proves "change the look" and gives the level editor a simple setting later. | Claude | README |
| 2026-12-22 | Make reusable scenery for **Ember Sanctum, Frost Citadel and Astral Ruins** before the trailer. | Real variety shows that players can change the look. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-22 | The pitch is a **2D platformer playground** the community can reshape: moves, mechanics, looks, songs and levels. The hook is "Build a level I can't beat." | It explains the game in one line and invites people in. | SpankyMcCracken's vision; line by Claude | BRAND |
| 2026-12-22 | Everything ready to see goes into the **one main folder**, even before approval. Milestone tags mark what is approved. | Separate folders hid new work from SpankyMcCracken. | SpankyMcCracken | PRODUCTION_ROADMAP |
| 2026-12-22 | A level file names its look with a `theme`, and the game dresses its blocks automatically. | Levels stay simple data, and anything made in the later editor gets finished art. | Claude | ART_REQUESTS |
| 2026-12-22 | Claude runs long work without check-ins, then gives SpankyMcCracken one short review, such as a video in Drafts. | One review is easier than many small approvals. | SpankyMcCracken | PRODUCTION_ROADMAP |
| 2026-12-22 | Enemies needed to cross a gap **come back** after a short time. Others stay gone until the level restarts. | A missed jump should never leave players stuck. | SpankyMcCracken, from Claude's suggestion | ENEMY_DESIGN |
| 2026-12-22 | Each boss tests the moves its level taught, and its arena changes partway through. | Makes the fight feel like the level's final exam. | SpankyMcCracken, from Claude's suggestion | ENEMY_DESIGN |
| 2026-12-22 | Rebounding off a regular enemy **destroys** it, and particles stream from it into Kelvin. | Shows players how the move works without explaining it. | SpankyMcCracken | ENEMY_DESIGN |
| 2026-12-22 | Enemies are either **regular enemies or bosses** for now. Each boss gets an arena built for its fight. The moss golem is a regular enemy. | The arena should create interesting movement, dodging and attack setups, as in Super Metroid. | SpankyMcCracken | ENEMY_DESIGN |
| 2026-12-22 | Improve the **Luminous Wilds** look next, using the test rooms. | It does not depend on movement tuning. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-22 | Enemies and fire and ice versions are not built until movement is approved. Their look and behavior can be designed now. | They depend on how movement feels. | SpankyMcCracken | ENEMY_DESIGN |
| 2026-12-22 | Scenery is made as separate layers and building pieces, never as one finished picture. | Gives depth, and the pieces work in any level and in the later editor. | Claude | ART_REQUESTS |
| 2026-12-22 | Rebound aim remembers a direction key for a moment, so diagonals work without holding both keys at launch. | Up-left and up-right were too hard to aim. | Claude, from SpankyMcCracken's playtest | MOVEMENT_AND_COMBAT |
| 2026-12-21 | Music-reactive visuals run inside Godot. TouchDesigner is for the music video and exploring looks. | Players will not have TouchDesigner. | Claude, answering SpankyMcCracken | ART_AND_ANIMATION |
| 2026-12-21 | Music changes visuals only, never platforms or physics. Pulses stay soft, with no full-screen flashing. | Keeps play fair and more comfortable to watch. | Claude | ART_AND_ANIMATION |
| 2026-12-21 | K1 is **approved for now** as Kelvin's base design. It can still change; the sooner, the less animation has to be redone. | Strong match, and readable at game size. | SpankyMcCracken | ART_REQUESTS |
| 2026-12-21 | Wall jumps carry Kelvin across to a nearby opposite wall, even with the old direction still held. Climbing one straight wall stays quick. | Left-right wall jumps were awkward on a keyboard. | Claude, from SpankyMcCracken's playtest | MOVEMENT_AND_COMBAT |
| 2026-12-21 | Code is under the MIT License. | Simple and open, and the same license Godot uses. | SpankyMcCracken | LICENSE |
| 2026-12-21 | Art and docs are under CC BY 4.0, and music stays all rights reserved. To be confirmed by both creators before the repository goes public. | Keeps art reusable with credit, and leaves the music terms to MinkyBoodle. | Claude | LICENSE-ASSETS.md |
| 2026-12-21 | Bipolar will always be **free**. Optional tip jars may support MinkyBoodle's music and possibly SpankyMcCracken. | The goal is for the game to exist and build a community, not to sell it. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-21 | The plan is to make the game **open source**. The license and the date of going public are still open. | Lets a community build on it. | SpankyMcCracken | OPEN_ISSUES L1, L2 |
| 2026-12-21 | The long-term goal is a **level editor** and community-made maps, enemies, power-ups and art styles. | An open 2D platformer that keeps growing. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-21 | Build the level editor before the remaining levels, and make those levels with it. | Proves the editor on our own levels first. | Claude | PRODUCTION_ROADMAP |
| 2026-12-21 | Levels are stored as plain data that cannot contain code. | Makes an editor possible and shared levels safe to open. | Claude | CLAUDE.md |
| 2026-12-21 | Only certain enemies and projectiles can be rebounded. Rebounds stay simple until the extra temperature steps are unlocked. | Keeps early play readable and leaves room to grow. | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-21 | Kelvin's purple form is called **Balance**, not Speed. | Fits the theme and the character sheet. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-21 | The forest level is **Luminous Wilds**, not Forgotten Forest. | One name everywhere. | SpankyMcCracken | GAME_DESIGN |
| 2026-12-21 | Holding dash in Balance is a **sprint**. A short teleport with a cooldown is an idea to test later. | Start simple and judge it by feel. | SpankyMcCracken | MOVEMENT_AND_COMBAT |
| 2026-12-21 | Build order is movement, rebound, temperature, combat, then one finished level. | Tests the riskiest and most distinctive moves first. | Claude, asked by SpankyMcCracken to improve the plan | PRODUCTION_ROADMAP |
| 2026-12-21 | Only one held elemental move can run at a time. | Stops dash and attack charging temperature twice. | Claude | MOVEMENT_AND_COMBAT |
| 2026-12-21 | Docs are versioned in Git and published to Drive. Claude makes the edits; other AIs propose changes. | One writer prevents conflicting versions. | Claude | README |
| 2026-12-21 | Art is made one approved request at a time, starting with one base pose. | Avoids inconsistent and unused art. | Claude, at SpankyMcCracken's request | ART_REQUESTS |
| 2026-12-21 | The engine is Godot 4.8 stable. | Already installed and used by the project. | SpankyMcCracken | PRODUCTION_ROADMAP |
