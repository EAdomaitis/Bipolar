class_name RunRoom
extends RefCounted
## Plays tapes in the real game as fast as the computer can, with nothing drawn.

const SETTLE := 6

var tree: SceneTree
var info: Dictionary
var room: MovementRoom
var tape := Tape.new()
## How many steps it has played in all.
var played := 0
var fell := false


func _init(owner: SceneTree) -> void:
	tree = owner
	# Many steps for each picture nobody sees.
	Engine.max_physics_steps_per_frame = 60


## Keeps every save away from the player's own files.
static func use_scratch() -> void:
	Records.folder = "user://claudebot2_%d" % OS.get_process_id()


static func clean_scratch() -> void:
	for path in [Progress.path(), Achievements.path()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Records.erase_best()
	if DirAccess.dir_exists_absolute(Records.folder):
		DirAccess.remove_absolute(Records.folder)


static func find(id: String) -> Dictionary:
	for world: Dictionary in Game.catalog().worlds:
		for level: Dictionary in Game.built_levels(world.id):
			if level.id == id:
				return level
	return {}


func open(level: Dictionary) -> void:
	info = level
	if room != null:
		room.free()
	Game.level = info
	Game.rival = ""
	Game.is_watching = false
	room = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	tree.root.add_child(room)
	room.player.controls = tape
	room.player.respawned.connect(func() -> void: fell = true)


## Plays from the start until he finishes, falls, or `most` steps have gone by. `watch` is called after each step
## with its number, and stops the run by returning true.
## `source` makes other controls to record, once the level is ready.
## `fresh` opens the level again first, as a player would find it.
func play(keys: PackedInt32Array, most := 0, watch := Callable(), source := Callable(), fresh := false) -> Dictionary:
	if fresh:
		open(info)
	else:
		room.restart()
	tape.source = null
	tape.keys = keys
	tape.at = -1
	tape.poll()
	for i in SETTLE:
		await tree.physics_frame
	fell = false
	if source.is_valid():
		tape.keys = PackedInt32Array()
		tape.source = source.call(room)
	tape.at = 0
	var limit := most if most > 0 else tape.keys.size() + 60
	var trial := room.trial
	while tape.at < limit:
		await tree.physics_frame
		played += 1
		if trial.phase == TimeTrial.Phase.DONE:
			break
		if fell or (watch.is_valid() and tape.at > 0 and watch.call(tape.at - 1)):
			break
	return {"done": trial.phase == TimeTrial.Phase.DONE, "ticks": trial.ticks, "fell": fell, "at": room.player.global_position}
