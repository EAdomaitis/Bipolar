extends SceneTree
## Films one kind of enemy doing everything it does, close up: idle, attack, hurt, frozen, beaten. For checking its drawings in motion.
## KIND is its name in LevelData.ENEMIES. Run with --write-movie through quiet.sh, --resolution 960x540 --fixed-fps 60.
## Nothing here reads or writes the player's own files.

const VIEW := Vector2i(480, 270)
const WORLDS := {"snail": "luminous_wilds", "puppet": "luminous_wilds", "bat": "ember_sanctum", "crab": "ember_sanctum", "turret": "astral_ruins", "twin": "astral_ruins"}
const SPOTS := {"snail": -24, "crab": -20, "puppet": -190, "bat": -190, "turret": -110, "twin": -100}


class Still:
	extends PlayerControls
	func poll() -> void:
		pass


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var kind := OS.get_environment("KIND")
	var tag := "user://test_film_foes_%d" % OS.get_process_id()
	Records.folder = tag
	TuningStore.save_path = tag + "_t.json"
	MusicSettings.save_path = tag + "_m.json"
	Options.save_path = tag + "_o.json"
	root.content_scale_size = VIEW
	Options.shake = 0.0
	var y: int = SPOTS[kind]
	var foes := [{"kind": kind, "at": [0, y], "roam": 40}]
	if kind == "twin":
		foes = [{"kind": kind, "at": [-60, y], "roam": 20, "link": "t"}, {"kind": kind, "at": [60, y], "roam": 20, "link": "t"}]
	var data := {"name": "Film", "spawn": [-150, 0], "bounds": [-900, -600, 1800, 700], "solids": [[-900, 0, 1800, 50], [-60, y - 40, 120, 18]] if kind in ["bat", "puppet"] else [[-900, 0, 1800, 50]], "enemies": foes, "theme": WORLDS[kind]}
	var path := tag + ".json"
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data))
	var room: MovementRoom = load("res://scenes/combat_room.tscn").instantiate()
	room.level_path = path
	room.load_saved_settings = false
	root.add_child(room)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	room.player.controls = Still.new()
	var eye := Camera2D.new()
	room.add_child(eye)
	eye.zoom = Vector2.ONE * 1.5
	eye.global_position = Vector2(-45, -58 if kind in ["snail", "crab"] else -128 if kind == "bat" else -100)
	eye.make_current()
	var foe: Enemy = room.combat.enemies[0]
	var player := room.player
	foe.is_harmful = false # Its body passes through him, so the view stays clear.
	for one in room.find_children("*", "CanvasLayer", true, false):
		if one.layer > 0:
			one.hide()
	room.get_node("PathPreview").hide()
	# He stands near enough to be seen, and cannot be hurt out of his spot.
	var hold := func() -> void:
		player.global_position.x = -100.0 if kind != "snail" and kind != "crab" else -170.0
		pass
	for i in 60 * 7:
		if kind == "snail" and i == 170:
			room.combat.damage(foe, foe.takes(KelvinState.FIRE, 0))
		if kind == "snail" and i in [260, 330]:
			foe.set("_pop", 1.0)
		hold.call()
		await physics_frame
	room.combat.damage(foe, 0.4)
	foe.sore = 1.0
	for i in 60:
		hold.call()
		await physics_frame
	room.combat.freeze(foe)
	for i in 70:
		hold.call()
		await physics_frame
	foe.frozen = 0.01
	for i in 60:
		hold.call()
		await physics_frame
	if kind == "snail":
		quit()
		return
	if kind == "turret":
		room.combat.damage(foe, foe.health - 2.0)
		for i in 60 * 3:
			hold.call()
			await physics_frame
	room.combat.damage(foe, 99.0 if kind != "puppet" else foe.takes(KelvinState.FIRE, 0))
	for i in 60 * 2:
		hold.call()
		await physics_frame
	quit()
