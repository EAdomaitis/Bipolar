class_name LevelParts
extends RefCounted
## Everything that can be put in a level with the editor. To add a part, add one entry to PARTS.
##   key: the list it goes in, in a level file.     item: how a new one starts out.
##   match: which items of that list it is.         form: "box" and "strip" are drawn by dragging, "spot" is put down.
##   above: how high it sits over a floor, when it snaps to one.
##   digs: true to cut a hole in the ground for it.  body: where to click on it, around its place.
##   fields: what can be changed: {"key", "name", "pick": the values, "usual": when it has none}.

const GROUPS := ["Ground", "Moves", "Danger", "Puzzle", "Enemies", "Bosses"]
const WAYS := ["up", "right", "down", "left"]
const SECONDS := [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 5.0, 6.0, 8.0, 10.0]
const BODY := Rect2(-16, -16, 32, 32)

const ROAM := {"key": "roam", "name": "Roams", "pick": [1.0, 20.0, 40.0, 50.0, 70.0, 90.0, 120.0, 160.0, 240.0], "usual": 50.0}
const RETURNS := {"key": "returns", "name": "Comes back", "pick": [false, true], "usual": false}
const ELEMENT := {"key": "element", "name": "State", "pick": ["flow", "ice", "fire"], "usual": "flow"}

const PARTS: Array[Dictionary] = [
	{"id": "ground", "group": "Ground", "name": "Ground", "key": "solids", "item": [0, 0, 160, 96], "form": "box",
		"about": "Solid stone. Drag to draw it"},
	{"id": "dig", "group": "Ground", "name": "Dig", "key": "", "item": [0, 0, 96, 96], "form": "box",
		"about": "Cuts a hole in the ground. Drag over it"},
	{"id": "platform", "group": "Ground", "name": "Platform", "key": "platforms", "item": [0, 0, 80], "form": "strip",
		"about": "Thin ledge. Jump up through it, or drop down"},
	{"id": "crack", "group": "Ground", "name": "Cracked ice", "key": "pieces", "match": {"kind": "crack"}, "item": {"kind": "crack", "box": [0, 0, 96, 16], "hold": 0.5}, "form": "strip", "digs": true,
		"fields": [{"key": "hold", "name": "Holds for", "pick": [0.1, 0.2, 0.3, 0.5, 0.8, 1.2, 2.0], "usual": 0.5}],
		"about": "Breaks soon after he steps on it, and grows back"},
	{"id": "checkpoint", "group": "Ground", "name": "Checkpoint", "key": "checkpoints", "item": [0, 0], "form": "spot", "above": 0.0, "body": Rect2(-10, -44, 20, 44),
		"about": "He starts again here after a fall. It spins when he passes"},
	{"id": "crystal", "group": "Ground", "name": "Crystal", "key": "crystals", "item": [0, 0, 28], "form": "spot", "above": 0.0, "body": Rect2(-12, -28, 24, 28),
		"fields": [{"key": 2, "name": "Size", "pick": [16.0, 22.0, 28.0, 34.0, 42.0, 56.0]}],
		"about": "Only for looks. Glows to the music"},
	{"id": "sign", "group": "Ground", "name": "Sign", "key": "signs", "item": [0, 0, "HELLO"], "form": "spot", "body": Rect2(-50, -10, 100, 24),
		"about": "Words in the air. {jump} shows the player's own key"},

	{"id": "moth_flow", "group": "Moves", "name": "Flow moth", "key": "targets", "match": {"look": "moth", "element": "flow"}, "item": {"type": "float", "at": [0, 0], "element": "flow", "look": "moth"}, "form": "spot", "fields": [ELEMENT],
		"about": "Launch off it. Keeps him in Flow State"},
	{"id": "moth_ice", "group": "Moves", "name": "Ice moth", "key": "targets", "match": {"look": "moth", "element": "ice"}, "item": {"type": "float", "at": [0, 0], "element": "ice", "look": "moth"}, "form": "spot", "fields": [ELEMENT],
		"about": "Launch off it, and take in one step of ice"},
	{"id": "moth_fire", "group": "Moves", "name": "Fire moth", "key": "targets", "match": {"look": "moth", "element": "fire"}, "item": {"type": "float", "at": [0, 0], "element": "fire", "look": "moth"}, "form": "spot", "fields": [ELEMENT],
		"about": "Launch off it, and take in one step of fire"},
	{"id": "shooter", "group": "Moves", "name": "Orb shooter", "key": "targets", "match": {"type": "shooter"}, "item": {"type": "shooter", "at": [0, 0], "velocity": [-100, 0], "every": 1.5, "element": "flow"}, "form": "spot",
		"fields": [ELEMENT, {"key": "every", "name": "Every", "pick": SECONDS, "usual": 1.5}],
		"about": "Fires orbs to launch off. Drag its arrow to aim"},
	{"id": "orb", "group": "Moves", "name": "Rebound orb", "key": "targets", "match": {}, "item": {"type": "float", "at": [0, 0], "element": "flow"}, "form": "spot", "fields": [ELEMENT],
		"about": "A plain target to launch off"},
	{"id": "steam", "group": "Moves", "name": "Steam", "key": "pieces", "match": {"kind": "steam"}, "item": {"kind": "steam", "at": [0, 0], "reach": 200}, "form": "spot", "above": 0.0, "body": Rect2(-20, -40, 40, 40),
		"fields": [{"key": "every", "name": "Every", "pick": [0.0, 2.0, 3.0, 4.0, 5.0, 6.0], "usual": 0.0}],
		"about": "Lifts him up. Much faster in Fire State"},
	{"id": "hot", "group": "Moves", "name": "Magma floor", "key": "pieces", "match": {"kind": "hot"}, "item": {"kind": "hot", "box": [0, 0, 230], "height": 300}, "form": "strip", "above": 0.0,
		"about": "Sprint on it in Fire State, then jump sky high"},
	{"id": "slide", "group": "Moves", "name": "Ice slide", "key": "slides", "item": {"at": [0, 0], "way": "right", "drop": 240, "lip": 35}, "form": "spot", "above": 0.0,
		"fields": [{"key": "way", "name": "Goes", "pick": ["right", "left"]}, {"key": "lip", "name": "Lip", "pick": [0.0, 15.0, 25.0, 35.0, 45.0, 55.0], "usual": 35.0}],
		"about": "Ride it down, and jump at the lip to fly"},
	{"id": "portal", "group": "Moves", "name": "Portals", "key": "pieces", "match": {"kind": "portal"}, "item": {"kind": "portal", "a": [0, 0], "a_way": "left", "b": [160, 0], "b_way": "right", "hue": 0.78}, "form": "spot", "above": 31.0,
		"fields": [{"key": "a_way", "name": "First faces", "pick": WAYS}, {"key": "b_way", "name": "Second faces", "pick": WAYS}, {"key": "hue", "name": "Color", "pick": [0.12, 0.35, 0.55, 0.78, 0.92], "usual": 0.78}, {"key": "small", "name": "Shots only", "pick": [false, true], "usual": false}],
		"about": "In one, out of the other, at the same speed"},
	{"id": "lantern", "group": "Moves", "name": "Fire lantern", "key": "pieces", "match": {"kind": "lantern"}, "item": {"kind": "lantern", "at": [0, 0], "every": 6, "full": false}, "form": "spot",
		"fields": [{"key": "full", "name": "Full heat", "pick": [false, true], "usual": false}, {"key": "every", "name": "Relights in", "pick": SECONDS, "usual": 6.0}],
		"about": "Touch it to warm up one step"},
	{"id": "waterfall", "group": "Moves", "name": "Waterfall", "key": "pieces", "match": {"kind": "waterfall"}, "item": {"kind": "waterfall", "box": [0, 0, 24, 200], "stays": 6}, "form": "box",
		"fields": [{"key": "stays", "name": "Frozen for", "pick": [2.0, 3.0, 4.0, 6.0, 8.0, 12.0], "usual": 6.0}],
		"about": "Drags him down. Freeze it with ice to climb it"},

	{"id": "lava", "group": "Danger", "name": "Lava", "key": "pieces", "match": {"kind": "lava"}, "item": {"kind": "lava", "box": [0, 0, 160, 48]}, "form": "box", "digs": true,
		"fields": [{"key": "rise", "name": "Rises", "pick": [0.0, 40.0, 60.0, 80.0, 100.0, 130.0], "usual": 0.0}],
		"about": "Deadly. Drag to draw it. It digs its own hole"},
	{"id": "void", "group": "Danger", "name": "Star mist", "key": "pieces", "match": {"kind": "void"}, "item": {"kind": "void", "box": [0, 0, 160, 48]}, "form": "box", "digs": true,
		"about": "Falling in sends him back to the last checkpoint"},
	{"id": "water", "group": "Danger", "name": "Water", "key": "water", "item": [0, 0, 240, 64], "form": "box", "digs": true,
		"about": "Only an ice dash can cross it"},
	{"id": "thorns", "group": "Danger", "name": "Thorns", "key": "thorns", "item": [0, 0, 48, 96], "form": "box",
		"about": "In the way until fire burns them"},
	{"id": "vent", "group": "Danger", "name": "Frost vent", "key": "vents", "item": {"at": [0, 0], "way": "up", "reach": 90, "every": 2.5, "lasts": 1.0, "offset": 0.0}, "form": "spot", "above": 0.0, "body": Rect2(-14, -14, 28, 28),
		"fields": [{"key": "way", "name": "Blows", "pick": WAYS}, {"key": "every", "name": "Every", "pick": [1.5, 2.0, 2.5, 3.0, 4.0, 5.0], "usual": 2.6}, {"key": "lasts", "name": "Lasts", "pick": [0.4, 0.6, 0.8, 1.0, 1.4, 2.0], "usual": 0.9}, {"key": "offset", "name": "Waits", "pick": [0.0, 0.4, 0.8, 1.2, 1.6, 2.0], "usual": 0.0}],
		"about": "Cold air that comes and goes. One step colder"},
	{"id": "icicle", "group": "Danger", "name": "Icicle", "key": "pieces", "match": {"kind": "icicle"}, "item": {"kind": "icicle", "at": [0, 0], "grow": 4}, "form": "spot", "body": Rect2(-12, 0, 24, 44),
		"fields": [{"key": "grow", "name": "Grows in", "pick": SECONDS, "usual": 4.0}],
		"about": "Drops when he passes below. Then it is a step up"},
	{"id": "hot_room", "group": "Danger", "name": "Hot air", "key": "climates", "match": {"kind": "hot"}, "item": {"area": [0, 0, 480, 240], "kind": "hot", "every": 4}, "form": "box",
		"fields": [{"key": "every", "name": "A step every", "pick": SECONDS, "usual": 4.0}],
		"about": "Heats him up step by step while he is inside"},
	{"id": "cold_room", "group": "Danger", "name": "Blizzard", "key": "climates", "match": {"kind": "cold"}, "item": {"area": [0, 0, 480, 240], "kind": "cold", "every": 4}, "form": "box",
		"fields": [{"key": "every", "name": "A step every", "pick": SECONDS, "usual": 4.0}],
		"about": "Cools him down step by step while he is inside"},
	{"id": "avalanche", "group": "Danger", "name": "Avalanche", "key": "pieces", "match": {"kind": "avalanche"}, "item": {"kind": "avalanche", "from": -300, "starts": 0, "to": 1600, "speed": 225, "foot": 0}, "form": "spot", "above": 0.0, "body": Rect2(-14, -60, 28, 60),
		"fields": [{"key": "speed", "name": "Speed", "pick": [140.0, 180.0, 225.0, 260.0, 300.0], "usual": 240.0}],
		"about": "Chases him to the right once he passes this line"},

	{"id": "switch", "group": "Puzzle", "name": "Crystal switch", "key": "pieces", "match": {"kind": "switch"}, "item": {"kind": "switch", "at": [0, 0], "link": "", "stays": 0, "needs": ""}, "form": "spot", "links": true,
		"fields": [{"key": "stays", "name": "Stays on", "pick": [0.0, 1.0, 2.0, 3.0, 4.0, 6.0, 10.0], "usual": 0.0}, {"key": "needs", "name": "Needs", "pick": ["", "flow", "ice", "fire"], "usual": ""}],
		"about": "Shoot it to open what it is connected to"},
	{"id": "gate", "group": "Puzzle", "name": "Gate", "key": "pieces", "match": {"kind": "gate"}, "item": {"kind": "gate", "box": [0, 0, 16, 128], "link": ""}, "form": "box", "links": true,
		"fields": [{"key": "shut", "name": "Backwards", "pick": [false, true], "usual": false}],
		"about": "Connect it to switches, or to enemies that guard it"},
	{"id": "vine", "group": "Puzzle", "name": "Vine bridge", "key": "pieces", "match": {"kind": "vine"}, "item": {"kind": "vine", "box": [0, 0, 160], "link": ""}, "form": "strip", "links": true, "digs": true,
		"about": "A bridge that any fire burns away"},
	{"id": "fuse", "group": "Puzzle", "name": "Fuse", "key": "pieces", "match": {"kind": "fuse"}, "item": {"kind": "fuse", "path": [0, 0, 240, 0], "time": 5, "starts": 0, "starts_y": 0, "link": ""}, "form": "spot", "links": true,
		"fields": [{"key": "time", "name": "Burns for", "pick": [2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0, 15.0], "usual": 8.0}],
		"about": "Lights when he passes, and burns what it is connected to"},
	{"id": "mirror", "group": "Puzzle", "name": "Mirror", "key": "pieces", "match": {"kind": "mirror"}, "item": {"kind": "mirror", "at": [0, 0], "lean": "/"}, "form": "spot",
		"fields": [{"key": "lean", "name": "Leans", "pick": ["/", "\\"]}, {"key": "hangs", "name": "Hangs", "pick": [false, true], "usual": false}],
		"about": "Turns every shot by a right angle"},
	{"id": "bullseye", "group": "Puzzle", "name": "Target", "key": "pieces", "match": {"kind": "bullseye"}, "item": {"kind": "bullseye", "at": [0, 0]}, "form": "spot",
		"fields": [{"key": "breaks", "name": "Must break", "pick": [false, true], "usual": false}, {"key": "needs", "name": "Breaks from", "pick": ["", "flow", "ice", "fire"], "usual": ""},
			{"key": "across", "name": "Swings", "pick": [0.0, 20.0, 40.0, 60.0, 90.0], "usual": 0.0}, {"key": "rise", "name": "Bobs", "pick": [0.0, 20.0, 40.0, 60.0, 90.0], "usual": 0.0},
			{"key": "every", "name": "Every", "pick": [1.5, 2.0, 2.5, 3.0, 4.0, 5.0], "usual": 3.0}],
		"about": "Shots burst on it. If it must break, the finish waits for it"},
	{"id": "ice_wall", "group": "Puzzle", "name": "Ice wall", "key": "ice_walls", "item": [0, 0], "form": "spot", "above": 0.0, "body": Rect2(-24, -100, 48, 100),
		"about": "Only fire melts it"},

	{"id": "drone", "group": "Enemies", "name": "Flame drone", "key": "enemies", "match": {"kind": "drone"}, "item": {"kind": "drone", "at": [0, 0], "roam": 50}, "form": "spot", "above": 32.0, "fields": [ROAM, RETURNS],
		"about": "Breathes fire. Bait it into burning thorns"},
	{"id": "warden", "group": "Enemies", "name": "Warden", "key": "enemies", "match": {"kind": "warden"}, "item": {"kind": "warden", "at": [0, 0]}, "form": "spot", "fields": [RETURNS],
		"about": "Armored sides. Freeze it from above and stand on it"},
	{"id": "hopper", "group": "Enemies", "name": "Snow hopper", "key": "enemies", "match": {"kind": "hopper"}, "item": {"kind": "hopper", "at": [0, 0], "roam": 90}, "form": "spot", "above": 16.0, "fields": [ROAM, RETURNS],
		"about": "Leaps at him. Fire melts its shell"},
	{"id": "lancer", "group": "Enemies", "name": "Frost lancer", "key": "enemies", "match": {"kind": "lancer"}, "item": {"kind": "lancer", "at": [0, 0], "roam": 1}, "form": "spot", "above": 34.0, "fields": [ROAM, RETURNS],
		"about": "Aims, then fires an icicle. Launch off the icicle"},
	{"id": "snail", "group": "Enemies", "name": "Spring snail", "key": "enemies", "match": {"kind": "snail"}, "item": {"kind": "snail", "at": [0, 0], "roam": 40}, "form": "spot", "above": 24.0, "fields": [ROAM],
		"about": "Harmless. Fire opens it, and it throws him up high"},
	{"id": "puppet", "group": "Enemies", "name": "Vine puppet", "key": "enemies", "match": {"kind": "puppet"}, "item": {"kind": "puppet", "at": [0, 0], "roam": 1, "link": ""}, "form": "spot", "links": true, "fields": [RETURNS], "body": Rect2(-20, -10, 40, 90),
		"about": "Swings from here and drops seeds. Hang it up high"},
	{"id": "bat", "group": "Enemies", "name": "Cinder bat", "key": "enemies", "match": {"kind": "bat"}, "item": {"kind": "bat", "at": [0, 0], "roam": 1}, "form": "spot", "fields": [RETURNS],
		"about": "Hangs, then dives. Launch off it for fire"},
	{"id": "crab", "group": "Enemies", "name": "Kettle crab", "key": "enemies", "match": {"kind": "crab"}, "item": {"kind": "crab", "at": [0, 0], "roam": 60}, "form": "spot", "above": 20.0, "fields": [ROAM, RETURNS],
		"about": "Its steam lifts whoever is above it"},
	{"id": "turret", "group": "Enemies", "name": "Star turret", "key": "enemies", "match": {"kind": "turret"}, "item": {"kind": "turret", "at": [0, 0], "roam": 1}, "form": "spot", "above": 34.0,
		"fields": [{"key": "roam", "name": "Rings", "pick": [1.0, 100.0, 150.0, 200.0], "usual": 50.0}, RETURNS],
		"about": "Rings of stars: ice, then fire"},
	{"id": "twin", "group": "Enemies", "name": "Linked twin", "key": "enemies", "match": {"kind": "twin"}, "item": {"kind": "twin", "at": [0, 0], "roam": 20, "link": ""}, "form": "spot", "above": 34.0, "links": true, "fields": [ROAM],
		"about": "Connect two. Beat both quickly, or they come back"},

	{"id": "gatekeeper", "group": "Bosses", "name": "Gatekeeper", "key": "enemies", "match": {"kind": "gatekeeper"}, "item": {"kind": "gatekeeper", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "frost_gatekeeper"},
	{"id": "minotaur", "group": "Bosses", "name": "Minotaur", "key": "enemies", "match": {"kind": "minotaur"}, "item": {"kind": "minotaur", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "frost_minotaur"},
	{"id": "lockjaw", "group": "Bosses", "name": "Lockjaw", "key": "enemies", "match": {"kind": "lockjaw"}, "item": {"kind": "lockjaw", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "wilds_lockjaw"},
	{"id": "rootmother", "group": "Bosses", "name": "Rootmother", "key": "enemies", "match": {"kind": "rootmother"}, "item": {"kind": "rootmother", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "wilds_rootmother"},
	{"id": "bellows", "group": "Bosses", "name": "Bellows", "key": "enemies", "match": {"kind": "bellows"}, "item": {"kind": "bellows", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "ember_bellows"},
	{"id": "wyrm", "group": "Bosses", "name": "Magma wyrm", "key": "enemies", "match": {"kind": "wyrm"}, "item": {"kind": "wyrm", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "ember_wyrm"},
	{"id": "mirror_knight", "group": "Bosses", "name": "Mirror knight", "key": "enemies", "match": {"kind": "mirror_knight"}, "item": {"kind": "mirror_knight", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "astral_knight"},
	{"id": "astronomer", "group": "Bosses", "name": "Astronomer", "key": "enemies", "match": {"kind": "astronomer"}, "item": {"kind": "astronomer", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "astral_astronomer"},
	{"id": "imbalance", "group": "Bosses", "name": "The Imbalance", "key": "enemies", "match": {"kind": "imbalance"}, "item": {"kind": "imbalance", "at": [0, 0], "arena": [0, 0, 760, 304]}, "form": "spot", "room": "fortress_imbalance"},
	# Comes with The Imbalance, so it is not in the list to pick from.
	{"id": "half", "group": "", "name": "The Imbalance", "key": "enemies", "match": {"kind": "half"}, "item": {"kind": "half", "at": [0, 0]}, "form": "spot"},

	# Every level has one of each. They can be moved but never removed.
	{"id": "spawn", "group": "", "name": "Start", "key": "spawn", "item": [0, 0], "form": "spot", "above": 0.0, "body": Rect2(-12, -44, 24, 44), "about": "Where Kelvin starts"},
	{"id": "goal", "group": "", "name": "Finish", "key": "goal", "item": [0, 0], "form": "spot", "above": 0.0, "body": Rect2(-28, -62, 56, 62), "about": "Where the level ends. Shut while a boss still stands"},
]

const BOSS_BODY := Rect2(-34, -96, 68, 96)
## Numbers that are places, next to "at", "box" and so on. They move along with their item.
const LOOSE_X := {"fuse": ["starts"], "avalanche": ["from", "starts", "to"]}
const LOOSE_Y := {"fuse": ["starts_y"], "avalanche": ["top", "foot"], "lava": ["starts", "top"]}


static func part(id: String) -> Dictionary:
	for entry in PARTS:
		if entry.id == id:
			return entry
	return {}


static func in_group(group: String) -> Array[Dictionary]:
	return PARTS.filter(func(p: Dictionary) -> bool: return p.group == group)


## Which part an item from a level file is, or an empty dictionary.
static func part_of(key: String, item: Variant) -> Dictionary:
	for entry in PARTS:
		if entry.key != key or item is Array != entry.item is Array:
			continue
		var wanted: Dictionary = entry.get("match", {})
		if item is Array or wanted.keys().all(func(k: String) -> bool: return is_same(item.get(k, "flow" if k == "element" else null), wanted[k])):
			return entry
	return {}


static func about(entry: Dictionary) -> String:
	return entry.get("about", "Puts down the whole boss room, with everything the fight needs" if entry.has("room") else "")


# Where things are.

## The numbers of the box an item covers, to read or change. Empty for things that only have a place.
static func box_of(entry: Dictionary, item: Variant) -> Array:
	if entry.form == "spot":
		return []
	return item if item is Array else item.get("area", item.get("box", []))


static func place_of(entry: Dictionary, item: Variant) -> Vector2:
	var box := box_of(entry, item)
	if not box.is_empty():
		return Vector2(box[0], box[1])
	if item is Array:
		return Vector2(item[0], item[1])
	for key: String in ["at", "a", "path"]:
		if item.has(key):
			return Vector2(item[key][0], item[key][1])
	return Vector2(item.get("starts", 0.0), item.get("foot", 0.0))


## What to click on, and what gets outlined.
static func rect_of(entry: Dictionary, item: Variant) -> Rect2:
	var box := box_of(entry, item)
	if not box.is_empty():
		return Rect2(box[0], box[1], maxf(box[2], 4.0), maxf(box[3], 4.0) if box.size() > 3 else 12.0)
	var at := place_of(entry, item)
	match entry.id:
		"portal":
			return Rect2(at, Vector2.ZERO).expand(Vector2(item.b[0], item.b[1])).grow(20.0)
		"fuse":
			var area := Rect2(at, Vector2.ZERO)
			for i in range(0, item.path.size() - 1, 2):
				area = area.expand(Vector2(item.path[i], item.path[i + 1]))
			return area.grow(8.0)
		"slide":
			return Rect2(at, Vector2.ZERO).expand(_lip(item)).grow(8.0)
		"crystal":
			return Rect2(at.x - item[2] * 0.4, at.y - item[2], item[2] * 0.8, item[2])
	var body: Rect2 = entry.get("body", BOSS_BODY if entry.has("room") else BODY)
	return Rect2(at + body.position, body.size)


static func _lip(item: Dictionary) -> Vector2:
	var side := 1.0 if item.way == "right" else -1.0
	return Vector2(item.at[0] + side * (item.get("drop", 200.0) + 109.0), item.at[1] + item.get("drop", 200.0) + 40.0)


## Whether a click at a point is on it. Portals and fuses are mostly air.
static func is_hit(entry: Dictionary, item: Variant, at: Vector2, spare := 0.0) -> bool:
	match entry.id:
		"portal":
			return at.distance_to(Vector2(item.a[0], item.a[1])) < 24.0 + spare or at.distance_to(Vector2(item.b[0], item.b[1])) < 24.0 + spare
		"fuse":
			for i in range(0, item.path.size() - 3, 2):
				var near := Geometry2D.get_closest_point_to_segment(at, Vector2(item.path[i], item.path[i + 1]), Vector2(item.path[i + 2], item.path[i + 3]))
				if near.distance_to(at) < 8.0 + spare:
					return true
			return false
	return rect_of(entry, item).grow(spare).has_point(at)


static func shift(entry: Dictionary, item: Variant, by: Vector2) -> void:
	if item is Array:
		item[0] += by.x
		item[1] += by.y
		return
	for key: String in ["at", "to", "a", "b", "box", "area", "arena"]:
		if item.get(key) is Array:
			item[key][0] += by.x
			item[key][1] += by.y
	if item.get("path") is Array:
		for i in range(0, item.path.size() - 1, 2):
			item.path[i] += by.x
			item.path[i + 1] += by.y
	for key: String in LOOSE_X.get(entry.id, []):
		if item.has(key):
			item[key] += by.x
	for key: String in LOOSE_Y.get(entry.id, []):
		if item.has(key):
			item[key] += by.y
	if entry.id == "slide" and item.has("base"):
		item.base += by.y


# Handles: small squares to drag, for size, reach and second places.

static func handles(entry: Dictionary, item: Variant) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var box := box_of(entry, item)
	if not box.is_empty():
		var area := rect_of(entry, item)
		var is_strip: bool = entry.form == "strip"
		for x: int in [-1, 0, 1]:
			for y: int in [-1, 0, 1]:
				if (x == 0 and y == 0) or (is_strip and y != 0):
					continue
				found.append({"id": Vector2i(x, y), "at": area.get_center() + Vector2(x, y) * area.size * 0.5})
	var at := place_of(entry, item)
	match entry.id:
		"moth_flow", "moth_ice", "moth_fire", "orb":
			found.append({"id": "to", "at": Vector2(item.to[0], item.to[1]) if item.has("to") else at + Vector2(30, 0)})
		"shooter":
			found.append({"id": "aim", "at": at + Vector2(item.velocity[0], item.velocity[1]) * 0.6})
		"portal":
			found.append({"id": "a", "at": at})
			found.append({"id": "b", "at": Vector2(item.b[0], item.b[1])})
		"fuse":
			for i in range(0, item.path.size() - 1, 2):
				found.append({"id": i, "at": Vector2(item.path[i], item.path[i + 1])})
			found.append({"id": "starts", "at": Vector2(item.get("starts", at.x), item.get("starts_y", at.y))})
		"steam":
			found.append({"id": "reach", "at": at - Vector2(0, item.get("reach", 200.0))})
		"vent":
			found.append({"id": "reach", "at": at + _way(item.way) * item.get("reach", 90.0)})
		"hot":
			found.append({"id": "height", "at": Vector2(box[0] + box[2] * 0.5, box[1] - item.get("height", 300.0))})
		"slide":
			found.append({"id": "drop", "at": _lip(item)})
		"lava":
			if item.get("rise", 0.0) > 0.0:
				found.append({"id": "top", "at": Vector2(box[0] + box[2] * 0.5, item.get("top", box[1] - 400.0))})
		"avalanche":
			for key: String in ["from", "to"]:
				found.append({"id": key, "at": Vector2(item.get(key, at.x), at.y - 30.0)})
	return found


static func _way(way: String) -> Vector2:
	return {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(way, Vector2.UP)


## Drags one handle to a place.
static func pull(entry: Dictionary, item: Variant, id: Variant, to: Vector2) -> void:
	var at := place_of(entry, item)
	if id is Vector2i:
		_pull_edge(box_of(entry, item), id, to)
		return
	if id is int:
		item.path[id] = to.x
		item.path[id + 1] = to.y
		return
	match id:
		"to" when entry.id == "avalanche":
			item.to = maxf(to.x, item.get("starts", to.x) + 40.0)
		"to":
			if to.distance_to(at) < 34.0:
				item.erase("to")
				item.erase("time")
			else:
				item.to = [to.x, to.y]
				item.time = snappedf(clampf(to.distance_to(at) / 60.0, 1.0, 12.0), 0.1)
		"aim":
			var velocity := ((to - at) / 0.6).limit_length(400.0)
			if velocity.length() > 30.0:
				item.velocity = [roundf(velocity.x), roundf(velocity.y)]
		"a", "b":
			item[id] = [to.x, to.y]
		"starts":
			item.starts = to.x
			item.starts_y = to.y
		"reach":
			var way := _way(item.get("way", "up"))
			item.reach = clampf((to - at).dot(way), 24.0, 600.0)
		"height":
			item.height = clampf(at.y - to.y, 80.0, 900.0)
		"drop":
			item.drop = clampf(to.y - at.y - 40.0, 60.0, 1200.0)
			item.erase("base")
		"top":
			item.top = minf(to.y, at.y - 40.0)
		"from":
			item.from = minf(to.x, item.get("starts", to.x) - 40.0)


static func _pull_edge(box: Array, edge: Vector2i, to: Vector2) -> void:
	for axis in 2:
		if edge[axis] == 0 or box.size() <= axis + 2:
			continue
		var low: float = box[axis]
		var high: float = box[axis] + box[axis + 2]
		if edge[axis] < 0:
			low = minf(to[axis], high - 8.0)
		else:
			high = maxf(to[axis], low + 8.0)
		box[axis] = low
		box[axis + 2] = high - low


# Values.

static func value_of(item: Variant, field: Dictionary) -> Variant:
	return item[field.key] if item is Array else item.get(field.key, field.get("usual", field.pick[0]))


## The next or previous value in the list, or the closest one if it has a value of its own.
static func change(item: Variant, field: Dictionary, by: int) -> void:
	var now: Variant = value_of(item, field)
	var at: int = field.pick.find(now)
	if at < 0 and (now is float or now is int):
		at = 0
		for i in field.pick.size():
			if absf(field.pick[i] - now) < absf(field.pick[at] - now):
				at = i
		if (field.pick[at] - now) * by > 0.0:
			at -= by
	item[field.key] = field.pick[posmod(at + by, field.pick.size())]
	if field.key is String and field.key == "rise" and item.has("box") and not item.has("top"):
		item.top = item.box[1] - 400.0


static func value_text(item: Variant, field: Dictionary) -> String:
	var value: Variant = value_of(item, field)
	if value is bool:
		return "yes" if value else "no"
	if value is String:
		return "any" if value == "" else "back" if value == "\\" else value
	if field.key is String and field.key in ["every", "lasts", "offset", "hold", "stays", "grow", "time"]:
		return "for good" if value == 0.0 and field.key == "stays" else "always" if value == 0.0 and field.key == "every" else String.num(value, 2).trim_suffix(".0") + "s"
	if field.key is String and field.key == "rise" and value == 0.0:
		return "no"
	return String.num(value, 2).trim_suffix(".0")
