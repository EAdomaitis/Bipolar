extends SceneTree
## The level editor: placing, changing, undoing, playing, saving and sharing.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_editor.gd

class Held extends PlayerControls:
	var way := 0.0
	func poll() -> void:
		move = way
		dash_held = way != 0.0

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _run() -> void:
	# Never the player's own files.
	Records.folder = "user://test_editor_%d" % OS.get_process_id()
	MyLevels.folder = Records.folder + "_levels"
	TuningStore.save_path = Records.folder + "_tuning.json"
	MusicSettings.save_path = Records.folder + "_music.json"
	Options.save_path = Records.folder + "_options.json"
	Online.save_path = Records.folder + "_online.json"
	_test_game_levels()
	_test_draft()
	_test_bosses()
	_test_codes()
	await _test_mouse()
	await _test_play_and_share()
	await _test_page()
	for info in MyLevels.all():
		MyLevels.remove(info.id)
	Records.erase_best()
	for path: String in [Records.folder, MyLevels.folder, TuningStore.save_path, MusicSettings.save_path, Options.save_path, Progress.path(), Achievements.path(), Speedrun.path()]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Everything in a level except its name and edges, as text.
func _print_of(data: Dictionary) -> String:
	var level := LevelData.from_dict(data)
	return str([level.theme, level.spawn, level.goal, level.solids, level.platforms, level.signs.map(func(s: Dictionary) -> Array: return [s.at.round(), s.text]), level.crystals, level.targets, level.checkpoints, level.water,
			level.ice_walls, level.thorns, level.climates, level.vents, level.slides, level.enemies, level.pieces])


## A copy of any level in the game must play exactly like the level.
func _test_game_levels() -> void:
	var different := []
	var unknown := []
	var unclickable := []
	for file in DirAccess.get_files_at("res://data/levels"):
		if not file.ends_with(".json"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + file))
		data.goal = data.get("goal", data.spawn)
		var copy := MyLevels.clean(data)
		if copy.is_empty() or _print_of(copy) != _print_of(data):
			different.append(file)
		if JSON.stringify(MyLevels.clean(JSON.parse_string(JSON.stringify(copy)))) != JSON.stringify(copy):
			different.append(file + " when saved twice")
		var draft := LevelDraft.new(copy)
		for ref in draft.all_refs():
			if draft.part(ref).is_empty():
				unknown.append([file, ref])
			elif not draft.rect(ref).has_area():
				unclickable.append([file, ref])
	check(different.is_empty(), "copies of the game's levels are the same as the originals %s" % [different])
	check(unknown.is_empty(), "the editor knows everything in the game's levels %s" % [unknown])
	check(unclickable.is_empty(), "everything in them can be clicked %s" % [unclickable])
	for kind: String in PieceField.KINDS:
		check(not LevelParts.part_of("pieces", {"kind": kind}).is_empty(), "a %s can be built" % kind)
	for kind: String in LevelData.ENEMIES:
		check(not LevelParts.part_of("enemies", {"kind": kind}).is_empty(), "a %s can be placed" % kind)


func _test_draft() -> void:
	var draft := LevelDraft.new(LevelDraft.blank("TEST", "frost_citadel"))
	draft.begin()
	check(not draft.commit() and not draft.can_undo(), "changing nothing is not a step to undo")
	draft.begin()
	draft.dig(Rect2(400, 300, 100, 60))
	check(draft.commit() and draft.data.solids.size() == 4, "digging leaves ground on both sides and below")
	check(draft.floor_near(450, 340) == 360.0 and draft.floor_near(300, 310) == 304.0, "the hole has a floor")
	draft.undo()
	check(draft.data.solids.size() == 2 and draft.can_redo(), "undo fills it in")
	draft.redo()
	check(draft.data.solids.size() == 4, "redo digs it again")
	draft.undo()
	# Gates count their guards by number.
	var ids := ["drone", "hopper", "crab"]
	for i in 3:
		draft.add(LevelParts.part(ids[i]), Vector2(300 + i * 100, 250))
	var gate := draft.add(LevelParts.part("gate"), Vector2(700, 176))
	draft.connect_items(gate, ["enemies", 2])
	draft.connect_items(["enemies", 1], gate)
	check(draft.item(gate).guards == [2.0, 1.0], "enemies connect to a gate from either side")
	draft.remove([["enemies", 0]])
	check(draft.item(gate).guards == [1.0, 0.0] and draft.item(["enemies", 1]).kind == "crab", "guards stay right when another enemy goes")
	draft.remove([["enemies", 1]])
	check(draft.item(gate).guards == [0.0], "a removed guard is forgotten")
	draft.connect_items(gate, ["enemies", 0])
	check(not draft.item(gate).has("guards"), "connecting again lets a guard go")
	var switch := draft.add(LevelParts.part("switch"), Vector2(500, 250))
	draft.connect_items(switch, gate)
	check(draft.item(gate).link != "" and draft.item(gate).link == draft.item(switch).link, "a switch connects to a gate")
	var copied := draft.paste(draft.copy([switch, gate]), Vector2(100, 0))
	check(draft.item(copied[0]).link == draft.item(copied[1]).link and draft.item(copied[0]).link != draft.item(gate).link, "a copied pair is a pair of its own")
	var walker := draft.add(LevelParts.part("crab"), Vector2(200, 270))
	draft.settle(walker)
	check(draft.item(walker).at[1] == 284.0, "a crab lands on the floor")
	check(draft.to_level().bounds[3] == 416.0, "edges are worked out")
	check(LevelData.from_dict(draft.to_level()) != null, "the result is a level")
	for entry in LevelParts.PARTS:
		for field: Dictionary in entry.get("fields", []):
			var item: Variant = LevelDraft.as_numbers(entry.item)
			var seen := {}
			for i in field.pick.size():
				LevelParts.change(item, field, 1)
				seen[LevelParts.value_of(item, field)] = true
			if seen.size() != field.pick.size():
				check(false, "%s: every %s can be picked" % [entry.name, field.name])


func _test_bosses() -> void:
	for entry in LevelParts.in_group("Bosses"):
		var draft := LevelDraft.new(LevelDraft.blank("TEST", "ember_sanctum"))
		draft.add(LevelParts.part("drone"), Vector2(300, 272))
		var added := draft.add_boss(entry, Vector2(1400, 304))
		var boss: Dictionary = draft.data.enemies[1]
		var gates: Array = draft.data.pieces.filter(func(p: Dictionary) -> bool: return p.kind == "gate" and p.has("boss"))
		var arena := Rect2(boss.arena[0], boss.arena[1], boss.arena[2], boss.arena[3])
		check(added.size() >= 6 and boss.kind == entry.id and arena.end.y == 304.0 and arena.position.x == 1400.0, "%s comes with a room" % entry.name)
		check(gates.size() == 2 and gates.all(func(p: Dictionary) -> bool: return p.boss == 1.0), "%s has both doors" % entry.name)
		check(draft.floor_near(arena.position.x + 200, 304) == 304.0 and draft.floor_near(arena.end.x - 60, 304) == 304.0, "%s has a floor" % entry.name)
		draft.remove([["enemies", 1]])
		check(draft.data.enemies.size() == 1 and not draft.data.pieces.any(func(p: Dictionary) -> bool: return p.has("boss")), "%s takes the doors away with it" % entry.name)


## Levels made to break the game: wrong kinds of values everywhere, file paths, code and web page tricks.
func _test_hostile_levels() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 7
	var unsafe := 0
	for i in 1500:
		var level := {"name": _junk(chance), "author": _junk(chance), "theme": _junk(chance), "spawn": [0, 0], "goal": [500, 0], "script": "res://evil.gd", "maker_run": _junk(chance), "code": _junk(chance)}
		for key: String in LevelDraft.LISTS:
			level[key] = range(4).map(func(_n: int) -> Variant:
				var part: Variant = _junk(chance)
				if part is Dictionary and chance.randf() < 0.6:
					part.kind = (PieceField.KINDS.keys() + LevelData.ENEMIES).pick_random()
				return part)
		var out := MyLevels.from_code(JSON.stringify(level))
		LevelData.from_dict(out)
		if not _is_plain(out) or out.has("script") or out.theme not in LevelData.THEMES or out.has("code"):
			unsafe += 1
	check(unsafe == 0, "1500 hostile levels leave nothing but plain level data (%d did not)" % unsafe)


func _junk(chance: RandomNumberGenerator, deep := 0) -> Variant:
	match chance.randi() % (8 if deep < 3 else 5):
		0: return ["res://evil.gd", "user://online.json", "../../x", "<script>alert(1)</script>", "');alert(1);//", "%s{0}", "queue_free", "drone", "portal", "hot"][chance.randi() % 10]
		1: return chance.randf_range(-1e6, 1e6)
		2: return [1e308, 0, -1, 1e-300][chance.randi() % 4]
		3: return null
		4: return chance.randf() < 0.5
		5, 6: return range(chance.randi() % 5).map(func(_i: int) -> Variant: return _junk(chance, deep + 1))
	var made := {}
	for i in chance.randi() % 6:
		made[["kind", "at", "box", "link", "path", "script", "way", "every", "arena", "to", "returns", "element"][chance.randi() % 12]] = _junk(chance, deep + 1)
	return made


func _is_plain(value: Variant) -> bool:
	if value is Array:
		return value.all(_is_plain)
	if value is Dictionary:
		return value.keys().all(_is_plain) and value.values().all(_is_plain)
	return typeof(value) in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]


func _test_codes() -> void:
	for text: String in ["", "hello", "BIPOLAR1:", "BIPOLAR1:!!!!", "BIPOLAR1:AAAA", "{", "[]", "{}", "BIPOLAR1:" + Marshalls.raw_to_base64("{\"spawn\":5}".to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))]:
		check(MyLevels.from_code(text).is_empty(), "\"%s\" is not a level" % text.left(20))
	var bomb := PackedByteArray()
	bomb.resize(40 * 1024 * 1024)
	check(MyLevels.from_code("BIPOLAR1:" + Marshalls.raw_to_base64(bomb.compress(FileAccess.COMPRESSION_DEFLATE))).is_empty(), "a tiny code cannot unpack into something huge")
	var odd := MyLevels.from_code(JSON.stringify({"name": "<script>res://x", "spawn": [0, 0], "goal": [900, 0], "solids": [[0, 0, 900, 50], "x", [1, 2], [1, 2, 3, null]], "script": "res://evil.gd",
			"enemies": [{"kind": "drone"}, {"kind": "nobody", "at": [0, 0]}, {"kind": "drone", "at": [50, -32], "extra": {"deep": [1]}}],
			"pieces": [{"kind": "gate", "box": [1, 2, 3]}, {"kind": "fuse", "path": [1, 2, 3]}, {"kind": "portal", "a": [0, 0], "b": [9, 9]}, {"kind": "../../evil"}],
			"signs": [[0, 0, 5], [0, 0, "HI"]], "slides": [{"at": [0, 0]}], "vents": [{"at": [0, 0]}]}))
	check(odd.solids.size() == 1 and odd.enemies.size() == 1 and not odd.enemies[0].has("extra") and odd.pieces.size() == 1 and odd.signs.size() == 1 and not odd.has("script"), "only sound parts of a level are kept")
	_test_hostile_levels()
	check(odd.slides[0].way == "right" and odd.vents[0].way == "up" and odd.pieces[0].a_way == "left", "missing directions are filled in")
	check(not odd.has("is_shared") and odd.name == "<SCRIPT>RES://X", "names only keep letters the game can draw")
	var draft := LevelDraft.new(odd)
	check(LevelData.from_dict(draft.to_level()) != null and not draft.at_point(Vector2(50, -32)).is_empty(), "what is left is a level that can be opened")


# The screen, with a real mouse.

func _frames(count := 3) -> void:
	for i in count:
		await process_frame


func _mouse(at: Vector2, is_down: Variant = null, button := MOUSE_BUTTON_LEFT) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new() if is_down == null else InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	if is_down != null:
		event.button_index = button
		event.pressed = is_down
	root.push_input(event, true)
	await process_frame


func _drag(from: Vector2, to: Vector2) -> void:
	await _mouse(from)
	await _mouse(from, true)
	await _mouse(from.lerp(to, 0.5))
	await _mouse(to)
	await _mouse(to, false)
	await _frames(4)


func _press_key(code: Key, is_command := false, is_shift := false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.ctrl_pressed = is_command and OS.get_name() != "macOS"
		event.meta_pressed = is_command and OS.get_name() == "macOS"
		event.shift_pressed = is_shift
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _open() -> LevelEditor:
	await _frames(4)
	return current_scene as LevelEditor


func _click_button(editor: LevelEditor, label: String) -> void:
	# From the end, because a group and a part can share a name.
	for i in range(editor.panel._buttons.size() - 1, -1, -1):
		var button: Dictionary = editor.panel._buttons[i]
		if button.label == label.to_upper():
			await _mouse(button.box.get_center(), true)
			await _mouse(button.box.get_center(), false)
			await _frames(3)
			return
	check(false, "there is a button called " + label)


func _test_mouse() -> void:
	var id := MyLevels.add(LevelDraft.blank("MOUSE", "ember_sanctum"))
	Game.open_editor(self, id)
	var editor := await _open()
	check(editor != null and editor.room != null and editor.room.scenery != null, "the editor shows the real level")
	var middle := root.get_visible_rect().size * 0.5
	var lost := []
	for entry in LevelParts.PARTS:
		if entry.group == "" or entry.id == "dig" or entry.has("room"):
			continue
		editor.group = entry.group
		editor.panel.queue_redraw()
		await _frames(2)
		await _click_button(editor, entry.name)
		var before: int = editor.draft.data.get(entry.key, []).size()
		editor._camera.position = Vector2(640, 150)
		await _frames(1)
		if entry.form == "spot":
			await _drag(middle, middle)
		else:
			await _drag(middle, middle + Vector2(64, 40))
		var list: Array = editor.draft.data.get(entry.key, [])
		if list.size() != before + 1 or LevelParts.part_of(entry.key, list[-1]).id != entry.id or not LevelData.from_dict(editor.draft.to_level()):
			lost.append(entry.id)
		await _press_key(KEY_ESCAPE)
		await _press_key(KEY_Z, true)
		if editor.draft.data.get(entry.key, []).size() != before:
			lost.append(entry.id + " undo")
	editor.panel.press(Vector2(20, 64)) # Danger
	editor.panel.press(Vector2(20, 80)) # Enemies, before anything is drawn again
	editor.panel.press(Vector2(30, EditorPanel.TOP + 56 + EditorPanel.ROW + 8))
	check(editor.tool == "drone", "quick clicks hit the buttons that are there now")
	editor.pick_tool("")
	check(lost.is_empty(), "every part can be put down and undone with the mouse %s" % [lost])
	# Lava digs its own hole, and shows up on disk.
	editor.group = "Danger"
	editor.panel.queue_redraw()
	await _frames(2)
	await _click_button(editor, "Lava")
	editor._camera.position = Vector2(640, 304)
	await _frames(2)
	await _drag(middle + Vector2(0, 16), middle + Vector2(80, 48))
	check(editor.draft.floor_near(680, 304) == INF or editor.draft.floor_near(680, 304) > 330.0, "lava digs its own hole")
	check(MyLevels.read(id).get("pieces", []).size() == 1, "everything is saved at once")
	await _press_key(KEY_ESCAPE)
	# Pick it, stretch it, move it, remove it.
	await _drag(middle + Vector2(40, 30), middle + Vector2(40, 30))
	check(editor.picked == [["pieces", 0]], "a click picks a thing")
	var box: Array = editor.draft.item(["pieces", 0]).box
	var right: float = box[0] + box[2]
	await _drag(middle + Vector2(right, box[1] + box[3] * 0.5) - Vector2(640, 304), middle + Vector2(right + 40, box[1]) - Vector2(640, 304))
	box = editor.draft.item(["pieces", 0]).box
	check(box[0] + box[2] == right + 40, "a handle stretches it")
	var x: float = box[0]
	await _drag(middle + Vector2(30, 30), middle + Vector2(62, 30))
	check(editor.draft.item(["pieces", 0]).box[0] == x + 32, "dragging moves it")
	await _press_key(KEY_D, true)
	check(editor.draft.data.pieces.size() == 2 and editor.picked.size() == 1, "it can be copied")
	await _press_key(KEY_DELETE)
	check(editor.draft.data.pieces.size() == 1, "and removed")
	await _press_key(KEY_Z, true, true)
	for i in 30:
		await _press_key(KEY_Z, true)
	check(not editor.draft.can_undo() and not editor.draft.data.has("pieces") or editor.draft.data.get("pieces", []).is_empty(), "undo goes all the way back")
	# Enemies stand on the floor even when placed a little above it.
	editor.group = "Enemies"
	editor.panel.queue_redraw()
	await _frames(2)
	await _click_button(editor, "Kettle crab")
	await _drag(middle + Vector2(60, -40), middle + Vector2(60, -40))
	check(editor.draft.data.enemies[0].at[1] == 284.0, "enemies stand on the floor")
	await _press_key(KEY_ESCAPE)
	await _drag(middle + Vector2(60, -20), middle + Vector2(60, -20))
	await _press_key(KEY_ESCAPE)
	editor.delete([["spawn", 0]])
	check(editor.draft.data.has("spawn"), "the start cannot be removed")
	await _mouse(middle + Vector2(60, -20), true, MOUSE_BUTTON_RIGHT)
	check(editor.draft.data.get("enemies", []).is_empty(), "a right click removes a thing")
	MyLevels.remove(id)


func _test_play_and_share() -> void:
	var data := LevelDraft.blank("SHORT ONE", "astral_ruins")
	data.goal = [420.0, 304.0]
	var id := MyLevels.add(data)
	Game.open_editor(self, id)
	var editor := await _open()
	editor.edit(func() -> void: editor.draft.data.spawn[0] = 96.0)
	await _press_key(KEY_TAB)
	await _frames(4)
	var room := current_scene as MovementRoom
	check(room != null and room.trial != null and room.level.display_name == "SHORT ONE" and room.level.spawn.x == 96.0, "Tab plays the level")
	await _press_key(KEY_TAB)
	editor = await _open()
	check(editor != null and editor.draft.can_undo(), "Tab comes back, and undo still works")
	editor._camera.position = Vector2(700, 200)
	editor.play_from_here()
	await _frames(4)
	room = current_scene as MovementRoom
	check(room != null and absf(room.player.global_position.x - 700.0) < 60.0, "trying it from here starts there")
	await _finish(room, -1.0)
	check(room.trial.phase == TimeTrial.Phase.DONE and Records.run_of("best", Game.level) == null, "a run from the middle does not count")
	check(MyLevels.to_code(id) == "", "a level nobody has beaten cannot be shared")
	Game.play(self, MyLevels.info_of(id))
	await _frames(4)
	room = current_scene as MovementRoom
	await _finish(room, 1.0)
	var info := MyLevels.info_of(id)
	var best := Records.run_of("best", info)
	check(room.trial.phase == TimeTrial.Phase.DONE and best != null, "beating it counts")
	check(not Progress.has_finished(info) and Progress._load().finished.is_empty(), "it does not open worlds")
	var named := MyLevels.read(id)
	named.author = "TESTER"
	MyLevels.write(id, named)
	check(Records.run_of("best", MyLevels.info_of(id)) != null, "a new name keeps the time")
	var code := MyLevels.to_code(id)
	check(code.begins_with(MyLevels.CODE), "a beaten level becomes a code (%d letters)" % code.length())
	var given := MyLevels.add(MyLevels.from_code(code + "\n"))
	var theirs := MyLevels.info_of(given)
	check(theirs.is_shared and theirs.author == "TESTER" and _print_of(MyLevels.read(given)) == _print_of(MyLevels.read(id)), "the code brings back the same level")
	var ghost := Records.run_of("maker", theirs)
	check(ghost != null and ghost.ticks == best.ticks and ghost.places[-1].distance_to(best.places[-1]) < 0.2, "with its maker's run to race")
	check(MyLevels.to_code(given) != "", "it can be passed on")
	Game.is_building = false
	Game.play(self, theirs, "maker")
	await _frames(4)
	room = current_scene as MovementRoom
	check(room.trial.rival != null and Records.name_of(Game.rival) == "TESTER", "the maker's ghost runs along")
	Game.leave_level(self)
	await _frames(4)
	check(current_scene is TitleScreen and current_scene._build != null, "leaving goes back to your levels")
	data = MyLevels.read(id)
	data.solids[1][2] += 8.0
	MyLevels.write(id, data)
	check(Records.run_of("best", MyLevels.info_of(id)) == null, "changing the level clears its time")


func _finish(room: MovementRoom, way: float) -> void:
	var held := Held.new()
	room.player.controls = held
	for i in 400:
		await physics_frame
		held.way = way
		if room.trial.phase == TimeTrial.Phase.DONE:
			break


func _test_page() -> void:
	# Opening a level and leaving without doing anything must not empty the achievements file.
	Achievements.add("rebound", 3)
	Achievements.save()
	Achievements._from = ""
	Achievements.save()
	check(FileAccess.get_file_as_string(Achievements.path()).contains("rebound"), "achievements survive being saved before they are read")
	Game.open_title(self)
	await _frames(4)
	var title := current_scene as TitleScreen
	title._open_build()
	var page: MyLevelsPage = title._build
	for i in 12:
		MyLevels.add(LevelDraft.blank("LEVEL %d" % i, "luminous_wilds"))
	page.show_levels()
	check(page._list.items.size() <= 13 and page._list.position.y + page._list.items.size() * page._list.row <= 330.0, "a long list fits on the page")
	page._show_worlds()
	check(page._list.items.size() == 6, "all five worlds can be built in")
	page._show_sources()
	check(page._list.items.size() == 1, "no game levels to copy before finishing any")
	Options.switches.open_all = true
	page._show_sources()
	check(page._list.items.size() >= 7, "every world is there once it is open")
	Options.switches.open_all = false
	page.take_in("nonsense")
	check(page._note.begins_with("NO LEVEL FOUND"), "nonsense is turned away kindly")
	TitleScreen.pasted_level = 'Here it is:\n```json\n{"name":"FROM AN AI","spawn":[60,0],"goal":[500,0],"solids":[[0,0,600,96]]}\n```\nTo play it: copy the whole block'
	title._open_pasted()
	check(TitleScreen.pasted_level == "" and MyLevels.all().any(func(i: Dictionary) -> bool: return i.name == "FROM AN AI") and title._build._note.begins_with("GOT IT"), "a level pasted on the website is ready to play (%s)" % title._build._note)
