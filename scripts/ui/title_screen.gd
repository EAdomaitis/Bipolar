class_name TitleScreen
extends Node2D
## The first thing players see: the name, Kelvin changing states, and the main menu.

const CHANGE_EVERY := 2.6
const STATES := [KelvinState.FLOW, KelvinState.ICE, KelvinState.FLOW, KelvinState.FIRE]
const NAME := "BIPOLAR"
const LETTER := 9.0
const NAME_Y := 40.0

## Kelvin standing still, with no floor under him to check.
class Standing extends KelvinSprites:
	func _pose() -> StringName:
		return &"idle"

## Browsers stay silent until the first click or key, so the browser version waits for one.
static var needs_click := OS.has_feature("web")
## Elsewhere the first screen waits only once, to show the controls. Tests and tools go straight to the menu.
static var shows_controls := DisplayServer.get_name() != "headless" and OS.has_feature("template")

## The level to point at when leaving a level opened from the list of times.
static var times_at := ""
## True to come back to the list of speedruns.
static var opens_speedruns := false
## The level to point at in the list of the player's own levels, when coming back from one.
static var opens_build_at := ""

var _stage := MenuStage.new()
var _shade := Node2D.new()
var _front := Node2D.new()
var _list := MenuList.new()
var _settings: SettingsPage
var _about: AboutPage
var _music_page: MusicPage
var _times: TimesPage
var _awards: AwardsPage
var _build: MyLevelsPage
var _name_page: NamePage
var _board: BoardPage
## The level a shared link asked for, until it is opened.
static var link_code := _code_from_link()
static var pasted_level := _level_from_page()
var _kelvin := Standing.new()
var _hero := Node2D.new()
var _card: ControlsCard
## Most of the fire burns behind the name, so it stays easy to read.
var _back_fire := Flames.new()
var _fire := Flames.new()
var _snow := Snowflakes.new()
var _clock := 0.0
var _owed := 0.0
var _turn := 0
var _middle := 320.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	CloudSave.begin(get_tree())
	Online.catch_up(get_tree())
	TouchControls.join(get_tree())
	_middle = get_viewport_rect().size.x * 0.5
	get_viewport().size_changed.connect(_find_middle)
	add_child(_stage)
	_stage.setup("luminous_wilds")
	add_child(_shade)
	_shade.draw.connect(func() -> void: _shade.draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.05, 0.03, 0.12, 0.34)))
	add_child(_back_fire)
	add_child(_front)
	_front.draw.connect(_draw_front)
	var player: Player = load("res://scenes/player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	_hero.position = Vector2(_middle, 246)
	_hero.scale = Vector2.ONE * 2.2
	add_child(_hero)
	_hero.add_child(_kelvin)
	_kelvin.setup(player)
	add_child(_snow)
	add_child(_fire)
	_list.wide = 200.0
	add_child(_list)
	_show_list()
	if shows_controls and not Options.switches.knows_controls:
		needs_click = true
	_list.visible = not needs_click
	if needs_click:
		_card = ControlsCard.new()
		_card.position = Vector2(_middle, 246)
		add_child(_card)
	if times_at != "":
		_open_times()
		_times.pick_level(times_at)
		times_at = ""
	elif opens_build_at != "":
		_open_build()
		_build.show_level(opens_build_at)
		opens_build_at = ""
	elif opens_speedruns:
		opens_speedruns = false
		_show_speedruns()


## Turning a phone, or resizing the window, moves the middle.
func _find_middle() -> void:
	var by := get_viewport_rect().size.x * 0.5 - _middle
	_middle += by
	for node: Variant in [_hero, _card, _list, _settings, _about, _music_page, _times, _awards, _build, _name_page, _board]:
		if is_instance_valid(node):
			node.position.x += by
	_shade.queue_redraw()


## These two pages have no Back line to tap.
func touch_mode() -> TouchControls.Mode:
	for page: Variant in [_times, _awards]:
		if is_instance_valid(page) and page.is_visible_in_tree() and not page.is_queued_for_deletion() and page.get("_board") == null:
			return TouchControls.Mode.BACK
	return TouchControls.Mode.NONE


func _show_list(first := "Start") -> void:
	for node: Node2D in [_front, _hero, _snow, _fire, _back_fire]:
		node.visible = true
	_list.position = Vector2(_middle, 264)
	var items: Array[Dictionary] = [
		{"label": "Start", "act": func() -> void: Game.begin(get_tree())},
		{"label": "Build", "act": _open_build},
		{"label": "Records", "act": _show_records},
		{"label": "Settings", "act": _open_settings},
		{"label": "Music", "act": _open_music},
		{"label": "About the creator", "act": _open_about},
	]
	# A browser game ends by closing the page.
	if not OS.has_feature("web"):
		items.append({"label": "Quit", "act": func() -> void: get_tree().quit()})
	_list.row = 15.5 if items.size() < 7 else 13.4
	_list.letter = 1.5
	var labels := items.map(func(item: Dictionary) -> String: return item.label)
	_fill(items, maxi(labels.find(first), 0), 200.0, Callable())


## Puts a list under the name. `back` is what Esc does.
func _fill(items: Array[Dictionary], first: int, wide: float, back: Callable) -> void:
	for link in _list.backed.get_connections():
		_list.backed.disconnect(link.callable)
	if back.is_valid():
		_list.backed.connect(back)
	_list.wide = wide
	_list.show_items(items, first)


## Leaderboards for levels and for whole runs, and what goes on them.
func _show_records(first := "") -> void:
	for node: Node2D in [_front, _hero, _snow, _fire, _back_fire]:
		node.visible = true
	var items: Array[Dictionary] = [
		{"label": "Leaderboards", "act": _open_times},
		{"label": "Speedrun", "act": _show_speedruns},
		{"label": "Your name", "act": _open_name},
		{"label": "Achievements", "act": _open_awards},
	]
	var back := func() -> void: _show_list("Records")
	items.append({"label": "Back", "act": back})
	_list.row = 18.0
	_list.letter = 2.0
	var labels := items.map(func(item: Dictionary) -> String: return item.label)
	_fill(items, maxi(labels.find(first), 0), 200.0, back)


func _show_speedruns(first := 0) -> void:
	_hide_all()
	_front.visible = true
	_list.position = Vector2(_middle, 160)
	_list.row = 18.0
	_list.letter = 2.0
	var items: Array[Dictionary] = []
	for id: String in [""] + Game.catalog().worlds.map(func(w: Dictionary) -> String: return w.id):
		if Speedrun.levels_of(id).is_empty():
			continue
		if Speedrun.is_open(id):
			var best := Speedrun.best(id)
			items.append({"label": Speedrun.name_of(id), "value": GhostRun.time_text(best.ticks) if not best.is_empty() else "No time yet", "act": _open_speedrun.bind(id, items.size())})
		elif id == "" or Progress.is_unlocked(Game.world(id)):
			items.append({"label": Speedrun.name_of(id), "value": "Beat it first", "color": Color(MenuList.QUIET, 0.5), "act": func() -> void: pass})
	var back := func() -> void:
		_list.position = Vector2(_middle, 264)
		_show_records("Speedrun")
	items.append({"label": "Back", "act": back})
	_fill(items, first, 400.0, back)


## A run's leaderboard, with its start on top.
func _open_speedrun(id: String, at: int) -> void:
	_hide_all()
	_board = BoardPage.new()
	_board.is_speedrun = true
	_board.speedrun = id
	_board.position.x = _middle
	add_child(_board)
	_board.closed.connect(func() -> void:
		_board.queue_free()
		_show_speedruns(at))


func _open_name() -> void:
	_hide_all()
	_name_page = NamePage.new()
	_name_page.position.x = _middle
	add_child(_name_page)
	_name_page.closed.connect(func() -> void:
		_name_page.queue_free()
		_show_records("Your name"))


## The browser's address holds a code when someone followed a link to a level.
static func _code_from_link() -> String:
	if not OS.has_feature("web"):
		return ""
	var found: Variant = JavaScriptBridge.eval("location.search", true)
	return Online.code_in(found) if found is String and found.contains("level=") else ""


## A level the player pasted on the website's level page. It waits in the browser, and is taken once.
static func _level_from_page() -> String:
	if not OS.has_feature("web"):
		return ""
	var found: Variant = JavaScriptBridge.eval("(() => { try { if (!/[?&]paste=/.test(location.search)) return ''; const t = localStorage.getItem('bipolar-paste') || ''; localStorage.removeItem('bipolar-paste'); return t; } catch (e) { return ''; } })()", true)
	return found if found is String else ""


func _open_pasted() -> void:
	_open_build()
	_build.take_in(pasted_level)
	pasted_level = ""


func _open_link() -> void:
	_open_build()
	_build.get_shared(link_code)
	link_code = ""


func _open_build() -> void:
	_hide_all()
	_build = MyLevelsPage.new()
	_build.position.x = _middle
	add_child(_build)
	_build.closed.connect(func() -> void:
		_build.queue_free()
		_show_list("Build"))


func _open_awards() -> void:
	_hide_all()
	_awards = AwardsPage.new()
	_awards.position.x = _middle
	add_child(_awards)
	_awards.closed.connect(func() -> void:
		_awards.queue_free()
		_show_records("Achievements"))


func _input(event: InputEvent) -> void:
	if needs_click and event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		needs_click = false
		if _card != null:
			_card.queue_free()
			_card = null
		if not Options.switches.knows_controls:
			Options.switches.knows_controls = true
			Options.save()
		get_viewport().set_input_as_handled()
		_show_list()
		if pasted_level != "":
			_open_pasted()
		elif link_code != "":
			_open_link()


func _hide_all() -> void:
	for node: Node2D in [_front, _hero, _snow, _fire, _back_fire, _list]:
		node.visible = false


func _open_settings() -> void:
	_hide_all()
	if _settings == null:
		_settings = SettingsPage.new()
		_settings.position.x = _middle
		add_child(_settings)
		_settings.setup(_stage.music)
		_settings.closed.connect(func() -> void: _show_list("Settings"))
	else:
		_settings.open()


func _open_music() -> void:
	_hide_all()
	if _music_page == null:
		_music_page = MusicPage.new()
		_music_page.position.x = _middle
		add_child(_music_page)
		_music_page.setup(_stage.music)
		_music_page.closed.connect(func() -> void: _show_list("Music"))
	else:
		_music_page.open()


func _open_times() -> void:
	_hide_all()
	_times = TimesPage.new()
	_times.position.x = _middle
	add_child(_times)
	_times.closed.connect(func() -> void:
		_times.queue_free()
		_show_records("Leaderboards"))


func _open_about() -> void:
	_hide_all()
	_about = AboutPage.new()
	_about.position.x = _middle
	add_child(_about)
	_about.closed.connect(func() -> void:
		_about.queue_free()
		_show_list("About the creator"))


func _process(delta: float) -> void:
	_clock += delta
	if _clock > CHANGE_EVERY:
		_clock = 0.0
		_turn = (_turn + 1) % STATES.size()
		_kelvin.change_state(STATES[_turn])
	var left := _middle - PixelLetters.width(NAME, LETTER) * 0.5
	var word := PixelLetters.width(NAME, LETTER)
	# Snow falls off the cold end of the name, and the hot end burns.
	if _rng.randf() < delta * 9.0:
		_snow.add(Vector2(left + _rng.randf() * word * 0.36, NAME_Y + _rng.randf_range(20, 64)), Vector2(_rng.randf_range(-30, 6), 10), 2.4, _rng.randf_range(9, 19), 0.6, 26.0)
	_owed += delta * 95.0
	while _owed >= 1.0:
		_owed -= 1.0
		_back_fire.add(Vector2(left + word * _rng.randf_range(0.70, 1.0), NAME_Y + _rng.randf_range(0, 58)), Vector2(_rng.randf_range(-30, 30), -40), _rng.randf_range(0.4, 0.9), _rng.randf_range(24, 48))
	if _rng.randf() < delta * 10.0:
		_fire.add(Vector2(left + word * _rng.randf_range(0.66, 1.0), NAME_Y + _rng.randf_range(4, 60)), Vector2(_rng.randf_range(-20, 20), -10), _rng.randf_range(0.3, 0.6), _rng.randf_range(10, 20))
	_front.queue_redraw()


func _draw_front() -> void:
	var at := Vector2(_middle - PixelLetters.width(NAME, LETTER) * 0.5, NAME_Y)
	for i in NAME.length():
		var along := i / float(NAME.length() - 1)
		var color: Color = KelvinState.COLORS[KelvinState.ICE].lerp(KelvinState.COLORS[KelvinState.FLOW], minf(along * 2.0, 1.0)) if along < 0.5 \
				else KelvinState.COLORS[KelvinState.FLOW].lerp(KelvinState.COLORS[KelvinState.FIRE], along * 2.0 - 1.0)
		# The beat runs through the name, one letter after another.
		var hop := _stage.music.flow.pulse_at(_stage.music.flow.center.x + i * 34.0)
		var spot := at + Vector2(i * 6.0 * LETTER, -7.0 * hop)
		color = color.lightened(0.45 * hop)
		PixelLetters.draw(_front, NAME[i], spot + Vector2(4, 5), LETTER, Color(0.04, 0.02, 0.10, 0.9))
		PixelLetters.draw(_front, NAME[i], spot, LETTER, color)
		PixelLetters.draw(_front, NAME[i], spot + Vector2(0, -2), LETTER, Color(color.lightened(0.55), 0.35))
	PixelLetters.draw_centered(_front, "A GAME BY SPANKYLABS", Vector2(_middle, NAME_Y + 76), 1.0, Color(1, 1, 1, 0.8))
	if needs_click:
		PixelLetters.draw_centered(_front, TouchControls.hint("CLICK OR PRESS ANY KEY", "TAP TO START"), Vector2(_middle, 324), 2.0, Color(1, 1, 1, 0.65 + 0.35 * sin(_clock * 4.0)))
