"""What the BIPOLAR shorts say. Each theme is one mechanic or one story, told as a trailer.
hooks: first line on screen. steps: (caption variants, what must be on screen while it shows, how many cuts).
*Starred* words are yellow. Everything claimed here is true of the game."""
W = {"wilds": "Luminous Wilds", "ember": "Ember Sanctum", "frost": "Frost Citadel", "astral": "Astral Ruins"}
SEL = {
 "fire": lambda m: m["kind"] == "absorb" and m["step"] == 4 and m["holds"],
 "ice": lambda m: m["kind"] == "absorb" and m["step"] == 2 and m["holds"],
 "flip": lambda m: m["kind"] in ("absorb",) ,
 "flow": lambda m: m["kind"] == "spend" and m["step"] == 3 and m["holds"],
 "launch": lambda m: m["kind"] == "rebound" and not m["boss"],
 "blast": lambda m: m["kind"] == "lit" and m["world"] == "ember",
 "burn": lambda m: m["kind"] == "lit" and m["world"] == "wilds",
 "slide": lambda m: m["kind"] == "slide",
 "portal": lambda m: m["kind"] == "went_through",
 "smash": lambda m: m["kind"] == "broke",
 "switch": lambda m: m["kind"] in ("switched", "opened"),
 "kill": lambda m: m["kind"] == "kill" and not m["more"][1],
 "die": lambda m: m["kind"] in ("died", "splash"),
 "over": lambda m: m["kind"] == "died",
 "burnt": lambda m: m["kind"] == "died" and m["more"] >= 5,
 "frozen": lambda m: m["kind"] == "died" and m["more"] <= 1,
 "splash": lambda m: m["kind"] == "splash",
 "hurt": lambda m: m["kind"] == "hurt",
 "close": lambda m: m["kind"] == "hurt" and m["step"] in (2, 4) and m["survived"],
 "boss": lambda m: m["boss"] and m["kind"] in ("slam", "hurt", "rebound", "absorb", "kill", "boss", "broke", "spend"),
 "slam": lambda m: m["boss"] and m["kind"] == "slam",
 "bosskill": lambda m: m["kind"] == "kill" and m["more"][1],
 "wake": lambda m: m["kind"] == "boss",
 "finish": lambda m: m["kind"] == "finish",
 "any": lambda m: m["kind"] in ("kill", "rebound", "lit", "absorb", "slide", "went_through", "hurt", "slam"),
 "wild": lambda m: m["world"] == "wilds" and m["kind"] in ("rebound", "absorb", "lit", "switched", "kill", "broke"),
 "ember": lambda m: m["world"] == "ember" and m["kind"] in ("rebound", "absorb", "lit", "kill"),
 "frost": lambda m: m["world"] == "frost" and m["kind"] in ("rebound", "absorb", "slide", "kill", "broke", "switched"),
 "astral": lambda m: m["world"] == "astral" and m["kind"] in ("rebound", "went_through", "kill", "hurt"),
}
def boss(level, name, hooks, steps, tags):
    return dict(pillar="Hardest Moments", level=level, name=name, hooks=hooks, steps=steps, tags=tags, end="bosskill")
A = {
 "temperature": dict(pillar="Temperature Bar", hooks=["This Bar Is Your\n*Health* And Your *Power*", "Your Health Bar\n*Kills You* At *Both Ends*", "What If Your HP\nWas Your *Temperature?*", "No Hearts. No HP.\nJust *Hot* And *Cold*", "Full Health Doesn't Exist\nIn This Game", "Too Hot? *Dead.*\nToo Cold? *Dead.*", "I Deleted The Health Bar\nAnd Added *This*", "The Middle Of This Bar\nIs The *Only Safe Place*"],
   steps=[(["Absorb *Fire*. Move Like *Fire*", "Fire Makes You *Burn*", "One Step *Hotter*"], "fire", 2), (["Absorb *Ice*. Freeze Water", "Ice Makes You *Freeze*", "One Step *Colder*"], "ice", 2), (["Go Too Far? *You Die*", "One More Hit And *It's Over*", "Push It And *You're Gone*"], "over", 1), (["Dash To Get Back To *Flow*", "Burn It Off To *Survive*", "Spend It Before It *Kills You*"], "flow", 2), (["Now Do That *Mid-Fight*", "Now Add *Enemies*", "Now Do It *Under Fire*"], "kill", 3)], end="blast", tags="#platformer #gamemechanics"),
 "flip": dict(pillar="Temperature Bar", hooks=["*Fire* To *Ice*\nIn One Second", "He Changes State\n*Every Few Seconds*", "Watch The Bar\n*Flip*", "*Ice.* Flow. *Fire.*\nRepeat", "Bipolar.\n*Literally*", "Which State Would\n*You* Main?"],
   steps=[(["*Ice* State", "Going *Cold*"], "ice", 2), (["*Fire* State", "Going *Hot*"], "fire", 2), (["*Flow* State", "Back To *Flow*"], "flow", 2), (["Every Shot Changes *With You*", "Your Shots Change *Too*"], "kill", 2), (["Keep *Flipping*", "Don't Stop *Flipping*"], "flip", 3)], end="blast", tags="#pixelart #platformer"),
 "rebound": dict(pillar="Unique Movement", hooks=["You Can Jump Off\n*Your Enemies*", "Grab It. Aim.\n*Launch*", "This Moth Is A\n*Trampoline*", "Never Touch\nThe *Ground*", "The Floor Is Optional", "One Button Turns Enemies\nInto *Slingshots*", "Catch The Moth.\nBecome The *Missile*"],
   steps=[(["Time It. *Launch*", "Grab. Aim. *Go*"], "launch", 3), (["It Gives You Its *Element*", "Steal Its *Fire* Or *Ice*"], "flip", 3), (["*Chain Them*", "Now *Chain* It"], "launch", 3), (["Then Take The *Shot*", "Then *Attack*"], "kill", 2)], end="launch", tags="#movement #platformer"),
 "blast": dict(pillar="Unique Movement", bosses=False, world="ember", hooks=["The Floor Is Lava?\n*Use It*", "Sprint On Fire.\nJump. *Boom*", "This Floor *Charges* You", "He Turned A Hot Floor\nInto A *Rocket*", "Highest Jump\nIn The Game", "Run Hot.\n*Launch Higher*"],
   steps=[(["Catch *Fire* First", "Step One: *Catch Fire*"], "fire", 2), (["Sprint To *Charge*", "Run On The *Hot Floor*"], "blast", 2), (["Now Do It Over *Lava*", "Miss It And It's *Lava*"], "ember", 3), (["Climb The *Whole Volcano*", "All The Way *Up*"], "blast", 2)], end="blast", tags="#lava #platformer"),
 "slide": dict(pillar="Unique Movement", world="frost", hooks=["Freeze Your Feet.\n*Slide*", "Fastest Way Down\nThe Mountain", "This Slope Is A\n*Launch Ramp*", "Go *Ice* State.\nHit The *Slope*", "Jump At The *Lip*"],
   steps=[(["Turn To *Ice*", "First, *Freeze*"], "ice", 2), (["Now *Slide*", "Let Go And *Slide*"], "slide", 2), (["Don't Hit The *Water*", "Fall In And It's *Over*"], "splash", 1), (["Race Down The *Citadel*", "All The Way *Down*"], "frost", 3)], end="slide", tags="#snow #platformer"),
 "portals": dict(pillar="Puzzles And Portals", world="astral", hooks=["Your *Bullets* Go Through\nThe Portals Too", "Walk In Here.\nCome Out *There*", "Fall In The Floor.\nFly Out The *Wall*", "Portals.\nIn A *Bullet Hell*", "Speed Goes In.\nSpeed Comes *Out*"],
   steps=[(["In *One*, Out The *Other*", "Doors? *Portals*"], "portal", 3), (["*Everything* Fits Through", "Shots Travel *Too*"], "switch", 2), (["Ice *And* Fire Incoming", "Dodge *Both* Colors"], "hurt", 2), (["Clear The *Room*", "Take *Everyone* Out"], "kill", 3)], end="portal", tags="#portal #bullethell"),
 "bullets": dict(pillar="Combat", bosses=True, world="astral", hooks=["One Color Heals You.\nThe Other *Kills* You", "Bullet Hell,\nBut You Can *Absorb* It", "There's *Always* A Gap", "Kill Both Twins\nOr *Neither* Dies", "Don't Dodge *Every* Bullet"],
   steps=[(["Rings Of *Ice* And *Fire*", "Every Ring Has A *Gap*"], "astral", 2), (["Take A Hit? *Change State*", "One Hit Changes *Everything*"], "hurt", 2), (["Shoot *Back*", "Now *Fight Back*"], "kill", 4), (["Stay In The *Middle*", "Balance Or *Die*"], "close", 2)], end="kill", tags="#bullethell #indiegame"),
 "combat": dict(pillar="Combat", hooks=["Three States.\n*Three Weapons*", "Every Hit Has To *Land*", "Fire Beats *Ice*.\nIce Beats *Fire*", "Charge It.\n*Release It*", "No Combos.\nJust *Aim*", "Delete Every Drone\n*On Beat*"],
   steps=[(["*Quick* Shots", "Tap To *Shoot*"], "kill", 3), (["Hold To *Charge*", "Hold It For A *Big One*"], "kill", 2), (["Enemies *Launch* You Too", "Use Them. *Then* Kill Them"], "launch", 2), (["Clear The *Room*", "Nobody *Left*"], "kill", 4)], end="kill", tags="#combat #indiegame"),
 "burn": dict(pillar="Puzzles And Portals", world="wilds", hooks=["He Just Burned\nHis *Own Bridge*", "Fire Solves It.\nFire Also *Ruins* It", "Burn The *Wrong* Thing\nAnd You're Stuck", "The Jungle\n*Remembers* Your Fire", "This Puzzle Punishes\n*Being Powerful*"],
   steps=[(["Take The *Fire*", "You Need *Fire*"], "fire", 2), (["Burn The *Thorns*", "Clear The *Way*"], "burn", 3), (["But *Everything* Burns", "Not The *Bridge!*"], "burn", 2), (["Put It *Out* With Ice", "Ice Stops The *Fuse*"], "ice", 2), (["Hit The *Star*", "Shoot The *Switch*"], "switch", 2)], end="burn", tags="#puzzlegame #indiegame"),
 "deaths": dict(pillar="Rage Compilation", hooks=["My AI Keeps *Dying*", "Every Way To *Die*\nIn My Game", "Pain.", "It Was Going\n*So Well*", "How NOT To Play\nMy Game", "Don't Be *This Guy*", "Try Not To *Rage*", "Death Number...\nI Lost *Count*"],
   steps=[(["Too *Hot*", "*Cooked*"], "burnt", 3), (["Too *Cold*", "*Frozen Solid*"], "frozen", 1), (["Can't *Swim*", "Splash"], "splash", 1), (["*Again*", "One More *Try*"], "die", 4), (["*So Close*", "Almost *Had It*"], "die", 3)], end="die", tag="AI Plays", tags="#fails #rage", lose=True),
 "close": dict(pillar="Near Misses", hooks=["*One Hit*\nFrom Death", "How Did He\n*Survive* That", "Don't *Breathe*", "Clutch Or *Luck?*", "Zero Room\nFor Error", "The Bar Was *This* Close"],
   steps=[(["*Hit*", "That *Hurt*"], "close", 3), (["One More And It's *Over*", "Next Hit *Kills*"], "close", 2), (["*Keep Moving*", "Get To *Flow*"], "flow", 2), (["*Still Alive*", "He *Lived*"], "kill", 3)], end="any", tag="AI Plays", tags="#clutch #closecall"),
 "canyou": dict(pillar="Can You Beat This?", hooks=["Can You *Beat* This?", "Bet You Can't Beat\n*All Nine Bosses*", "I Made A Game\nTo Beat *You*", "You Get *One Color*\nWrong And Die", "Gamers Say They're Good.\n*Prove It*", "Send This To Someone\nWho *Can't* Beat It", "If You Beat This,\nYou're *Built Different*"],
   steps=[(["*Forty* Levels. Four Worlds", "Four Worlds Of *This*"], "any", 4), (["Nine Bosses *Waiting*", "Then The *Bosses*"], "slam", 3), (["The AI Died *Here*", "Even The AI *Dies*"], "die", 1), (["Beat The Creator's *Time*", "Then Beat The *Clock*"], "any", 2)], end="boss", tags="#challenge #hardgame"),
 "worlds": dict(pillar="Lore Teasers", hooks=["Four Worlds.\n*One Balance*", "The Clouds Are *Lifting*", "Pick Your *World*", "Something Is Waiting\nIn *Every* World", "Where Would\n*You* Go First?"],
   steps=[(["The *Luminous Wilds*"], "wild", 2), (["The *Ember Sanctum*"], "ember", 2), (["The *Frost Citadel*"], "frost", 2), (["The *Astral Ruins*"], "astral", 2), (["Something *Bigger* Is Coming", "And One More, *In The Sky*"], "slam", 2)], end="boss", tags="#gamelore #indiegame"),
 "bossrush": dict(pillar="Hardest Moments", hooks=["*Nine Bosses.*\nWhich One Ends You?", "Every Boss Has\n*One Weakness*", "Boss Fights,\nBut Your *Health* Is A *Thermometer*", "Meet The *Bosses*", "Warning First.\n*Pain* Second"],
   steps=[(["They *Wake Up*", "*Wake Them* If You Dare"], "wake", 3), (["Read The *Warning*", "Learn The *Pattern*"], "slam", 4), (["Get Hit? *Use It*", "Take The Heat. *Use It*"], "boss", 3), (["Then *End It*", "*Finish* Them"], "bosskill", 2)], end="bosskill", tags="#bossfight #indiegame"),
 "minotaur": boss("frost_minotaur", "The Minotaur", ["Only *Fire* Can\nHurt Him", "He *Freezes* The Stage\nTo Kill You", "The Final Boss\nOf The *Ice World*", "Ice Minotaur.\n*Good Luck*"], [(["He *Stomps*. Ice Rises", "Every Stomp Builds *Platforms*"], "slam", 3), (["Climb To The *Fire*", "Steal The *Fire*"], "boss", 3), (["Hit Him While You're *Hot*", "Now Hit *Back*"], "boss", 3)], "#bossfight #minotaur"),
 "gatekeeper": boss("frost_gatekeeper", "The Gatekeeper", ["The Door\n*Fights Back*", "This Gate Has\nA *Heartbeat*", "He Guards The\n*Ice World*"], [(["Watch The *Core*", "The *Core* Is Open"], "boss", 3), (["Read The *Warning*", "Move. *Now*"], "slam", 2), (["*Break* The Gate", "Open It *Yourself*"], "boss", 3)], "#bossfight #indiegame"),
 "lockjaw": boss("wilds_lockjaw", "The Lockjaw", ["Two Mouths.\n*Two Elements*", "It Spits What You *Need*", "This Plant Wants\nYour *Soul*"], [(["Match The *Color*", "Fire Mouth. *Ice Mouth*"], "boss", 4), (["Take The Hit. *Use It*", "Its Attack Is Your *Ammo*"], "boss", 3)], "#bossfight #plants"),
 "rootmother": boss("wilds_rootmother", "The Rootmother", ["The Jungle Has\nA *Mother*", "She's Made Of *Bark*.\nYou Have *Fire*", "Don't Wake\n*The Rootmother*"], [(["Burn The *Bark*", "Only *Fire* Opens Her"], "boss", 4), (["Roots From *Below*", "Watch The *Ground*"], "boss", 3)], "#bossfight #jungle"),
 "bellows": boss("ember_bellows", "The Bellows", ["A Furnace\nWith *Legs*", "He *Breathes* Fire.\nYou Ride The *Steam*", "Run *Under* Him"], [(["Ride The *Steam*", "Steam Is Your *Elevator*"], "boss", 3), (["When He Leaps, *Run*", "Get *Under* It"], "slam", 3)], "#bossfight #steampunk"),
 "wyrm": boss("ember_wyrm", "The Magma Wyrm", ["Something Lives\nIn The *Lava*", "Only *Ice* Stops\nThe Wyrm", "The Volcano\n*Bites*"], [(["Cool It *Down*", "Hit It With *Ice*"], "boss", 4), (["It *Dives*. You *Jump*", "Listen For The *Lava*"], "boss", 3)], "#bossfight #dragon"),
 "knight": boss("astral_knight", "The Mirror Knight", ["He Blocks\n*Everything*", "Shoot Him\nIn The *Back*", "His Shield Has\n*One Problem*"], [(["Front? *Blocked*", "Never The *Front*"], "boss", 3), (["Use The *Portals*", "Shoot *Through* The Door"], "boss", 4)], "#bossfight #knight"),
 "astronomer": boss("astral_astronomer", "The Astronomer", ["He Throws\nThe *Sky* At You", "Send It *Back*", "This Boss Rains\n*Stars*"], [(["Fists From The *Sky*", "Look *Up*"], "boss", 3), (["His Stars Work On *Him* Too", "*Return* To Sender"], "boss", 4)], "#bossfight #space"),
}
# Chibi PseudoGod watching. pose, mood words.
REACT = {"deaths": [("v2_21", "Bruh"), ("v2_30", "WHAT"), ("v3_22", "I'm Done"), ("v2_10", "AGAIN?!"), ("v2_02", "Nope"), ("v2_11", "Oh No")], "close": [("v2_11", "NO NO NO"), ("v2_30", "HOW"), ("v3_02", "LET'S GO"), ("v2_13", "HE LIVED")], "bossrush": [("v2_30", "He's HUGE"), ("v2_10", "Fight Me"), ("v3_02", "YESSS"), ("v3_33", "Easy")], "rebound": [("v1_03", "Wait"), ("v2_30", "WHAT"), ("v2_13", "AGAIN"), ("v3_12", "So Smooth")], "blast": [("v1_03", "Wait For It"), ("v2_30", "BOOM"), ("v3_02", "LET'S GO"), ("v2_31", "Too Easy")], "canyou": [("v2_31", "Could You?"), ("v2_21", "Nope"), ("v3_20", "Train Harder"), ("v3_13", "Your Turn")]}
REACT_HOOKS = {"deaths": ["The Dev Reacts To\nHis Own AI *Dying*", "Watching My AI Play.\nI Need A *Nap*", "POV: You Made\nThe Game *Too Hard*"], "close": ["The Dev Can't\n*Watch* This", "My *Heart* Can't\nTake This"], "bossrush": ["The Dev Reacts\nTo His Own *Bosses*", "I Made This Boss.\nI *Regret* It"], "rebound": ["The Dev Discovers\nHis *Own* Mechanic", "He Did *WHAT*\nWith A Moth?"], "blast": ["Wait For The *Blast*", "The Dev's *Favorite* Move"], "canyou": ["The Dev Thinks\nYou *Can't* Beat It", "PseudoGod Has\n*Doubts* About You"]}
MISSION_HOOKS = ["Free Game.\n*Bigger Mission*", "Play The Game.\nJoin The *Mission*", "What If $1 Could\nPick The *Future?*", "This Game Is Free.\nThe *Idea* Behind It Isn't Small", "AI Should Belong\nTo *Everyone*", "Why Is This Game\n*Free?*", "A Game Studio Trying\nTo Help *Humanity*"]
MISSION_STEPS = [["Built With *AI*", "Made With *AI*. So It's *Free*"], ["One *Open-Source* Idea Each", "People Share *One Idea*"], ["*$1 = 1 Vote*", "Every Dollar Is *One Vote*"], ["Best Ideas *Win*", "The Best Ideas *Rise*"], ["Help Save *Humanity*", "That's The *Mission*"]]
SPEED_HOOKS = ["AI Speedrun:\n*{name}*", "Can You Beat\n*{time}?*", "My AI Runs {name}\nIn *{time}*", "The Bot Does It\nIn *{time}*", "{time}.\n*Your Turn*"]
