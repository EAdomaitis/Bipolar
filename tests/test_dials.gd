extends SceneTree
## The arena's challenges: the dials, the bounce and the extra jumps, and that nobody finishes one without changing a thing.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_dials.gd
## test_levels.gd shows that each can be finished once the rules are changed.

var _checks := 0
var _failures := 0


## A quick player on the usual settings: jumps late, dashes in the air, climbs walls and rebounds.
class Quick:
	extends PlayerControls
	var player: Player
	var dash_at := 3
	var _t := 0
	var _air := 0

	func poll() -> void:
		_t += 1
		var is_down := player.is_on_floor()
		_air = 0 if is_down else _air + 1
		move = 1.0
		up = player.is_aiming_rebound and dash_at < 30
		var is_edge := is_down and not player.test_move(player.global_transform.translated(Vector2(14, 0)), Vector2(0, 6))
		var wants_jump := is_edge or player.wall_side != 0 and _t % 14 < 9 or _air > 0 and _air < 22
		jump_pressed = wants_jump and not jump_held
		jump_held = wants_jump
		dash_pressed = not is_down and _air == dash_at or is_down and _t % 24 == 0
		dash_held = not (is_down and _t % 24 == 23)
		var is_near := not is_down and not player.is_aiming_rebound and player.rebound_field.nearest(player.chest(), 60.0) != null
		rebound_pressed = is_near and not rebound_held
		rebound_held = is_near


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func challenges() -> Array:
	return Game.built_levels("arena").filter(func(l: Dictionary) -> bool: return not l.get("is_lab", false))


func open(info: Dictionary) -> MovementRoom:
	Game.level = info
	Game.place = "arena"
	Game.rival = ""
	Game.is_watching = false
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	return room


func press(key: Key) -> void:
	for is_down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = is_down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _run() -> void:
	Records.folder = "user://test_dials_%d" % OS.get_process_id()
	Options.save_path = Records.folder + "_options.json"
	MusicSettings.save_path = Records.folder + "_music.json"
	Online.save_path = Records.folder + "_online.json"
	Online.is_on = false
	_test_data()
	await _test_moves()
	await _test_panel()
	await _test_usual()
	await _test_free_rooms()
	Records.erase_best()
	for path: String in [Records.folder, Progress.path(), Achievements.path(), Options.save_path, MusicSettings.save_path, Online.save_path]:
		DirAccess.remove_absolute(path)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	check(challenges().size() == 7, "the arena has seven challenges")
	for info: Dictionary in challenges():
		var level := LevelData.load_file(Game.level_path(info))
		check(not level.dials.is_empty() and level.goal.is_finite(), "%s has dials and an end" % info.name)
		check(Online.board_of(info) == "", "%s keeps its times on this device" % info.name)
	check("arena" not in Speedrun.choices() and Speedrun.levels_of("arena").is_empty(), "the arena is not a speedrun")
	var base := {"spawn": [0, 0], "bounds": [0, 0, 100, 100]}
	for bad: Variant in [[{"key": "script", "from": 0, "to": 1}], [{"key": "bounce", "from": 2, "to": 1}], [{"key": "bounce"}], ["x", 3, null], "x", [{"key": "bounce", "from": "a", "to": []}]]:
		check(LevelData.from_dict(base.merged({"dials": bad})).dials.is_empty(), "a dial that makes no sense is left out %s" % [bad])
	var wild := LevelData.from_dict(base.merged({"dials": [{"key": "rise_time", "from": 0, "to": 90}]})).dials
	check(wild.size() == 1 and wild[0].from > 0.05 and wild[0].to < 2.0, "and one that goes too far is held back")
	check(not MovementTuning.new().to_dict().has("bounce") and not JSON.stringify(Records.official_tuning()).contains("extra_jumps"), "the experiments are not part of the official speed, so no saved time is lost")


func _test_moves() -> void:
	var room := open(challenges()[2])
	var player := room.player
	var hands := LevelBot.new(room)
	player.controls = hands
	await steps(20)
	var highest := func(count: int) -> float:
		var top := 0.0
		for i in count:
			await physics_frame
			top = minf(top, player.global_position.y)
		return -top
	hands.keys = "j"
	var first: float = await highest.call(60)
	hands.keys = ""
	await steps(30)
	check(absf(first - 80.0) < 3.0 and player.is_on_floor(), "with no bounce he lands and stays down (%.0f)" % first)
	player.tuning.bounce = 1.5
	hands.keys = "j"
	await steps(20)
	hands.keys = ""
	var later: float = await highest.call(260)
	check(later > 260.0, "over 1, each bounce goes higher (%.0f)" % later)
	hands.keys = "d"
	await steps(150)
	check(player.is_on_floor(), "holding down keeps him on the ground")
	player.tuning.bounce = 0.0
	var jumps := [0]
	player.jumped.connect(func() -> void: jumps[0] += 1)
	for extra in [0, 3]:
		player.respawn(room.level.spawn + Vector2(0, -700))
		player.tuning.extra_jumps = extra
		await steps(12) # Past the moment a late jump still counts.
		jumps[0] = 0
		for i in 6:
			hands.keys = "j"
			await steps(3)
			hands.keys = ""
			await steps(3)
		check(jumps[0] == extra, "with %d extra jumps he can jump %d times in the air" % [extra, jumps[0]])
	room.free()


func _test_panel() -> void:
	var info: Dictionary = challenges()[0]
	var room := open(info)
	await steps(10)
	var usual := Records.official_tuning()
	check(room.dials != null and is_equal_approx(room.player.tuning.rise_time, usual.rise_time), "a challenge starts at the official speed")
	await press(KEY_TAB)
	check(paused and room.dials.is_open() and room.dials._preview.visible, "Tab opens the dials and stops the world")
	var before := room.trial.ticks
	await press(KEY_RIGHT)
	check(room.player.tuning.rise_time > usual.rise_time, "right turns one up at once")
	for i in 40:
		await press(KEY_RIGHT)
	check(is_equal_approx(room.player.tuning.rise_time, room.level.dials[0].to), "as far as it goes")
	await press(KEY_TAB)
	check(not paused and not room.dials.is_open() and room.trial.ticks == before, "Tab closes them, and the clock has not moved")
	room.restart()
	check(is_equal_approx(room.player.tuning.rise_time, room.level.dials[0].to), "a restart keeps them")
	await steps(5)
	await press(KEY_ESCAPE)
	var labels := room.pause_menu._list.items.map(func(i: Dictionary) -> String: return i.label)
	check("Change the rules" in labels and "Leaderboard" in labels, "the pause menu leads to them too")
	room.pause_menu._list.items[labels.find("Change the rules")].act.call()
	check(room.dials.is_open() and not room.pause_menu.visible and paused, "and opens them")
	room.dials._reset()
	check(is_equal_approx(room.player.tuning.rise_time, usual.rise_time), "Back to normal does what it says")
	room.dials.close()
	room.free()
	paused = false
	room = open(Game.world("tutorial").levels[0])
	check(room.dials == null and room.player.tuning.bounce == 0.0 and room.player.tuning.extra_jumps == 0.0, "other levels have no dials and no experiments")
	room.free()


func _test_usual() -> void:
	for info: Dictionary in challenges():
		Dials.forget(info.id)
		var is_done := false
		for dash_at in [3, 14, 24, 32]:
			var room := open(info)
			var hands := Quick.new()
			hands.player = room.player
			hands.dash_at = dash_at
			room.player.controls = hands
			for i in 700:
				await physics_frame
				is_done = is_done or room.trial.phase == TimeTrial.Phase.DONE
			room.free()
		check(not is_done, "%s cannot be finished without changing the rules" % info.name)


## The free-play rooms can be crossed on the usual settings, and their gate goes back to the map.
func _test_free_rooms() -> void:
	for info: Dictionary in Game.built_levels("arena"):
		if not info.get("is_lab", false):
			continue
		var room := open(info)
		current_scene = room
		room.player.tuning.apply_dict(Records.official_tuning())
		check(room.trial == null and room.way_out != null and not Progress.has_finished(info), "%s has a gate and no clock" % info.name)
		if info.id == "arena":
			var bot := LevelBot.new(room)
			room.player.controls = bot
			await steps(2)
			await bot.go(1040)
			await bot.climb(60, 1130)
			await bot.go(1290)
			await bot.grab("ru", "rs")
			await bot.grab("ru", "rs", false)
			await bot.until(func() -> bool: return bot.room.player.is_on_floor(), "r")
			await bot.go(1700)
			await bot.grab("r", "r")
			await bot.go(2470)
			await bot.grab("r", "rs", true, 60)
			await bot.go(3120)
			await bot.go(3200, "")
			await bot.grab("r", "r")
			await bot.go(5020)
			check(not bot.has_given_up, "%s can be crossed without a fall" % info.name)
			await wait_for_gate()
		else:
			room.player.global_position = room.level.goal
			await wait_for_gate()
		check(Progress.has_finished(info), "%s is then marked as done" % info.name)
		check(current_scene is MapScreen and Game.place == "arena", "and the arena's map opens")
	Game.level = {}


func wait_for_gate() -> void:
	for i in 150:
		if current_scene is MapScreen:
			return
		await physics_frame
