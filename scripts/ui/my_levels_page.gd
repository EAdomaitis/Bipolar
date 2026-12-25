class_name MyLevelsPage
extends Node2D
## Your own levels, and ones you were given: make, play, change and share them.

signal closed

const GUIDE := "https://spankylabs.com/play/make/"
const PER_PAGE := 7
const WORLD_NAMES := {"luminous_wilds": "Luminous Wilds", "ember_sanctum": "Ember Sanctum", "frost_citadel": "Frost Citadel", "astral_ruins": "Astral Ruins", "the_equinox": "The Equinox"}

var _list := MenuList.new()
var _prompt := TextPrompt.new()
var _title := ""
var _under := ""
var _note := ""
var _note_left := 0.0
var _page := 0
var _back := Callable()
var _board: BoardPage
## The level being shared, whose code is shown large.
var _big := ""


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
	_big = ""
	_list.position.y = 74.0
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
		{"label": "Make one with AI", "act": func() -> void:
			OS.shell_open(GUIDE)
			say("The guide opens in your browser")},
		{"label": "Paste a level or a code", "act": _paste},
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
		items.append_array(_race_and_watch(info))
		items.append({"label": "Build on a copy", "act": _remix.bind(id)})
	else:
		under = "You beat it in " + GhostRun.time_text(best.ticks) if best != null else "Beat it yourself, then you can share it"
		if best != null:
			items.append_array(_race_and_watch(info))
		items.append({"label": "Change it", "act": func() -> void: Game.open_editor(get_tree(), id)})
	items.append({"label": "Share it", "act": _share.bind(id)})
	if not info.is_shared:
		items.append({"label": "Rename", "act": _rename.bind(id)})
		items.append({"label": "Make a copy", "act": _remix.bind(id)})
	if info.is_shared and Online.board_of(info) != "":
		items.append({"label": "Report this level", "act": func() -> void:
			Online.report(get_tree(), "level", info.code, func(answer: Dictionary) -> void:
				say(Online.why(answer) if answer.has("error") else "Thanks. Someone will look at it"))})
	items.append({"label": "Delete", "act": _ask_delete.bind(id)})
	var back := func() -> void: show_levels(id)
	items.append({"label": "Back", "act": back})
	_show(info.name, under, items, back, first)


func _race_and_watch(info: Dictionary) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for wants: String in ["race", "watch"]:
		items.append({"label": wants, "act": func() -> void:
			_list.visible = false
			_board = BoardPage.new()
			_board.info = info
			_board.wants = wants
			add_child(_board)
			_board.closed.connect(func() -> void:
				_board.queue_free()
				_board = null
				show_level(info.id, 1 if wants == "race" else 2))})
	return items


func _remix(id: String) -> void:
	var data := MyLevels.read(id)
	data.erase("is_shared")
	data.erase("maker_run")
	data.erase("author")
	data.erase("code")
	data.erase("code_stamp")
	data.name = (data.name.left(MyLevels.LONGEST_NAME - 5) + " COPY")
	Game.open_editor(get_tree(), MyLevels.add(data))


func _rename(id: String) -> void:
	_ask("Name this level", MyLevels.read(id).name, func(text: String) -> void:
		var name := MyLevels.clean_name(text)
		if name != "":
			var data := MyLevels.read(id)
			data.name = name
			MyLevels.write(id, data)
		show_level(id))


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
	if Online.board_of(info) != "":
		_show_share(id)
	elif info.is_shared:
		_copy_whole(id)
	elif not Online.has_name():
		NamePage.ask_name(get_tree(), _prompt, func(answer: Dictionary) -> void:
			if answer.has("error"):
				say(Online.why(answer))
			else:
				_share(id))
	else:
		var data := MyLevels.read(id)
		data.author = Online.name_or_blank()
		MyLevels.write(id, data)
		say("Getting its code")
		Online.share_level(get_tree(), id, func(answer: Dictionary) -> void:
			if answer.has("error"):
				# Without a connection the whole level can still be handed over as text.
				_show_share(id)
				say(Online.why(answer))
			else:
				_note_left = 0.0
				_show_share(id))


## Its code, and every way to pass it on.
func _show_share(id: String) -> void:
	var info := MyLevels.info_of(id)
	var code := Online.board_of(info)
	var items: Array[Dictionary] = []
	if code != "":
		var text := "Can you beat my Bipolar level %s? The code is %s" % [info.name, Online.pretty(code)]
		if info.is_shared:
			text = "Can you beat this Bipolar level, %s? The code is %s" % [info.name, Online.pretty(code)]
		items.append({"label": "Copy the code", "act": func() -> void:
			DisplayServer.clipboard_set(Online.pretty(code))
			say("Copied. Others add it on their Build page")})
		items.append_array(ShareLinks.items(text, Online.level_link(code), say))
	items.append({"label": "Copy the whole level as text", "act": _copy_whole.bind(id)})
	var back := func() -> void: show_level(id)
	items.append({"label": "Back", "act": back})
	_show("Share " + info.name, "Anyone can play it with this code, or just by opening the link" if code != "" else "", items, back)
	_big = Online.pretty(code) if code != "" else ""
	_list.position.y = 118.0 if _big != "" else 74.0


## Long, but it needs no connection.
func _copy_whole(id: String) -> void:
	DisplayServer.clipboard_set(MyLevels.to_code(id))
	say("Copied. It is long, and holds the whole level")


func _paste() -> void:
	# Browsers only hand over what was copied if the player pastes it themselves.
	if OS.has_feature("web"):
		var pasted: Variant = JavaScriptBridge.eval("window.prompt('Paste a level here: everything your AI wrote, or a short code like ABC-DEF-GHJ')", true)
		if pasted is String:
			take_in(pasted)
		return
	var copied := DisplayServer.clipboard_get()
	if not MyLevels.from_code(copied).is_empty():
		take_in(copied)
	else:
		_ask("Type the level's short code", Online.pretty(Online.code_in(copied)) if Online.code_in(copied) != "" else "", take_in)


## Fetches a shared level and shows it.
func get_shared(code: String) -> void:
	say("Getting the level")
	Online.get_level(get_tree(), code, func(answer: Dictionary) -> void:
		if answer.has("error"):
			say("No level has that code" if answer.error == "gone" else Online.why(answer))
		else:
			_note_left = 0.0
			show_level(answer.id))


func _on_files_dropped(files: PackedStringArray) -> void:
	var file := FileAccess.open(files[0], FileAccess.READ)
	if file != null and file.get_length() <= MyLevels.MAX_BYTES:
		take_in(file.get_as_text())


## Adds a level from a short code, a long one, or what an AI wrote, and shows it.
func take_in(text: String) -> void:
	if Online.code_in(text) != "":
		get_shared(Online.code_in(text))
		return
	var data := MyLevels.from_code(text)
	if data.is_empty():
		say("No level found in that. Copy all of it first")
		return
	show_level(MyLevels.add(data))
	say("Got it" if data.get("is_shared", false) else "Got it. Beat it, and you can share it")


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
	if _board != null:
		return
	draw_rect(Rect2(-232, 10, 464, 340), Color(0.05, 0.03, 0.12, 0.72))
	PixelLetters.draw_centered(self, _title, Vector2(0, 22), 3.0 if _title.length() < 22 else 2.0, Color.WHITE)
	PixelLetters.draw_centered(self, _under, Vector2(0, 52), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	if _big != "":
		PixelLetters.draw_centered(self, _big, Vector2(0, 72), 4.0, BoardPage.GOAL)
	if _note_left > 0.0:
		PixelLetters.draw_centered(self, _note, Vector2(0, 334), 1.0, EditorMarks.PICKED)
