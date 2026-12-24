extends SceneTree
## Menus, the map, the clock, saved times and ghosts.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_game.gd

class Held extends PlayerControls:
	var way := 0.0
	func poll() -> void:
		move = way

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Records.folder = "user://test_game_%d" % OS.get_process_id()
	# Never the player's own files.
	TuningStore.save_path = Records.folder + "_tuning.json"
	MusicSettings.save_path = Records.folder + "_music.json"
	Options.save_path = Records.folder + "_options.json"
	_test_catalog()
	_test_credits()
	_test_ghost_data()
	_test_options()
	await _test_screens()
	await _test_clock()
	Records.erase_best()
	for path: String in [Records.folder, TuningStore.save_path, MusicSettings.save_path, Options.save_path]:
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


func press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func button(index: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _test_catalog() -> void:
	var ids := {}
	for world: Dictionary in Game.catalog().worlds:
		check(SceneryTheme.has_art(world.theme), "%s has a look" % world.name)
		for info: Dictionary in world.levels:
			check(info.get("is_lab", false) or (world.levels.size() == 1 or MapScreen.FOCUS.has(info.get("focus", ""))), "%s says what it is about" % info.name)
			check(not ids.has(info.id), "%s has its own id" % info.name)
			ids[info.id] = true
			if not Game.is_built(info):
				continue
			var level := LevelData.load_file(Game.level_path(info))
			check(level != null and (level.goal != Vector2.INF or info.get("is_lab", false)), "%s loads, and ends" % info.name)
	for map: Array in [["", Game.catalog().worlds.size()], ["tutorial", Game.world("tutorial").levels.size()], ["frost", Game.world("frost").levels.size()]]:
		Game.place = map[0]
		var screen := MapScreen.new()
		root.add_child(screen)
		# Walk everywhere the paths lead.
		var seen := {screen._at: true}
		var queue: Array[Vector2i] = [screen._at]
		while not queue.is_empty():
			var spot: Vector2i = queue.pop_back()
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if screen.can_walk(spot + way) and not seen.has(spot + way):
					seen[spot + way] = true
					queue.append(spot + way)
		check(screen._spots.size() == map[1] and screen._spots.all(func(s: Vector2i) -> bool: return seen.has(s)), "Kelvin can walk to all %d places on the %s map" % [map[1], map[0] if map[0] != "" else "world"])
		screen.free()
	Game.place = ""


func _test_ghost_data() -> void:
	var run := GhostRun.new()
	run.ticks = 7
	for i in 4:
		run.add(Vector2(i * 10, -i), GhostRun.pack_look(&"wall", KelvinState.FIRE, -1, true, false))
	run.add_event(3, "rebound", -45)
	var back := GhostRun.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	check(back != null and back.places == run.places and back.looks == run.looks and back.events == run.events and back.ticks == 7, "a run is the same after saving and loading")
	var look := back.look_at(0)
	check(GhostRun.pose_of(look) == &"wall" and GhostRun.state_of(look) == KelvinState.FIRE and GhostRun.facing_of(look) == -1 and GhostRun.is_held(look) and not GhostRun.is_out(look), "its look unpacks")
	check(back.place_at(1.0) == Vector2(5, -0.5), "places in between are filled in")
	for bad: Variant in [null, 5, {}, {"path": [], "looks": [], "events": [], "ticks": 5}, {"path": [1, 2, 3], "looks": [1], "events": [], "ticks": 5}, {"path": [1, "x"], "looks": [1], "events": [], "ticks": 5}, {"path": [1, 2], "looks": [1], "events": [], "ticks": -5}]:
		check(GhostRun.from_dict(bad) == null, "a broken run is refused: %s" % str(bad).left(50))
	var odd := GhostRun.from_dict({"path": [1, 2], "looks": [99999], "events": [[1, "explode", 1], [1, "wall", 9999], 5], "ticks": 5})
	check(odd != null and odd.events.size() == 1 and KelvinState.ALL.has(GhostRun.state_of(odd.looks[0])), "odd looks and events in a run are made safe")
	check(GhostRun.time_text(754) == "12.56" and GhostRun.time_text(4000) == "1:06.66", "times read well")


func _test_options() -> void:
	Options._is_loaded = false
	Options.load_saved("user://no_such_file.json")
	check(Options.set_key("dash", KEY_X) == "Shoot", "a key in use is refused")
	check(Options.set_key("dash", KEY_L) == "" and Options.key_names("dash") == "L", "dash can move to another key")
	check(Options.set_key("jump", KEY_I) == "" and Options.key_names("jump") == "I", "so can jump")
	check(Options.fill_keys("JUMP {jump} {nope}") == "JUMP I {nope}", "signs show the player's own keys")
	check(InputMap.action_get_events("jump").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), "and the controller button stays")
	check(Options.set_button("dash", JOY_BUTTON_X) == "Shoot", "a controller button in use is refused")
	check(Options.set_button("dash", JOY_BUTTON_RIGHT_SHOULDER) == "" and Options.button_name("dash") == "RB" and Options.key_names("dash") == "L", "dash can move to another button, and keeps its key")
	check(Options.set_button("move_left", Options.TRIGGERS + JOY_AXIS_TRIGGER_RIGHT) == "" and Options.button_name("move_left") == "RT", "a freed trigger can be used")
	check(InputMap.action_get_events("move_left").any(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_X), "the stick always moves him")
	var path := "user://test_options_%d.json" % OS.get_process_id()
	Options.switches.show_timer = false
	Options.save(path)
	Options.reset_keys()
	check(Options.key_names("jump") == "Z" and Options.key_names("dash") == "C" and Options.button_name("dash") == "RT" and Options.button_name("move_left") == "D-PAD LEFT", "all keys can be put back")
	Options.switches.show_timer = true
	Options._is_loaded = false
	Options.load_saved(path)
	check(not Options.switches.show_timer and Options.key_names("dash") == "L" and Options.button_name("dash") == "RB", "settings, keys and buttons are saved")
	Options.reset_keys()
	Options.switches.show_timer = true
	DirAccess.remove_absolute(path)


func _test_credits() -> void:
	var everyone := true
	for song: Dictionary in MusicLibrary.catalog().songs:
		var artist := MusicLibrary.artist(song.artist)
		everyone = everyone and not artist.is_empty() and artist.kind in ["person", "ai"] and MusicLibrary.credit(artist) != ""
	check(everyone, "every song credits an artist, and says if it is a person or AI")
	check(MusicLibrary.credit(MusicLibrary.artist("spanky_mc")) == "Spanky M C Cracken (Produced by Suno)", "AI songs name the tool")
	check(MusicLibrary.is_real(MusicLibrary.artist("minkyboodle")), "MinkyBoodle is a real artist")
	check(MusicLibrary.tip_page({"tip": "https://example.com/a"}) != "" and MusicLibrary.tip_page({"tip": "file:///etc/hosts"}) == "" and MusicLibrary.tip_page({}) == "", "tips only open secure web pages")
	check(MusicLibrary.path_of({"file": "../../secret.mp3"}) == "res://songs/secret.mp3", "a song cannot point outside the songs folder")


## Leaves the cursor on Music.
func _test_music_page() -> void:
	var title: TitleScreen = current_scene
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	var page := title._music_page
	check(page != null and page.visible, "Music opens")
	var music := title._stage.music
	# The songs are not in Git, so a fresh copy of the game may only have the demo beat.
	for song: Dictionary in MusicLibrary.songs():
		page._play(song)
		check(music.settings.song_path == MusicLibrary.path_of(song) and music.title == song.title and music.artist != "", "%s plays, credited to %s" % [song.title, music.artist])
	page._play({})
	check(music.title == "Demo beat" and music.artist == "", "so does the demo beat")
	await press(KEY_ESCAPE)
	check(not page.visible and title._list.visible and title._list.picked == 2, "and Esc goes back")


func _test_screens() -> void:
	change_scene_to_file(Game.TITLE_SCENE)
	await steps(5)
	check(current_scene is TitleScreen, "the game opens on the title")
	TitleScreen.needs_click = true
	Game.open_title(self)
	await steps(5)
	check(not (current_scene as TitleScreen)._list.visible, "in a browser, the title waits for a click")
	await press(KEY_SPACE)
	await steps(5)
	check(current_scene is TitleScreen and (current_scene as TitleScreen)._list.visible and not TitleScreen.needs_click, "which shows the menu and picks nothing")
	await _test_music_page()
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check((current_scene as TitleScreen)._about != null, "About opens")
	await press(KEY_ESCAPE)
	await press(KEY_UP)
	await press(KEY_UP)
	await press(KEY_UP)
	await press(KEY_ENTER)
	await steps(5)
	check(current_scene is MapScreen and Game.place == "", "Start opens the world map")
	await press(KEY_ENTER)
	await steps(5)
	check(current_scene is MapScreen and Game.place == "tutorial", "Tutorial Island opens")
	var map: MapScreen = current_scene
	map.walk(Vector2i.RIGHT)
	await steps(10)
	check(map.place_here() == -1, "Kelvin walks off the first level")
	map.walk(Vector2i.LEFT)
	await steps(10)
	await press(KEY_ENTER)
	await steps(12)
	check(map._list.visible, "a level shows its card first")
	await press(KEY_ENTER)
	await steps(5)
	var room := current_scene as MovementRoom
	check(room != null and room.trial != null and Game.level.id == "first_steps", "then plays")
	check(not room.lab.visible and is_equal_approx(room.player.tuning.run_speed, Records.official_tuning().run_speed), "timed levels hide the sliders and use the official speed")
	await press(KEY_V)
	check(room.player.temperature.step == 3, "practice keys do nothing in them")
	await press(KEY_ESCAPE)
	check(paused and room.pause_menu.visible, "Esc pauses")
	var before := room.trial.ticks
	await steps(20)
	check(room.trial.ticks == before, "the clock stops while paused")
	await press(KEY_ESCAPE)
	check(not paused, "and Esc carries on")
	await button(JOY_BUTTON_B)
	check(not paused, "a controller's B does not pause")
	await button(JOY_BUTTON_START)
	check(paused and room.pause_menu.visible, "Start pauses")
	for far: float in [0.2, 0.6, 0.8, 1.0, 0.7, 0.1]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = JOY_AXIS_LEFT_Y
		motion.axis_value = far
		Input.parse_input_event(motion)
		await process_frame
		await process_frame
	var page := SettingsPage.new()
	room.pause_menu._root.add_child(page)
	page.setup(room.music)
	page._show_controls(5)
	room.pause_menu._list.visible = false
	await button(JOY_BUTTON_A)
	check(page._waiting == "dash", "A picks an action to change")
	await button(JOY_BUTTON_START)
	check(page._waiting == "" and paused and Options.button_name("dash") == "RT", "Start cancels")
	await button(JOY_BUTTON_A)
	await button(JOY_BUTTON_LEFT_SHOULDER)
	check(Options.button_name("dash") == "LB" and page._waiting == "", "the next button pressed is its new one")
	Options.reset_keys()
	page.free()
	room.pause_menu._list.visible = true
	check(room.pause_menu._list.picked == 1, "one push of the stick moves one line")
	await button(JOY_BUTTON_B)
	check(not paused, "and B goes back")
	Game.play(self, Game.world("arena").levels[0])
	await steps(5)
	room = current_scene
	check(room.trial == null and room.lab.visible and room.lab.is_open() and room.pause_menu != null, "the arena has the sliders and no clock")
	await press(KEY_V)
	check(room.player.temperature.step != 3, "and the practice keys")
	Game.open_title(self)
	await steps(5)


func _test_clock() -> void:
	var info: Dictionary = Game.world("tutorial").levels[1]
	Game.level = info
	Game.rival = ""
	Game.is_watching = false
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	var held := Held.new()
	room.player.controls = held
	var field: ReboundField = room.get_node("ReboundField")
	await steps(90)
	check(room.trial.ticks == 0 and field.targets[5].position == field.targets[5].home, "the clock and the world wait until he moves")
	held.way = 1.0
	await steps(30)
	check(absi(room.trial.ticks - 30) <= 1 and field.targets[5].position != field.targets[5].home, "then both start")
	held.way = 0.0
	room.restart()
	await steps(5)
	check(room.trial.ticks == 0 and field.targets[5].position == field.targets[5].home and room.player.global_position.x == 80.0, "restarting puts everything back")
	var slow := GhostRun.new()
	slow.add(Vector2.ZERO, 0)
	slow.ticks = 900
	var fast := GhostRun.new()
	fast.add(Vector2.ZERO, 0)
	fast.ticks = 600
	check(Records.offer(info, slow) and Records.offer(info, fast), "a first time and a faster one are kept")
	slow.ticks = 700
	check(not Records.offer(info, slow) and Records.run_of("best", info).ticks == 600, "a slower one is not")
	check(Records.rivals(info).has("best"), "and it can be raced")
	var file := FileAccess.open("%s/%s.json" % [Records.folder, info.id], FileAccess.WRITE)
	fast.stamp = "older level"
	file.store_string(JSON.stringify(fast.to_dict()))
	file.close()
	Records._loaded.clear()
	check(Records.run_of("best", info) == null, "a time from an older version of a level does not count")
	# Fall into the gap with the clock running.
	held.way = 1.0
	await steps(240)
	check(room.trial.ticks > 200 and room.trial.phase == TimeTrial.Phase.RUNNING, "falling costs time but does not stop the run")
	room.free()
	Game.level = {}
