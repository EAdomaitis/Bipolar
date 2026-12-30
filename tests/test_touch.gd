extends SceneTree
## The buttons on the screen for phones and tablets.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_touch.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Records.folder = "user://test_touch_%d" % OS.get_process_id()
	# Never the player's own files.
	TuningStore.save_path = Records.folder + "_tuning.json"
	MusicSettings.save_path = Records.folder + "_music.json"
	Options.save_path = Records.folder + "_options.json"
	Online.save_path = Records.folder + "_online.json"
	Options.load_saved()
	Options.switches.open_all = true
	await _test_menus()
	await _test_map()
	await _test_playing()
	await _test_pages()
	await _test_turning()
	Records.erase_best()
	for path: String in [Records.folder, TuningStore.save_path, MusicSettings.save_path, Options.save_path, Progress.path(), Achievements.path(), Speedrun.path()]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func finger(at: Vector2, down := true, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	await steps(2)


func slide(at: Vector2, index := 0, by := Vector2.ZERO) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_final_transform() * at
	event.relative = by
	Input.parse_input_event(event)
	await steps(2)


func tap(at: Vector2) -> void:
	await finger(at)
	await finger(at, false)


func tap_row(list: MenuList, index: int) -> void:
	await tap(list.get_global_transform_with_canvas() * Vector2(0, index * list.row + 5.0))


func controls() -> TouchControls:
	return TouchControls._made


func at(act: String) -> Vector2:
	for button in controls().buttons():
		if button.act == act:
			return button.at
	return Vector2(-999, -999)


func _test_menus() -> void:
	TitleScreen.needs_click = true
	Game.open_title(self)
	await steps(5)
	check(not TouchControls.is_on, "with a keyboard there are no buttons on the screen")
	await tap(Vector2(320, 180))
	check(TouchControls.is_on and not TitleScreen.needs_click and current_scene is TitleScreen, "the first tap opens the menu and picks nothing")
	check(controls().mode() == TouchControls.Mode.NONE, "menus have no buttons over them")
	Progress._load().finished["first_steps"] = true
	await tap_row((current_scene as TitleScreen)._list, 0)
	await steps(5)
	check(current_scene is MapScreen, "a tap on Start opens the map")
	Progress._load().finished.erase("first_steps")


func _test_map() -> void:
	var map: MapScreen = current_scene
	# New worlds arrive first.
	for i in 2400:
		if not map.is_arriving():
			break
		await physics_frame
	var goal := map._spots[0]
	await tap(map._spot_middle(goal) + Vector2(0, -20))
	await steps(60)
	check(current_scene is MapScreen and Game.place == "tutorial", "a tap on a world walks there and opens it")
	map = current_scene
	MapScreen._last_spot.clear()
	map._at = map._spots[0]
	await tap(map._spot_middle(map._spots[2]))
	check(not map._way.is_empty() and map._way_to(map._spots[2]).all(map.can_walk), "a tap on a level sends him along the path")
	await steps(200)
	check(map.place_here() == 2 and map._list.visible, "and he opens it when he gets there")
	check(controls().mode() == TouchControls.Mode.NONE, "the card needs no buttons")
	await tap_row(map._list, map._list.items.size() - 1)
	check(not map._list.visible and controls().mode() == TouchControls.Mode.BACK, "Back closes the card")
	await tap(Vector2(320, 340))
	check(map._way.is_empty(), "a tap on the sea does nothing")
	await tap(at("pause"))
	await steps(5)
	check(current_scene is MapScreen and Game.place == "", "the corner button goes back to the world map")


func _test_playing() -> void:
	Game.place = "tutorial"
	Game.play(self, Game.world("tutorial").levels[0])
	await steps(20)
	var room: MovementRoom = current_scene
	var player := room.player
	check(controls().mode() == TouchControls.Mode.PLAY, "a level shows all the buttons")
	var spread := controls().buttons()
	var apart := true
	for one in spread:
		for other in spread:
			if one.act != other.act and one.at.distance_to(other.at) < one.size + other.size:
				apart = false
	check(apart, "and none of them overlap")
	var pad := controls()._pad_home()
	var start := player.global_position.x
	await finger(pad + Vector2(30, 0))
	await steps(20)
	check(player.global_position.x > start + 20.0, "a thumb on the right of the pad runs right")
	await finger(at("jump"), true, 1)
	check(player.velocity.y < 0.0 and Input.is_action_pressed("move_right"), "the other thumb jumps while he runs")
	await finger(at("jump"), false, 1)
	check(not Input.is_action_pressed("jump") and Input.is_action_pressed("move_right"), "letting go of one leaves the other")
	await slide(pad + Vector2(140, 0))
	await slide(pad + Vector2(100, 0))
	check(not Input.is_action_pressed("move_right") or controls()._lean.x < 0.4, "the pad follows a thumb that slides too far")
	await slide(pad + Vector2(70, 0))
	check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "so sliding back a little turns him around")
	await finger(pad, false)
	check(not Input.is_action_pressed("move_left"), "lifting the thumb stops him")
	await steps(20)
	pad = controls()._pad_home()
	await finger(pad + Vector2(28, -28))
	check(Input.is_action_pressed("move_right") and Input.is_action_pressed("aim_up"), "corners of the pad give both directions, for aiming")
	await slide(pad + Vector2(30, -8))
	check(not Input.is_action_pressed("aim_up"), "a small slip upward does not aim up")
	await finger(pad, false)
	for act: String in ["dash", "attack", "rebound"]:
		await finger(at(act), true, 1)
		check(Input.is_action_pressed(act), "%s presses" % act)
		await finger(at(act), false, 1)
		check(not Input.is_action_pressed(act), "and lets go")
	await tap(at("turbo"))
	await steps(20)
	check(Input.is_action_pressed("turbo"), "one tap leaves turbo on")
	await finger(at("jump"), true, 1)
	check(Input.is_action_pressed("jump") and Input.is_action_pressed("turbo"), "so the same thumb can jump")
	await finger(at("jump"), false, 1)
	await tap(at("turbo"))
	check(not Input.is_action_pressed("turbo"), "and another tap turns it off")
	await finger(at("attack"), true, 1)
	await slide(at("jump"), 1)
	check(Input.is_action_pressed("jump") and not Input.is_action_pressed("attack"), "a thumb can slide from one button to the next")
	await tap(at("pause"))
	check(paused and room.pause_menu.visible and room.pause_menu._list.visible, "the corner button pauses")
	check(not Input.is_action_pressed("jump"), "and nothing stays pressed")
	await finger(at("jump"), false, 1)
	await tap_row(room.pause_menu._list, 0)
	await steps(5)
	check(not paused and controls().mode() == TouchControls.Mode.PLAY and controls().fingers.is_empty(), "a tap on Keep going plays on, and presses nothing else")
	player.global_position.x += 80.0
	await steps(5)
	await tap(at("reset_room"))
	await steps(5)
	check(absf(player.global_position.x - room.level.spawn.x) < 4.0, "the other corner button starts the level over")
	check(Options.fill_keys("JUMP  {jump}\nHOLD {dash}") == "JUMP BUTTON\nHOLD DASH", "signs name the buttons")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F9
	key.pressed = true
	Input.parse_input_event(key)
	await steps(2)
	check(not TouchControls.is_on and controls().mode() == TouchControls.Mode.NONE, "a key hides the buttons")
	check(Options.fill_keys("JUMP  {jump}") == "JUMP  SPACE", "and signs name the keys again")
	Game.play(self, Game.world("tutorial").levels[0], "claude", true)
	await steps(5)
	await finger(Vector2(320, 180))
	await finger(Vector2(320, 180), false)
	room = current_scene
	await steps(120)
	check(controls().mode() == TouchControls.Mode.WATCH, "watching a ghost shows the pad and pause only")
	if room.trial.phase == TimeTrial.Phase.RUNNING:
		var pace := room.trial.pace
		await tap(controls()._pad_home() + Vector2(30, 0))
		check(room.trial.pace == pace * 2.0, "and the pad changes the speed")


func _test_pages() -> void:
	Game.open_title(self)
	await steps(5)
	var title: TitleScreen = current_scene
	title._open_awards()
	await steps(3)
	check(controls().mode() == TouchControls.Mode.BACK, "achievements have a way back")
	await finger(Vector2(320, 250))
	for i in 6:
		await slide(Vector2(320, 240 - i * 20), 0, Vector2(0, -20))
	await finger(Vector2(320, 140), false)
	check(title._awards.picked >= 3, "a finger slides the list")
	await tap(at("pause"))
	await steps(3)
	check(not is_instance_valid(title._awards) and title._list.visible, "and the corner button closes it")
	title._open_times()
	await steps(3)
	var row := title._times.get_global_transform_with_canvas() * Vector2(0, TimesPage.TOP + 3.5 * TimesPage.ROW)
	await tap(row)
	check(current_scene == title and title._times.picked == 3, "the first tap on a level time only picks it")
	await tap(title._times.get_global_transform_with_canvas() * TimesPage.COMPARE.get_center())
	await steps(12)
	check(title._times._choice.visible and title._times.picked == 3, "a tap on the names opens the choice of who to compare with")
	await tap(title._times._choice.get_global_transform_with_canvas() * Vector2(0, 2 * title._times._choice.row + 4))
	check(Records.shown_bot() == "claude_optimized" and not title._times._choice.visible, "and a tap picks Claude Optimized")
	Records.pin("claude")
	Records.pin("")
	for i in 40:
		title._times._pull(_pull_of(60.0))
	check(title._times.rows[title._times.picked].has("level") and title._times.picked == 1, "pulling past the top stops there")
	for i in 400:
		title._times._pull(_pull_of(-60.0))
	check(title._times.picked == title._times.rows.size() - 1, "and past the bottom too")
	await tap(at("pause"))
	await steps(3)
	check(not is_instance_valid(title._times), "the corner button closes the times")
	var prompt := TextPrompt.new()
	prompt.position = Vector2(320, 180)
	title.add_child(prompt)
	var said := [""]
	prompt.answered.connect(func(text: String) -> void: said[0] = text)
	prompt.ask("Name", "Hello")
	await tap(Vector2(270, 210))
	check(said[0] == "HELLO" and not prompt.visible, "questions can be answered without a keyboard")


func _pull_of(by: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.relative.y = by
	return event


func _test_turning() -> void:
	Game.place = "tutorial"
	Game.play(self, Game.world("tutorial").levels[0])
	await steps(10)
	var room: MovementRoom = current_scene
	var before := root.size
	# As in the browser version, which keeps the picture wide.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
	root.size = Vector2i(390, 844)
	await steps(5)
	check(controls()._turn_notice.visible, "a phone held upright is asked to turn")
	check(controls().mode() == TouchControls.Mode.NONE and paused, "and the level waits")
	root.size = before
	await steps(5)
	check(not controls()._turn_notice.visible and room.pause_menu.visible, "turning it back shows the pause menu")
	paused = false
	Game.open_title(self)
	await steps(5)
	var title: TitleScreen = current_scene
	root.size = Vector2i(1688, 780)
	await steps(5)
	var middle := root.get_visible_rect().size.x * 0.5
	check(absf(title._list.position.x - middle) < 1.0 and absf(title._hero.position.x - middle) < 1.0, "the title stays in the middle when the screen changes shape")
	root.size = before
	await steps(3)
