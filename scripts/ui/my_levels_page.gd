class_name MyLevelsPage
extends Node2D
## Your own levels, and ones you were given: make, play, change and share them.

signal closed

const PER_PAGE := 8
const WORLD_NAMES := {"luminous_wilds": "Luminous Wilds", "ember_sanctum": "Ember Sanctum", "frost_citadel": "Frost Citadel", "astral_ruins": "Astral Ruins"}

var _list := MenuList.new()
var _prompt := TextPrompt.new()
var _title := ""
var _under := ""
var _note := ""
var _note_left := 0.0
var _page := 0
var _back := Callable()


func _ready() -> void:
	_list.wide = 400.0
	_list.position = Vector2(0, 74)
	add_child(_list)
	_list.backed.connect(func() -> void: _back.call())
	_prompt.position = Vector2(0, 180)
	_prompt.visible = false
	add_child(_prompt)
	get_window().files_dropped.connect(_on_files_dropped)
	show_levels()


func _process(delta: float) -> void:
	_note_left -= delta
	queue_redraw()


func say(text: String) -> void:
	_note = text.to_upper()
	_note_left = 6.0


func _show(title: String, under: String, items: Array[Dictionary], back: Callable, first := 0) -> void:
	_title = title.to_upper()
	_under = under.to_upper()
	_back = back
	_list.row = 18.0
	_list.letter = 1.5
	_list.show_items(items, first)


func _close() -> void:
	closed.emit()


# The list of levels.

func show_levels(pick := "") -> void:
	var levels := MyLevels.all()
	var at := -1
	for i in levels.size():
		if levels[i].id == pick:
			at = i
	if at >= 0:
		_page = at / PER_PAGE
	_page = clampi(_page, 0, maxi(levels.size() - 1, 0) / PER_PAGE)
	var items: Array[Dictionary] = [
		{"label": "New level", "act": _show_worlds},
		{"label": "Start from a game level", "act": _show_sources},
		{"label": "Add a level from a code", "act": _paste},
	]
	var first := 0
	for i in range(_page * PER_PAGE, mini((_page + 1) * PER_PAGE, levels.size())):
		var info := levels[i]
		if i == at:
			first = items.size()
		items.append({"label": info.name, "value": _state_of(info), "act": show_level.bind(info.id)})
	if levels.size() > PER_PAGE:
		items.append({"label": "Page", "value": "%d / %d" % [_page + 1, (levels.size() - 1) / PER_PAGE + 1], "adjust": func(by: int) -> void:
			_page = posmod(_page + by, (levels.size() - 1) / PER_PAGE + 1)
			show_levels()
			_list.picked = _list.items.size() - 2})
	items.append({"label": "Back", "act": _close})
	_show("Build", "Make something SpankyMcCracken can't beat" if levels.is_empty() else "Your levels", items, _close, first)
	# With a full page, thirteen rows still have to fit.
	_list.row = minf(18.0, 244.0 / items.size())


func _state_of(info: Dictionary) -> String:
	var best := Records.run_of("best", info)
	var time := GhostRun.time_text(best.ticks) if best != null else "not beaten"
	return "by %s   %s" % [info.author, time] if info.is_shared and info.author != "" else time


# One level.

func show_level(id: String, first := 0) -> void:
	var info := MyLevels.info_of(id)
	if info.is_empty():
		show_levels()
		return
	var items: Array[Dictionary] = [{"label": "Play", "act": func() -> void: Game.play(get_tree(), info)}]
	var under := ""
	var best := Records.run_of("best", info)
	if info.is_shared:
		var theirs := Records.run_of("maker", info)
		under = "Made by %s" % info.author if info.author != "" else "Someone made this for you"
		if theirs != null:
			under += ", who beat it in " + GhostRun.time_text(theirs.ticks)
			items.append({"label": "Race the maker", "act": func() -> void: Game.play(get_tree(), info, "maker")})
		items.append({"label": "Build on a copy", "act": _remix.bind(id)})
	else:
		under = "You beat it in " + GhostRun.time_text(best.ticks) if best != null else "Beat it yourself, then you can share it"
		items.append({"label": "Change it", "act": func() -> void: Game.open_editor(get_tree(), id)})
	items.append({"label": "Copy its code to share", "act": _share.bind(id)})
	if not info.is_shared:
		items.append({"label": "Rename", "act": _rename.bind(id)})
		items.append({"label": "Make a copy", "act": _remix.bind(id)})
	items.append({"label": "Delete", "act": _ask_delete.bind(id)})
	var back := func() -> void: show_levels(id)
	items.append({"label": "Back", "act": back})
	_show(info.name, under, items, back, first)


func _remix(id: String) -> void:
	var data := MyLevels.read(id)
	data.erase("is_shared")
	data.erase("maker_run")
	data.erase("author")
	data.name = (data.name.left(MyLevels.LONGEST_NAME - 5) + " COPY")
	Game.open_editor(get_tree(), MyLevels.add(data))


func _rename(id: String) -> void:
	_ask("Name this level", MyLevels.read(id).name, func(text: String) -> void:
		var name := MyLevels.clean_name(text)
		if name != "":
			var data := MyLevels.read(id)
			data.name = name
			MyLevels.write(id, data)
		show_level(id, 3))


func _ask_delete(id: String) -> void:
	var back := func() -> void: show_level(id)
	_show("Delete %s?" % MyLevels.info_of(id).name, "It cannot be brought back", [
		{"label": "Keep it", "act": back},
		{"label": "Delete it for good", "act": func() -> void:
			MyLevels.remove(id)
			show_levels()},
	] as Array[Dictionary], back)


# Sharing.

func _share(id: String) -> void:
	var info := MyLevels.info_of(id)
	if MyLevels.proof(info) == null:
		say("Beat it yourself first. Then you can share it")
		return
	if not info.is_shared and Options.maker == "":
		_ask("Who made it? Use a nickname", "", func(text: String) -> void:
			Options.maker = MyLevels.clean_name(text)
			Options.save()
			if Options.maker != "":
				_share(id))
		return
	if not info.is_shared:
		var data := MyLevels.read(id)
		data.author = Options.maker
		MyLevels.write(id, data)
	DisplayServer.clipboard_set(MyLevels.to_code(id))
	say("Copied. Paste it to anyone who plays Bipolar")


func _paste() -> void:
	# Browsers only hand over what was copied if the player pastes it themselves.
	if OS.has_feature("web"):
		var pasted: Variant = JavaScriptBridge.eval("window.prompt('Paste the level code here')", true)
		if pasted is String:
			_take_in(pasted)
	else:
		_take_in(DisplayServer.clipboard_get())


func _on_files_dropped(files: PackedStringArray) -> void:
	var file := FileAccess.open(files[0], FileAccess.READ)
	if file != null and file.get_length() <= MyLevels.MAX_BYTES:
		_take_in(file.get_as_text())


func _take_in(text: String) -> void:
	var data := MyLevels.from_code(text)
	if data.is_empty():
		say("No level code found. Copy the whole code first")
		return
	show_level(MyLevels.add(data))
	say("Got it")


func _ask(title: String, text: String, then: Callable) -> void:
	for link in _prompt.answered.get_connections():
		_prompt.answered.disconnect(link.callable)
	_prompt.answered.connect(then, CONNECT_ONE_SHOT)
	_prompt.ask(title, text, MyLevels.LONGEST_NAME)


# Starting a new one.

func _show_worlds() -> void:
	var items: Array[Dictionary] = []
	for theme: String in WORLD_NAMES:
		items.append({"label": WORLD_NAMES[theme], "act": func() -> void:
			Game.open_editor(get_tree(), MyLevels.add(LevelDraft.blank("NEW LEVEL", theme)))})
	items.append({"label": "Back", "act": show_levels})
	_show("New level", "Which world should it look like? You can change it later", items, show_levels)


## Only levels the player has finished, so this never gives a later world away.
func _sources(world: Dictionary) -> Array:
	return Game.built_levels(world.id).filter(func(l: Dictionary) -> bool: return Options.switches.open_all or Progress.has_finished(l))


func _show_sources() -> void:
	var items: Array[Dictionary] = []
	for world: Dictionary in Game.catalog().worlds:
		if not _sources(world).is_empty():
			items.append({"label": world.name, "act": _show_source_levels.bind(world)})
	items.append({"label": "Back", "act": show_levels})
	_show("Start from a game level", "Finish a level to be able to build on it", items, show_levels)


func _show_source_levels(world: Dictionary) -> void:
	var items: Array[Dictionary] = []
	for info: Dictionary in _sources(world):
		items.append({"label": info.name, "act": func() -> void:
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.level_path(info)))
			data.name = info.name
			data.goal = data.get("goal", data.spawn)
			Game.open_editor(get_tree(), MyLevels.add(data))})
	items.append({"label": "Back", "act": _show_sources})
	_show(world.name, "You get a copy. The game's own level stays as it is", items, _show_sources)
	_list.row = minf(18.0, 244.0 / items.size())


func _draw() -> void:
	draw_rect(Rect2(-232, 10, 464, 340), Color(0.05, 0.03, 0.12, 0.72))
	PixelLetters.draw_centered(self, _title, Vector2(0, 22), 3.0 if _title.length() < 22 else 2.0, Color.WHITE)
	PixelLetters.draw_centered(self, _under, Vector2(0, 52), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	if _note_left > 0.0:
		PixelLetters.draw_centered(self, _note, Vector2(0, 334), 1.0, EditorMarks.PICKED)
