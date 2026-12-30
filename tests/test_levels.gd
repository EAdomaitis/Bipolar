extends SceneTree
## A bot plays every timed level to the end, and its run is raced, watched and saved.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_levels.gd
## LEVELS=drones,magma plays only those.

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _open(info: Dictionary, rival := "", watch := false) -> MovementRoom:
	Game.level = info
	Game.rival = rival
	Game.is_watching = watch
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	return room


func _run() -> void:
	Records.folder = "user://test_levels_%d" % OS.get_process_id()
	var wanted := OS.get_environment("LEVELS")
	var levels := []
	for world: String in ["tutorial", "wilds", "ember", "frost", "astral", "fortress", "targets", "puzzles", "next", "arena"]:
		levels.append_array(Game.built_levels(world).filter(func(l: Dictionary) -> bool: return not l.get("is_lab", false)))
	for info: Dictionary in levels:
		if wanted != "" and info.id not in wanted.split(","):
			continue
		await _test_level(info)
	Records.erase_best()
	DirAccess.remove_absolute(Progress.path())
	DirAccess.remove_absolute(Achievements.path())
	DirAccess.remove_absolute(Records.folder)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_level(info: Dictionary) -> void:
	var room := _open(info)
	var log: Array[String] = []
	var player := room.player
	player.respawned.connect(func() -> void: log.append("BACK"))
	room.thermal.fell_in.connect(func() -> void: log.append("splash %s step %d" % [player.global_position, player.temperature.step]))
	player.rebounded.connect(func(_w: Vector2) -> void: log.append("launch %s" % player.global_position))
	player.was_hurt.connect(func(e: StringName) -> void: log.append("hurt %s %.0f" % [e, player.global_position.x]))
	player.temperature.changed.connect(func(step: int, cause: StringName) -> void: log.append("%d %s %.0f" % [step, cause, player.global_position.x]))
	room.pieces.target_broken.connect(func(target: Piece) -> void: log.append("broke %d at %.2f" % [room.pieces.targets().find(target), room.trial.ticks / 60.0]))
	check(is_finite(room.level.goal.x) or not room.pieces.targets().is_empty(), "%s has an end" % info.name)
	var bot := LevelBot.new(room)
	player.controls = bot
	await bot.play(info.id)
	for i in 30:
		await physics_frame
	var is_done := room.trial.phase == TimeTrial.Phase.DONE
	check(is_done, "%s: a bot finishes it (%s, x %.0f, y %.0f)" % [info.name, GhostRun.time_text(room.trial.ticks), player.global_position.x, player.global_position.y])
	check(EnemySheets.late.is_empty(), "every enemy picture was loaded before it started %s" % [EnemySheets.late])
	print("      ", ", ".join(log))
	print("      twitches stopped: %d" % bot.turns_refused)
	var end := player.global_position
	var ticks := room.trial.ticks
	var burned := room.thermal.thorns.map(func(t: ThermalField.Thorn) -> bool: return t.is_lit)
	room.free()
	if not is_done:
		return
	Records._loaded.clear()
	var saved := Records.run_of("best", info)
	check(saved != null and saved.ticks == ticks, "its time is saved and read back")
	if saved == null:
		return
	if OS.get_environment("RECORD") != "":
		# Keeps the bot's run as the level's Claude time.
		DirAccess.make_dir_recursive_absolute("res://data/records/claude")
		FileAccess.open("res://data/records/claude/%s.json" % info.id, FileAccess.WRITE).store_string(JSON.stringify(saved.to_dict()))
	room = _open(info, "best", true)
	for i in ticks + 30:
		await physics_frame
	check(room.trial.phase == TimeTrial.Phase.DONE and room.player.global_position.distance_to(end) < 2.0, "watching the run ends in the same place")
	check(room.thermal.thorns.map(func(t: ThermalField.Thorn) -> bool: return t.is_lit) == burned, "and the same thorns burn")
	check(Records.run_of("best", info).ticks == ticks, "watching does not change the best time")
	room.free()
