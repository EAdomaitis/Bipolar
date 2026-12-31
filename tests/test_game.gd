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
	Online.save_path = Records.folder + "_online.json"
	_test_progress()
	Options.switches.open_all = true
	_test_catalog()
	Options.switches.open_all = false
	_test_credits()
	_test_ghost_data()
	_test_options()
	await _test_screens()
	await _test_mouse()
	await _test_arrows()
	await _test_world_end()
	await _test_targets()
	await _test_opening()
	await _test_clock()
	await _test_newest_ghost()
	await _test_speedrun()
	await _test_achievements()
	_test_claude_times()
	await _test_newest_times()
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


## Clicks one row of a menu, the way a mouse does.
func click(list: MenuList, index: int) -> void:
	list.wait = 0.0
	for down: bool in [true, false]:
		if not is_instance_valid(list) or not list.is_inside_tree():
			return
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = list.get_global_transform_with_canvas() * Vector2(0, index * list.row + 4.0)
		root.push_input(event, true)
		await process_frame
		await process_frame


## A menu can close, or open another screen, while it is still answering the click.
func _test_mouse() -> void:
	Game.open_title(self)
	await steps(5)
	var list: MenuList = (current_scene as TitleScreen)._list
	Progress._load().finished["first_steps"] = true
	await click(list, 0)
	await steps(5)
	check(current_scene is MapScreen, "a click on Start opens the map")
	Progress._load().finished.erase("first_steps")
	Game.place = "tutorial"
	Game.play(self, Game.world("tutorial").levels[4])
	await steps(5)
	await _finish_level(20)
	await steps(90)
	var room: MovementRoom = current_scene
	for found: MenuList in room.find_children("*", "MenuList", true, false):
		if found.is_visible_in_tree():
			list = found
	await click(list, 0)
	await steps(10)
	check(current_scene is MovementRoom and current_scene != room and Game.level.id == "whiteout", "a click on Next level plays it")
	room = current_scene
	await press(KEY_ESCAPE)
	list = room.pause_menu._list
	await click(list, list.items.size() - 1)
	await steps(5)
	check(current_scene != room and not paused, "and a click on the last line of the pause menu leaves the level")
	check(current_scene is MapScreen and (current_scene as MapScreen).place_here() == 5, "the map puts him at the level he reached, not the one he started from")
	MapScreen._last_spot.clear()
	Game.open_map(self, "tutorial")
	await steps(5)
	check((current_scene as MapScreen).place_here() == 0, "with nothing remembered, he stands at the first level left to finish")
	for index in 3:
		Progress.finish(Game.world("tutorial").levels[index])
	MapScreen._last_spot.clear()
	Game.open_map(self, "tutorial")
	await steps(5)
	check((current_scene as MapScreen).place_here() == 3, "and that moves on as he finishes them")
	MapScreen._last_spot.clear()
	Game.open_title(self)
	await steps(5)
	Game.place = ""
	Records.erase_best()


## The arrows beside a setting do what they show, wherever the number leaves them.
func _test_arrows() -> void:
	var list := MenuList.new()
	list.wide = 330.0
	list.letter = 1.5
	list.position = Vector2(320, 60)
	root.add_child(list)
	var level := [50.0]
	var is_on := [false]
	list.show_items([
		{"label": "Sounds", "value": func() -> String: return "%d%%" % level[0], "adjust": func(by: int) -> void: level[0] += by * 5.0},
		{"label": "Timer", "flip": true, "value": func() -> String: return "On" if is_on[0] else "Off", "adjust": func(_by: int) -> void: is_on[0] = not is_on[0]}])
	var click_at := func(x: float, line: int) -> void:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = list.get_global_transform_with_canvas() * Vector2(x, line * list.row + 5.0)
		list._point(event)
	var steady := true
	for start: float in [5.0, 50.0, 100.0]:
		level[0] = start
		var place := list.arrows_at(list.items[0])
		steady = steady and place == list.arrows_at(list.items[0]) and is_equal_approx(place.size.x, PixelLetters.width("< 100% >", 1.5))
		click_at.call(place.position.x + 3.0, 0)
		check(level[0] == start - 5.0, "a click on the left arrow turns %d%% down" % start)
		click_at.call(place.end.x - 3.0, 0)
		check(level[0] == start, "and one on the right arrow turns it back up")
	check(steady, "the arrows stay put while the number changes length")
	click_at.call(-150.0, 0)
	check(level[0] == 100.0, "a click on the name leaves a number alone")
	click_at.call(-150.0, 1)
	check(is_on[0], "but turns a switch")
	list.free()


func _labels(room: MovementRoom) -> Array:
	return room.trial.hud._list.items.map(func(item: Dictionary) -> String: return item.label)


## The last level a world needs says so, and leads back to the world map.
func _test_world_end() -> void:
	await _forget()
	var levels: Array = Game.world("tutorial").levels
	var last: Dictionary = levels[-1]
	for info: Dictionary in levels.slice(1):
		if info != last:
			Progress.finish(info)
	Game.place = "tutorial"
	Game.play(self, last)
	await steps(5)
	await _finish_level(20)
	var room: MovementRoom = current_scene
	check(not room.trial.has_beaten_world and "World map" not in _labels(room), "the last level alone does not finish a world")
	Progress._load().finished.erase(last.id)
	Progress.finish(levels[0])
	Game.play(self, last)
	await steps(5)
	await _finish_level(20)
	room = current_scene
	check(room.trial.has_beaten_world and _labels(room)[0] == "World map" and "Stay on this map" in _labels(room), "finishing the last one missing completes the world (%s)" % [_labels(room)])
	await click(room.trial.hud._list, 0)
	await steps(5)
	var map := current_scene as MapScreen
	check(map != null and not map.is_level_map() and map.place_here() == 0, "World map leads there, to the world he came from")
	Game.play(self, last)
	Game.place = "tutorial"
	await steps(5)
	await _finish_level(20)
	room = current_scene
	check(not room.trial.has_beaten_world and _labels(room)[0] == "World map", "playing it again does not celebrate twice, but still shows the way")
	Game.open_map(self, "tutorial")
	await steps(5)
	map = current_scene
	map._at = map._exit
	map._from = map._at
	map.choose()
	await steps(5)
	map = current_scene as MapScreen
	check(map != null and not map.is_level_map() and map.place_here() == 0, "the exit on a world's map leads out")
	await _forget()


func _forget() -> void:
	MapScreen._last_spot.clear()
	Game.open_title(self)
	await steps(5)
	Records.erase_best()
	for path: String in [Progress.path(), Achievements.path()]:
		DirAccess.remove_absolute(path)
	Progress._from = ""
	Achievements._from = ""


func _test_targets() -> void:
	var world := Game.world("targets")
	check(not Progress.is_unlocked(world), "Break the Targets is locked at first")
	_finish_all(["tutorial"])
	check(not Progress.is_unlocked(world), "Tutorial Island alone does not open it")
	_finish_all(["ember"])
	check(Progress.is_unlocked(world) and not Progress.is_beaten(world) and not Progress.is_unlocked(Game.world("puzzles")), "any one world opens it, and not yet the riddles")
	_finish_all(["wilds"])
	check(Progress.is_unlocked(Game.world("puzzles")) and not Progress.is_unlocked(Game.world("arena")) and not Progress.is_unlocked(Game.world("fortress")), "a second world opens the riddles, and nothing else")
	_finish_all(["frost", "astral", "fortress"])
	var mini_games: Array = Game.catalog().worlds.filter(func(w: Dictionary) -> bool: return w.get("is_mini_game", false))
	check(mini_games.map(func(w: Dictionary) -> String: return w.id) == ["arena", "targets", "puzzles"] and not TimesPage.all_levels().any(func(l: Dictionary) -> bool: return mini_games.any(func(w: Dictionary) -> bool: return l in w.levels)), "a run of the whole game leaves out all three mini-games")
	check(not TimesPage.all_levels().any(func(l: Dictionary) -> bool: return l in world.levels) and "targets" not in Speedrun.choices(), "it is not part of the whole game")
	Game.place = "targets"
	Game.play(self, world.levels[0])
	await steps(5)
	var room: MovementRoom = current_scene
	var held := Held.new()
	held.way = 1.0
	room.player.controls = held
	await steps(5)
	var all := room.pieces.targets()
	for target in all.slice(1):
		target.shatter()
	await steps(3)
	check(room.pieces.targets_left() == 1 and room.trial.phase == TimeTrial.Phase.RUNNING, "it goes on while one is left")
	room.player.respawn(room.level.spawn)
	await steps(2)
	check(room.pieces.targets_left() == 1, "a fall does not mend the broken ones")
	all[0].shatter()
	await steps(3)
	check(room.trial.phase == TimeTrial.Phase.DONE and Records.run_of("best", world.levels[0]) != null, "the last one ends it and saves the time")
	check(room.trial.run.events.filter(func(e: Array) -> bool: return e[1] == "target").size() == all.size(), "and the recording knows every one")
	check(not Achievements._load().levels.get("clean", {}).has(world.levels[0].id), "it does not count for feats about every level")
	room.restart()
	check(room.pieces.targets_left() == all.size(), "restarting mends them")
	await _forget()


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
			check(level != null and (level.goal != Vector2.INF or info.get("is_lab", false) or level.pieces.any(func(p: Dictionary) -> bool: return p.get("breaks", false))), "%s loads, and ends" % info.name)
	var maps := [["", Game.catalog().worlds.size()]]
	for world: Dictionary in Game.catalog().worlds:
		maps.append([world.id, world.levels.size()])
	for map: Array in maps:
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
		check(map[0] == "" or seen.has(screen._exit), "and to the way out of the %s map" % map[0])
		check(screen._spots.size() == map[1] and screen._spots.all(func(s: Vector2i) -> bool: return seen.has(s)), "Kelvin can walk to all %d places on the %s map" % [map[1], map[0] if map[0] != "" else "world"])
		screen.free()
	Game.place = ""


func _finish_all(ids: Array) -> void:
	for id: String in ids:
		for info: Dictionary in Game.world(id).levels:
			Progress.finish(info)


func _test_progress() -> void:
	var worlds: Array = Game.catalog().worlds
	check(worlds[0].id == "tutorial" and Progress.is_unlocked(worlds[0]) and worlds.filter(Progress.is_unlocked).size() == 1, "at first only Tutorial Island is open")
	_finish_all(["tutorial"])
	check(["wilds", "ember", "frost", "astral"].all(func(id: String) -> bool: return Progress.is_unlocked(Game.world(id))), "finishing it opens the four worlds around it")
	_finish_all(["frost"])
	var unfinished := {"id": "x", "levels": [{"id": "first_steps", "file": "movement_room"}, {"id": "not_yet"}]}
	check(Progress.is_beaten(Game.world("frost")) and not Progress.is_beaten(unfinished), "a world with levels still to be built cannot be beaten")
	check(not Progress.is_unlocked(Game.world("fortress")) and not Progress.is_unlocked(Game.world("arena")) and not Progress.is_game_beaten(), "so the fortress and the arena stay away")
	Progress._from = ""
	check(Progress.has_finished(Game.world("tutorial").levels[3]), "progress is saved and read back")
	Records.erase_best()
	check(Progress.has_finished(Game.world("tutorial").levels[3]), "and erasing times does not touch it")
	# What a finished game will do, with every world given one level that exists.
	var real: Dictionary = Game._catalog
	Game._catalog = real.duplicate(true)
	for world: Dictionary in Game._catalog.worlds:
		if world.id in ["wilds", "ember", "frost", "astral", "fortress"]:
			world.levels = [{"id": "stand_in_" + world.id, "name": "Stand-in", "file": "movement_room"}]
	_finish_all(["wilds", "ember", "frost"])
	check(not Progress.is_unlocked(Game.world("fortress")), "three beaten worlds are not enough")
	_finish_all(["astral"])
	check(Progress.is_unlocked(Game.world("fortress")) and not Progress.is_unlocked(Game.world("arena")), "beating all four brings the fortress")
	_finish_all(["fortress"])
	check(Progress.is_unlocked(Game.world("arena")) and Progress.is_game_beaten(), "and beating that opens the arena and the level times")
	Game._catalog = real
	DirAccess.remove_absolute(Progress.path())
	Progress._from = ""


func _press_map(map: MapScreen, ways: Array) -> void:
	for way: Vector2i in ways:
		map.walk(way)
		await steps(9)


func _test_opening() -> void:
	var before := Progress._load().duplicate(true)
	Progress._load().finished.clear()
	Game.begin(self)
	for i in 5:
		await process_frame
	check(current_scene is MovementRoom and Game.level.id == "first_steps" and Game.place == "tutorial", "a new player's Start goes right into the first level")
	check(not Game.next_level().is_empty() and Game.exit_name() == "Map", "with the next level and the map after it")
	Progress._load().finished["first_steps" if Progress._load().finished is Dictionary else 0] = true
	Game.begin(self)
	for i in 5:
		await process_frame
	check(current_scene is MapScreen, "anyone else goes to the map")
	Progress.replace(before)
	Game.open_map(self)
	await steps(5)
	var map: MapScreen = current_scene
	check(not map.is_arriving() and map._spots.count(MapScreen.NOWHERE) == 5, "a new player sees neither the fortress nor the mini-games")
	map._last_spot.erase("")
	map._at = map._spots[3]
	map._from = map._at
	map.choose()
	check(map._note.contains("TUTORIAL ISLAND") and current_scene == map, "a clouded world says what to beat first")
	_finish_all(["tutorial"])
	map._last_spot.erase("")
	Game.open_map(self)
	await steps(5)
	map = current_scene
	var coming := func(on: MapScreen) -> Array: return on._arriving.map(func(i: int) -> String: return on._places[i].id)
	check(coming.call(map) == ["wilds", "ember", "frost", "astral"], "Tutorial Island opens the four worlds and nothing else")
	var burst: Array[int] = []
	var waited := 0
	while map.is_arriving() and waited < 60 * 8:
		await physics_frame
		waited += 1
		for i in map._arriving:
			if i not in burst and map._here(i) >= MapClouds.BURST:
				burst.append(i)
	check(burst.size() == 4 and waited < 60 * 5, "their clouds burst one after the other, and it is soon over (%.1f s)" % (waited / 60.0))
	for step: Array in [["frost", "targets"], ["wilds", "puzzles"]]:
		_finish_all([step[0]])
		Game.open_map(self)
		await steps(5)
		map = current_scene
		check(coming.call(map) == [step[1]], "then %s comes alone (%s)" % [step[1], coming.call(map)])
		Progress.see(step[1])
		map._arriving.clear()
	# Walks everywhere he can from the start.
	var reached: Array[Vector2i] = [map._spots[0]]
	for spot in reached:
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if map.can_walk(spot + way) and spot + way not in reached:
				reached.append(spot + way)
	check(["targets", "puzzles"].all(func(id: String) -> bool: return map._spots[map._places.find(Game.world(id))] in reached), "and he can walk to both")
	DirAccess.remove_absolute(Progress.path())
	Progress._from = ""
	Options.switches.open_all = true
	map._last_spot.erase("")
	Game.open_map(self)
	await steps(5)
	map = current_scene
	var order := map._arriving.map(func(i: int) -> String: return map._places[i].id)
	check(order == ["wilds", "ember", "frost", "astral", "fortress", "arena", "targets", "puzzles", "next"], "everything that has opened arrives (%s)" % [order])
	check(map._coming().size() == 4, "the four clouds lift together")
	map._process(0.0)
	await press(KEY_ENTER)
	check(current_scene == map, "keys wait until it is over")
	for i in 60 * 28:
		await physics_frame
		if not map.is_arriving():
			break
	check(not map.is_arriving() and Progress.has_seen("fortress"), "then it is remembered")
	check(map._land.get_pixel(12, 11).r > 0.9 and not map._is_land(map._spots[5]), "the arena is land, and the fortress floats")
	# What everyone else gets: no trace of a world that is still being made.
	var open_worlds: Array = Game.catalog().worlds.filter(func(w: Dictionary) -> bool: return not w.get("in_progress", false)).map(func(w: Dictionary) -> String: return w.id)
	Game.shows_unfinished = false
	Game.open_map(self)
	await steps(5)
	map = current_scene
	check(Game.world("next").is_empty() and map._places.map(func(w: Dictionary) -> String: return w.id) == open_worlds and open_worlds.size() == Game.catalog().worlds.size(), "a released game leaves out unfinished worlds, even with everything open")
	check(TimesPage.all_levels().all(func(info: Dictionary) -> bool: return info.id != "portal_climb"), "and their levels are in no list")
	Game.shows_unfinished = true
	Game.open_map(self)
	await steps(5)
	map = current_scene
	Game.open_map(self)
	await steps(5)
	check(not (current_scene as MapScreen).is_arriving(), "and not shown again")

	Game.open_title(self)
	await steps(5)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	var page := (current_scene as TitleScreen)._times
	check(page != null and page.is_visible_in_tree(), "Leaderboards opens from the title")
	check(page.rows.filter(func(r: Dictionary) -> bool: return r.has("level")).size() == TimesPage.all_levels().size() + Game.world("targets").levels.size() + Game.world("puzzles").levels.size() + TimesPage.timed_levels(Game.world("arena")).size() + Game.world("next").levels.size() and not TimesPage.all_levels().any(func(l: Dictionary) -> bool: return l.get("is_lab", false)), "it lists every timed level")
	await press(KEY_RIGHT)
	check(page.rows[page.picked].world.id == "wilds" and page.rows[page.picked].has("level"), "right jumps to the next world")
	await press(KEY_LEFT)
	check(page.rows[page.picked].level.id == "first_steps", "and left goes back")
	for i in page.rows.size() * 2:
		page.move(1)
		if not page.rows[page.picked].has("level"):
			check(false, "a heading is never picked")
	page.pick_level("rebound")
	Options.pinned = ""
	check(Records.pinned() == "creator", "the gap is measured to the creator until someone is pinned")
	# A trigger tells of every bit it moves, over many frames.
	for i in 12:
		_squeeze(0.4 + i * 0.05)
		if i % 3 == 0:
			await process_frame
	await steps(3)
	check(Options.pinned == "" and page._choice.visible, "one squeeze of the trigger opens the choice, and picks nobody")
	check(page._choice.items.map(func(i: Dictionary) -> String: return i.label) .slice(0, 3) == ["SpankyMcCracken", "Claude (a bot)", "Claude Optimized (a bot)"] and page._choice.items.size() == 11 and page._choice.items[3].label.ends_with(" (a bot)") and page._choice.items[-2].label == "Find a player by name" and page._choice.items[0].get("tag") == "Now", "it lists everyone by name, and marks who it is now")
	page._close_choice()
	for i in 6:
		_squeeze(1.0 - i * 0.02)
		await process_frame
	check(not page._choice.visible, "holding on does not open it again")
	_squeeze(0.0)
	await steps(3)
	_squeeze(1.0)
	await steps(12)
	check(page._choice.visible, "a new squeeze does")
	_squeeze(0.0)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(Options.pinned == "claude_optimized" and Records.shown_bot() == "claude_optimized" and not page._choice.visible and page._board == null, "picking Claude Optimized pins it and closes the choice (%s)" % Options.pinned)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = page.get_global_transform_with_canvas() * TimesPage.COMPARE.get_center()
	page._unhandled_input(click)
	check(page._choice.visible and page._choice.picked == 2, "a click on the names opens it too, at who it is now")
	Records.keep_board(Records.stamp_of(page.rows[page.picked].level), {"top": [{"name": "BOB", "ticks": 321}, {"name": "SPANKYMCCRACKEN", "ticks": 9999}]})
	await steps(12)
	check(page._choice.items.size() == 11 and page._choice.items[3].label == "BOB" and page._choice.items[3].value.begins_with("1 of"), "players join the list as leaderboards come in, and a creator is there once")
	page._choice.items[3].act.call()
	check(page._person() == "online:BOB" and Records.ticks_of("online:BOB", page.rows[page.picked].level) == 321 and Records.name_of(Records.pinned()) == "BOB", "a pinned player's times stand beside yours")
	page._open_choice()
	await steps(12)
	await press(KEY_ESCAPE)
	check(not page._choice.visible and page.is_visible_in_tree() and Options.pinned == "online:BOB", "Esc closes only the choice")
	var own := Online.player_name
	Online.player_name = "SPANKYMCCRACKEN"
	check(not Records.pin_choices(TimesPage.all_levels()).any(func(one: Dictionary) -> bool: return one.who == "spankymccracken"), "nobody is offered themselves")
	Online.player_name = own
	check(Records.clean_pin("online:SPANKYMCCRACKEN") == "spankymccracken" and Records.clean_pin("nonsense") == "" and Records.clean_pin("online:") == "", "a pin always means someone")
	check(Records.goals(["maker", "claude"]) == ["online:BOB", "maker", "claude"], "the pinned one leads the times to beat")
	Records.pin("claude")
	Records.pin("")
	Records._players.clear()
	Records._online_ticks.clear()
	await steps(2)
	await press(KEY_ENTER)
	await steps(12)
	var board := page._board
	var labels: Array = board._list.items.map(func(i: Dictionary) -> String: return i.label)
	check(labels.slice(0, 2) == ["SpankyMcCracken", "Claude (a bot)"], "Enter opens the level's leaderboard, with the times to beat on top")
	await press(KEY_DOWN)
	await press(KEY_RIGHT)
	check(board._list.items[1].label == "Claude Optimized (a bot)" and board._list.picked == 1, "right on Claude's row switches to the optimized one")
	board._list.items[1].act.call()
	check(board._list.items[1].label == "Watch Claude Optimized (a bot)", "which can be raced or watched")
	check(board._list.items[2].label == "Compare my times", "or pinned")
	board._list.items[2].act.call()
	check(Options.pinned == "claude_optimized" and board._list.items[1].label == "Claude Optimized (a bot)", "and pinning goes back to the leaderboard")
	board._list.items[1].act.call()
	check(board._list.items[2].label == "Stop comparing", "where it can be let go")
	board._list.items[2].act.call()
	check(Options.pinned == "", "and then nobody is pinned")
	# Bots fill the places nobody has taken, and every real player takes one of their rows.
	var bots: Array = board._list.items.filter(func(i: Dictionary) -> bool: return i.get("tag", "").begins_with("Bot"))
	check(bots.size() == 8 and bots.all(func(i: Dictionary) -> bool: return i.rank == "" and i.label in Records.RIVALS.values()), "rivals are marked as bots and have no place")
	var rows := func(players: int) -> Array:
		var top := []
		for i in players:
			top.append({"rank": i + 1, "name": "P%d" % i, "ticks": 200 + i * 150, "has_run": false})
		board._board = {"total": players, "me": {}, "is_held": false, "top": top}
		board._page = 0
		board._show_board()
		return board._list.items.filter(func(i: Dictionary) -> bool: return i.has("rank") and i.rank != "" or i.get("tag", "") == "Bot")
	var mixed: Array = rows.call(3)
	check(mixed.size() == 8 and mixed.filter(func(i: Dictionary) -> bool: return i.rank != "").map(func(i: Dictionary) -> String: return i.rank) == ["1", "2", "3"], "three players take three of their rows, and keep their own places")
	var in_order: Array = mixed.map(func(i: Dictionary) -> float: return float(i.value.replace(":", "")))
	var sorted_rows := in_order.duplicate()
	sorted_rows.sort()
	check(in_order == sorted_rows, "everyone stands in order of time (%s)" % [in_order])
	check(rows.call(8).all(func(i: Dictionary) -> bool: return not i.has("tag") or i.tag != "Bot") and rows.call(20).all(func(i: Dictionary) -> bool: return not i.has("tag") or i.tag != "Bot"), "with eight players there are no rivals left")
	board._board = {}
	var near := Records.rivals_on([board.info], 6, Records.ticks_of("near_miss", board.info))
	check(near.size() == 2 and near[0].who == "near_miss", "the ones nearest to the player stay the longest")
	Records.pin("slow_thaw")
	check(Options.pinned == "slow_thaw" and page._person() == "slow_thaw" and Records.ticks_of("slow_thaw", board.info) > 0, "a rival can be compared with too")
	Records.pin("")
	board._show_board(1)
	await steps(12)
	await press(KEY_LEFT)
	check(board._list.items[1].label == "Claude (a bot)", "and left goes back")
	await steps(12)
	await press(KEY_UP)
	await press(KEY_ENTER)
	await steps(12)
	check(board._list.items[0].label == "Race SpankyMcCracken" and board._list.items[1].label == "Watch SpankyMcCracken", "someone picked there can be raced or watched")
	await press(KEY_ENTER)
	await steps(5)
	check(Game.rival == "spankymccracken" and not Game.is_watching, "racing starts the level with their ghost")
	check(current_scene is MovementRoom and Game.level.id == "rebound" and Game.is_from_times, "Enter plays the level")
	Game.leave_level(self)
	await steps(5)
	page = (current_scene as TitleScreen)._times
	check(page != null and page.rows[page.picked].level.id == "rebound", "and leaving comes back to the same line")
	await press(KEY_ESCAPE)
	check((current_scene as TitleScreen)._list.visible, "Esc closes the list")

	var levels: Array = Game.world("tutorial").levels.slice(0, 2)
	for i in 2:
		var run := GhostRun.new()
		run.add(Vector2.ZERO, 0)
		run.ticks = 100 * (i + 1)
		Records.offer(levels[i], run)
	check(Records.total("best", levels) == {"ticks": 300, "count": 2} and Records.total("best", Game.world("tutorial").levels).count == 2, "times add up, and missing ones are counted")
	Records.erase_best()
	Options.switches.open_all = false
	Progress.forget_seen()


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
	check(Options.set_key("jump", KEY_U) == "" and Options.key_names("jump") == "U", "so can jump")
	check(Options.fill_keys("JUMP {jump} {nope}") == "JUMP U {nope}", "signs show the player's own keys")
	check(InputMap.action_get_events("jump").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), "and the controller button stays")
	check(Options.set_button("dash", JOY_BUTTON_X) == "Shoot", "a controller button in use is refused")
	check(Options.set_button("dash", JOY_BUTTON_RIGHT_SHOULDER) == "" and Options.button_name("dash") == "RB" and Options.key_names("dash") == "L", "dash can move to another button, and keeps its key")
	check(Options.set_button("move_left", Options.TRIGGERS + JOY_AXIS_TRIGGER_RIGHT) == "" and Options.button_name("move_left") == "RT", "a freed trigger can be used")
	check(InputMap.action_get_events("move_left").any(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_X), "the stick always moves him")
	check(Options.key_names("turbo") == "I" and Options.button_name("turbo") == "LB", "turbo has its own key and button")
	var press := func(code: Key) -> void:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		Options.watch_keys(event)
	Options.reset_keys()
	Options.is_wasd = false
	press.call(KEY_W)
	check(Options.key_names("move_left") == "A / LEFT" and Options.key_names("move_down") == "S / DOWN" and Options.key_names("rebound") == "L" and Options.fill_keys("{jump}") == "SPACE", "WASD steers, with the moves under the other hand")
	press.call(KEY_LEFT)
	check(Options.key_names("move_left") == "LEFT" and Options.key_names("turbo") == "A / I" and Options.key_names("rebound") == "S / L" and Options.fill_keys("{jump}") == "Z", "on the arrows, A and S are turbo and rebound as before")
	press.call(KEY_D)
	check(Options.key_names("move_left") == "A / LEFT", "and D brings WASD back")
	check(Options.set_key("attack", KEY_K) == "" and Options.key_names("dash") == "C", "the second keys make way for the player's own")
	Options.reset_keys()
	Options.set_key("dash", KEY_L)
	Options.set_key("jump", KEY_U)
	Options.set_button("dash", JOY_BUTTON_RIGHT_SHOULDER)
	check(Options.set_key("move_left", KEY_A) == "" and Options.key_names("move_left").begins_with("A") and Options.key_names("turbo") == "I", "but makes way for someone who moves with A")
	check(Options.set_key("turbo", KEY_Q) == "" and Options.set_key("aim_up", KEY_Q) == "Turbo shots", "until it is given a key of its own")
	check(Options.fill_keys("SHOOT   {attack}") == "SHOOT   J\nHOLD Q TO KEEP FIRING", "the first sign about shooting tells of it")
	var path := "user://test_options_%d.json" % OS.get_process_id()
	Options.switches.show_timer = false
	Options.save(path)
	Options.reset_keys()
	check(Options.key_names("jump") == "SPACE / Z" and Options.key_names("dash") == "K / C" and Options.button_name("dash") == "RT" and Options.button_name("move_left") == "D-PAD LEFT", "all keys can be put back")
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
	check(MusicLibrary.credit_of({"artist": "minkyboodle", "cover_by": "Suno"}) == "MinkyBoodle (Cover made with Suno)" and MusicLibrary.is_ai({"artist": "minkyboodle", "cover_by": "Suno"}) and not MusicLibrary.is_ai({"artist": "minkyboodle"}), "an AI cover of his song never passes for his own recording")
	check(Records.CREATORS.keys() == ["spankymccracken"] and Records.BOTS.keys() == ["claude", "claude_optimized"], "SpankyMcCracken is the only person whose times come with the game")
	check(Records.RIVALS.keys().all(func(who: String) -> bool: return Records.is_bot(who) and Records.name_of(who).ends_with(" (a bot)")), "and every rival is called a bot")
	check(MusicLibrary.path_of({"file": "../../secret.mp3"}) == "res://songs/secret.mp3", "a song cannot point outside the songs folder")


## Leaves the cursor on Music.
func _test_music_page() -> void:
	var title: TitleScreen = current_scene
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	var page := title._music_page
	check(page != null and page.visible, "Music opens")
	var music := title._stage.music
	# The songs are not in Git, so a fresh copy of the code may have none.
	for song: Dictionary in MusicLibrary.songs():
		page._play(song)
		check(music.settings.song_path == MusicLibrary.path_of(song) and music.title == song.title and music.artist != "", "%s plays, credited to %s" % [song.title, music.artist])
	_test_playlists(page, music)
	await _test_downloads(page, music)
	if not MusicLibrary.songs().is_empty():
		music.settings.song_path = ""
		MusicReactor._kept.path = ""
		music.play_saved()
		check(music.is_playing() and music.title == "Rebalance 2" and music.artist == "MinkyBoodle", "new players hear Rebalance 2 from the start")
		music.settings.song_path = "/no/such/song.mp3"
		music.play_saved()
		check(music.title == "Rebalance 2", "and so does anyone whose own song is gone")
	await press(KEY_ESCAPE)
	check(not page.visible and title._list.visible and title._list.picked == 4, "and Esc goes back")


## The browser version, which gets songs one at a time.
func _test_downloads(page: MusicPage, music: MusicReactor) -> void:
	var listed: Array = MusicLibrary.catalog().songs
	var second := MusicLibrary.path_of(listed[1])
	check(SongDownloads.unpack(PackedByteArray()) == null and SongDownloads.unpack("<html>not found</html>".to_utf8_buffer()) == null, "a broken download is refused")
	SongDownloads.is_on = true
	check(MusicLibrary.songs().size() == listed.size(), "in the browser every song is offered before it is there")
	SongDownloads.is_on = false
	if MusicLibrary.songs().size() < 2:
		return
	# Here every song is on the computer, so pretend the second is not by giving it another file name.
	var bytes := FileAccess.get_file_as_bytes(second)
	var packed := PackedByteArray([0, 0, 0, 0])
	packed.encode_u32(0, bytes.size())
	packed += bytes.compress(FileAccess.COMPRESSION_DEFLATE)
	var file: String = listed[1].file
	var whole: float = load(second).get_length()
	listed[1].file = "far_away.mp3"
	second = MusicLibrary.path_of(listed[1])
	SongDownloads.is_on = true
	music._ready_downloads()
	page._play(listed[0])
	check(music.is_playing() and not music.is_waiting(), "the first song is built in and plays at once")
	var downloads := SongDownloads.here(self)
	downloads._coming[second] = SongDownloads.TRIES # As if on its way, so the test never uses the network.
	page._play(listed[1])
	check(music.is_waiting() and music.is_playing() and music.title == listed[0].title, "while another is coming, the song that was playing goes on")
	check(page._list.items.any(func(item: Dictionary) -> bool: return item.has("act") and item.has("value") and item.value.call() == "Loading"), "and the music page says it is loading")
	music.play_next()
	check(music.is_waiting() and music.is_playing(), "if it ends first, it starts again")
	downloads.take(second, PackedByteArray())
	check(not music.is_waiting() and music.is_playing() and music.settings.song_path == MusicLibrary.path_of(listed[0]), "if the other never comes, it stays")
	downloads._coming[second] = 1
	page._play(listed[1])
	downloads.take(second, packed)
	check(not music.is_waiting() and music.is_playing() and music.title == listed[1].title and music.clock.is_known(), "when it comes, it plays, with its beat")
	check(absf(music._player.stream.get_length() - whole) < 0.01, "and it is the same song, whole")
	page._play(listed[0])
	page._play(listed[1])
	check(music.is_playing() and not music.is_waiting(), "the second time it plays at once")
	SongDownloads.is_on = false
	SongDownloads._streams.clear()
	listed[1].file = file
	page._play(listed[0])
	await process_frame


## Artists, and playing their songs in order, shuffled or on repeat.
func _test_playlists(page: MusicPage, music: MusicReactor) -> void:
	for artist: Dictionary in MusicLibrary.artists():
		var paths := MusicLibrary.songs_by(artist.id).map(MusicLibrary.path_of)
		music.settings.order = "in order"
		page._play(MusicLibrary.songs_by(artist.id)[0])
		check(page._songs().size() == paths.size() and page._artist_name() == artist.name, "%s shows only their %d songs" % [artist.name, paths.size()])
		var heard := []
		for i in paths.size():
			heard.append(music.settings.song_path)
			music.play_next()
		check(heard == paths and music.settings.song_path == paths[0], "in order plays them all, then starts over")
		music.settings.order = "shuffle"
		MusicReactor._bag = []
		var is_fair := true
		for round_of in 6:
			heard = []
			for i in paths.size() - 1:
				var before := music.settings.song_path
				music.play_next()
				is_fair = is_fair and music.settings.song_path != before and music.settings.song_path in paths and music.settings.song_path not in heard
				heard.append(music.settings.song_path)
		check(is_fair, "shuffle never plays one twice in a row, or comes back early")
		music.settings.order = "repeat"
		music.apply_order()
		var one := music.settings.song_path
		music.play_next()
		check(music.settings.song_path == one and music._kept.stream.loop, "repeat stays on one song")
		music.settings.order = "in order"
		music.apply_order()
		check(not music._kept.stream.loop, "and turning it off lets the next one come")
	if MusicLibrary.artists().size() > 1:
		var seen := {}
		for i in MusicLibrary.artists().size():
			page._change_artist(1)
			seen[page._artist_name()] = true
		check(seen.size() == MusicLibrary.artists().size(), "left and right go through every artist")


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
	var links: Array = (current_scene as TitleScreen)._about._list.items.map(func(item: Dictionary) -> String: return item.value if item.has("value") else "")
	check(links == ["SoundCloud", "Suno", "YouTube", ""], "and links to both makers")
	check(MusicLibrary.artists().all(func(artist: Dictionary) -> bool: return str(artist.get("link", "")).begins_with("https://")), "every artist has a link")
	await press(KEY_ESCAPE)
	Progress._load().finished["first_steps"] = true
	for i in 5:
		await press(KEY_UP)
	await press(KEY_ENTER)
	await steps(5)
	check(current_scene is MapScreen and Game.place == "", "Start opens the world map")
	Progress._load().finished.erase("first_steps")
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
	await press(KEY_R)
	check(not paused and not room.pause_menu.visible, "the restart key works from there")
	await press(KEY_ESCAPE)
	var pause := room.pause_menu
	var line := pause._list.items.map(func(i: Dictionary) -> String: return i.label).find("Leaderboard")
	check(line >= 0, "the pause menu has the leaderboard of the level he is on")
	pause._list.picked = line
	pause._list.items[line].act.call()
	await steps(3)
	check(pause._board != null and pause._board.info.id == "first_steps" and not pause._list.visible and paused, "it opens over the paused level")
	var claude := pause._board._list.items.map(func(i: Dictionary) -> String: return i.label).find(Records.name_of("claude"))
	pause._board._list.items[claude].act.call()
	check(pause._board._list.items[0].label.begins_with("Race") and pause._board._list.items[1].label.begins_with("Watch"), "and Claude can be raced or watched from there")
	pause._board._show_board()
	pause._board._close()
	await steps(3)
	check(pause._board == null and pause._list.visible and pause._list.picked == line, "Back leads to the same line of the pause menu")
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
	Game.play(self, Game.world("arena").levels.filter(func(l: Dictionary) -> bool: return l.id == "arena")[0])
	await steps(5)
	room = current_scene
	check(room.trial == null and room.lab.visible and room.lab.is_open() and room.pause_menu != null, "the arena's free room has the sliders and no clock")
	await press(KEY_V)
	check(room.player.temperature.step != 3, "and the practice keys")
	Game.open_title(self)
	await steps(5)


## Reaches the goal of the level being played, `after` steps from its start.
func _finish_level(after: int) -> void:
	var room: MovementRoom = current_scene
	for i in 30:
		if room.player.is_physics_processing():
			break
		await physics_frame
	var held := Held.new()
	held.way = 1.0
	room.player.controls = held
	await steps(after)
	room.player.global_position = room.level.goal
	await steps(3)


## Beating your own ghost makes the new run the ghost of the next try, without leaving the level.
func _test_newest_ghost() -> void:
	Records.erase_best()
	var info: Dictionary = Game.world("tutorial").levels[1]
	var old := GhostRun.new()
	old.add(Vector2(500, 0), 0)
	old.ticks = 900
	Records.offer(info, old)
	Game.level = info
	Game.rival = "best"
	Game.is_watching = false
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	var held := Held.new()
	room.player.controls = held
	await steps(30)
	check(room.trial.rival == old, "racing my best starts against the best so far")
	var tries: Array[int] = []
	for length: int in [40, 80, 20]:
		held.way = 1.0
		await steps(length)
		held.way = 0.0
		room.trial._finish()
		tries.append(room.trial.ticks)
		check(room.trial.hud._list.items.any(func(i: Dictionary) -> bool: return i.label == "Try again"), "a finish offers another try")
		room.restart()
		await steps(5)
		check(room.trial.rival.ticks == tries.min() and room.trial._ghost._run == room.trial.rival, "try %d races the fastest run so far (%d)" % [tries.size() + 1, room.trial.rival.ticks])
	room.free()
	Game.rival = ""
	Records.erase_best()


func _test_speedrun() -> void:
	Options.switches.open_all = false
	Speedrun.erase()
	Records.erase_best()
	check("ember" not in Speedrun.choices(), "a world cannot be run before it is beaten")
	Options.switches.open_all = true
	check(Speedrun.choices().slice(0, 2) == ["", "tutorial"] and Speedrun.levels_of("").size() == TimesPage.all_levels().size(), "the whole game can be run")
	var real: Dictionary = Game._catalog
	Game._catalog = real.duplicate(true)
	Game.world("tutorial").levels = Game.world("tutorial").levels.slice(0, 2)
	var lasts := [0, 0]
	for go in 2:
		Speedrun.start(self, "tutorial")
		await steps(5)
		check(Speedrun.is_on() and Speedrun.ticks == 0 and Game.level == Speedrun.levels[0], "a run starts on its first level, with the clock waiting")
		await _finish_level(40 - go * 20)
		var split := Speedrun.ticks
		check(Speedrun.splits == [split] and split > 10 and not Speedrun.is_over(), "the first goal is a split")
		for i in 60 * 4:
			await physics_frame
			if Game.level == Speedrun.levels[1]:
				break
		await steps(5)
		check(Game.level == Speedrun.levels[1] and Speedrun.ticks == split, "the next level starts by itself, and the clock waits for a move")
		check(go == 0 or Speedrun.gap() < 0, "being ahead of the best run shows")
		var room: MovementRoom = current_scene
		await _finish_level(12)
		check(Speedrun.is_over() and Speedrun.ticks > split, "the last goal ends the run")
		lasts[go] = Speedrun.ticks
		check(Speedrun.best("tutorial").ticks == lasts[go], "and the best is kept")
		Game.leave_level(self)
		await steps(5)
		check(not Speedrun.is_on() and (current_scene as TitleScreen)._list.visible, "leaving goes back to the speedruns")
	Speedrun._from = ""
	check(Speedrun.best("tutorial").ticks == lasts[1] and lasts[1] < lasts[0], "the faster run is read back")
	Speedrun.start(self, "tutorial")
	await steps(5)
	await steps(30)
	var held := Held.new()
	held.way = 1.0
	(current_scene as MovementRoom).player.controls = held
	await steps(20)
	var so_far := Speedrun.ticks
	(current_scene as MovementRoom).restart()
	await steps(5)
	check(so_far > 0 and Speedrun.ticks >= so_far, "a restart does not give time back")
	Game.open_title(self)
	await steps(5)
	Game._catalog = real
	check(Speedrun.best("tutorial").is_empty(), "a run does not count once the world has changed")
	Records.erase_best()
	check(not FileAccess.file_exists(Speedrun.path()), "erasing times erases speedruns")


func _test_achievements() -> void:
	DirAccess.remove_absolute(Achievements.path())
	Achievements._from = ""
	var ids := {}
	for award: Dictionary in Achievements.all():
		ids[award.id] = true
		var ways := ["count", "levels", "beat", "world", "bosses"].filter(func(way: String) -> bool: return award.has(way))
		check(ways.size() == 1 and award.name != "" and award.about != "" and Achievements.goal_of(award) > 0, "%s can be counted" % award.name)
	check(ids.size() == Achievements.all().size(), "no two achievements share a name")
	check(Game.catalog().worlds.all(func(w: Dictionary) -> bool: return w.id in ["arena", "next"] or Achievements.all().any(func(a: Dictionary) -> bool: return a.get("world") == w.id)), "every world has one")
	var bosses := TimesPage.all_levels().filter(func(l: Dictionary) -> bool: return l.focus == "boss").size()
	check(Achievements.all().any(func(a: Dictionary) -> bool: return a.has("bosses") and int(a.goal) == bosses), "one is for all %d bosses" % bosses)
	for i in 9:
		Achievements.add("kill")
	check(not Achievements.has_won("kill_10"), "nine are not ten")
	Achievements.add("kill")
	check(Achievements.has_won("kill_10") and Achievements.fresh.size() == 1, "the tenth wins it once")
	Achievements.add("kill")
	check(Achievements.fresh.size() == 1, "and only once")
	Achievements.add_level("flow", "a")
	Achievements.add_level("flow", "a")
	check(Achievements._load().levels.flow.size() == 1, "the same level twice is one level")
	Achievements.save()
	Achievements._from = ""
	check(Achievements.has_won("kill_10") and int(Achievements._load().counts.kill) == 11, "they are read back")
	var info: Dictionary = Game.world("tutorial").levels[0]
	var bot := Records.run_of("claude", info)
	check(bot != null and not Achievements.has_beaten("claude", info), "nothing is beaten without a time")
	var run := GhostRun.new()
	run.add(Vector2.ZERO, 0)
	run.ticks = bot.ticks
	Records.offer(info, run)
	check(not Achievements.has_beaten("claude", info), "a tie does not beat it")
	run = GhostRun.new()
	run.add(Vector2.ZERO, 0)
	run.ticks = bot.ticks - 1
	Records.offer(info, run)
	Achievements.check()
	check(Achievements.has_won("claude_1") and not Achievements.has_won("claude_25"), "one step faster does")
	Records.erase_best()
	check(Achievements.has_won("claude_1"), "erasing times keeps achievements")
	Game.open_title(self)
	await steps(5)
	(current_scene as TitleScreen)._open_awards()
	await steps(5)
	var page := (current_scene as TitleScreen)._awards
	for i in 40:
		page._unhandled_input(_key_down(KEY_DOWN))
	check(page.picked == Achievements.all().size() - 1, "the page scrolls to the last one and stops")
	await press(KEY_ESCAPE)
	check((current_scene as TitleScreen)._list.visible, "and Esc goes back")
	DirAccess.remove_absolute(Achievements.path())
	Achievements._from = ""
	Achievements.fresh.clear()


## The list of all levels gets the creators' newest times by itself, without opening each level.
func _test_newest_times() -> void:
	var levels := TimesPage.all_levels()
	var old := Records.fastest_creator_ticks(levels[0])
	var others: int = Records.total("creator", levels).ticks - old
	var asked: Array[String] = []
	Online.is_on = true
	Online.stand_in = func(_what: String, with: Dictionary) -> Dictionary:
		asked.append(with.p_level)
		var top := [{"rank": 1.0, "name": "SPANKYMCCRACKEN", "ticks": old - 30.0, "has_run": true}, {"rank": 2.0, "name": "CLAUDE", "ticks": 1.0, "has_run": true}]
		return {"total": 2.0, "me": null, "top": top if with.p_level == levels[0].id else []}
	CreatorTimes._asked_at.clear()
	var page := TimesPage.new()
	root.add_child(page)
	for i in 200:
		await process_frame
	check(asked.size() == page.rows.filter(func(r: Dictionary) -> bool: return r.has("level") and Online.board_of(r.level) != "").size(), "the list asks for every level's newest times, once each (%d)" % asked.size())
	check(Records.fastest_creator_ticks(levels[0]) == old - 30 and Records.total("creator", levels).ticks == others + old - 30, "a creator's newer time shows in the list and in the total, and nobody else's does")
	CreatorTimes.refresh(self, levels)
	await process_frame
	check(CreatorTimes._waiting.is_empty() and CreatorTimes._busy == 0, "opening it again soon asks for nothing")
	CreatorTimes._asked_at.clear()
	Online.stand_in = func(_what: String, _with: Dictionary) -> Dictionary: return {"error": "offline"}
	CreatorTimes.refresh(self, levels)
	for i in 10:
		await process_frame
	check(CreatorTimes._busy == 0 and CreatorTimes._waiting.is_empty() and Records.fastest_creator_ticks(levels[0]) == old - 30, "without a connection it stops asking and keeps the times it has")
	page.free()
	Records._online_ticks.clear()
	CreatorTimes._asked_at.clear()
	Online.stand_in = Callable()
	Online.is_on = false


## Every level ships with a run by the bot, for the level as it is now.
func _test_claude_times() -> void:
	var rivals_missing: Array[String] = []
	for info: Dictionary in TimesPage.all_levels() + Game.world("targets").levels + Game.world("puzzles").levels:
		var usual := Records.run_of("claude", info)
		var fastest := Records.run_of("claude_optimized", info)
		if Online.board_of(info) != "":
			for who: String in Records.RIVALS:
				var rival := Records.run_of(who, info)
				if rival == null or rival.ticks != Records.ticks_of(who, info) or rival.places.size() < rival.ticks / GhostRun.EVERY - 2:
					rivals_missing.append("%s on %s" % [who, info.id])
		check(usual != null, "%s has a Claude time" % info.name)
		check(fastest != null and usual != null and fastest.ticks < usual.ticks, "%s has a faster Claude Optimized time" % info.name)
	check(rivals_missing.is_empty(), "every rival has a whole run on every level (missing: %s)" % [rivals_missing])
	var sums: Array = Records.RIVALS.keys().map(func(who: String) -> int: return Records.total(who, TimesPage.all_levels()).ticks)
	var slower_first := sums.duplicate()
	slower_first.sort()
	slower_first.reverse()
	check(sums == slower_first and sums[-1] > Records.total("spankymccracken", TimesPage.all_levels()).ticks, "they go from slow to almost as fast as SpankyMcCracken")
	var unbeaten: Array = Game.world("arena").levels.filter(func(i: Dictionary) -> bool: return i.id == "arena_moonwalk")
	check(Records.fastest_creator(unbeaten[0]) == "", "a bot is never counted as a creator")


func _squeeze(far: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = far
	Input.parse_input_event(event)


func _key_down(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	return event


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
	var hold := InputEventJoypadButton.new()
	hold.button_index = HoldRestart.BUTTON
	for case: Array in [[8, false], [40, true]]:
		held.way = 1.0
		await steps(20)
		held.way = 0.0
		hold.pressed = true
		Input.parse_input_event(hold.duplicate())
		await steps(case[0])
		hold.pressed = false
		Input.parse_input_event(hold.duplicate())
		await steps(3)
		check((room.player.global_position.x == 80.0) == case[1], "%s Triangle %s" % (["holding", "starts over"] if case[1] else ["tapping", "does nothing"]))
	Records.last = GhostRun.new()
	Records.last.stamp = Records.stamp_of(info)
	check(Records.run_of("last", info) == Records.last and Records.run_of("last", Game.world("tutorial").levels[0]) == null, "the latest run can be watched, on its own level only")
	Records.last = null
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
	# Fall into the gap with the clock running, before any checkpoint.
	room.restart()
	var fell := [0]
	room.player.respawned.connect(func() -> void: fell[0] += 1)
	held.way = 1.0
	for i in 400:
		if fell[0] > 0:
			break
		await physics_frame
	held.way = 0.0
	await steps(5)
	check(fell[0] == 1 and room.trial.ticks < 15 and room.player.global_position.distance_to(room.level.spawn) < 20.0, "a fall before the first checkpoint starts the clock over (%d)" % room.trial.ticks)
	room.restart()
	room._take_out(0.1)
	held.way = 1.0
	await steps(3)
	held.way = 0.0
	await steps(20)
	check(room.trial.ticks == 0 and room.trial.phase == TimeTrial.Phase.READY and not room.player.is_out, "and so does a death")
	held.way = 1.0
	await steps(200)
	held.way = 0.0
	room._respawn_at = room.level.spawn + Vector2(40, 0) # As if a checkpoint had been reached.
	var before_fall := room.trial.ticks
	room._come_back()
	await steps(5)
	check(room.trial.ticks > before_fall and room.trial.phase == TimeTrial.Phase.RUNNING, "after one, a fall costs time but does not stop the run")
	for device: Array in [[InputEventJoypadButton.new(), "HOLD Y TO RETRY"], [InputEventKey.new(), "R TO RETRY"]]:
		Input.parse_input_event(device[0])
		await steps(2)
		check(HoldRestart.hint() == device[1], "the start of a level says %s" % device[1])
	PlayCounts._waiting = {}
	PlayCounts.is_on = true
	PlayCounts._sent_at = Time.get_ticks_msec()
	room._send_back()
	room.restart()
	var sums: Dictionary = PlayCounts._waiting.values()[0] if not PlayCounts._waiting.is_empty() else {}
	check(sums.get("falls") == 1 and sums.get("seconds", 0) >= 1 and sums.get("finishes") == 0, "a fall is counted, a restart is not one (%s)" % sums)
	PlayCounts._waiting = {}
	PlayCounts.is_on = false
	room.free()
	Game.level = {}
