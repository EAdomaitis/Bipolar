class_name MapScreen
extends Node2D
## The overworld and each world's own map. Kelvin walks from square to square along the paths.
## Maps are rows of letters in worlds.json: . sea, # land, * land with scenery, + path,
## = bridge, & land with the world's landmark, and 1 to 9 then 0 for the places he can go. Each level shows what it is about.
## > is the way back to the world map, after the last level.
## A world with "map_part" is not on the map until it opens. Then it "arrives" from the "sky" or the "sea", once.

const TILE := 24.0
const TOP := 11.0
const STEP_TIME := 0.11
## Colors by world: grass, its lit edge, cliff, road, deep sea, shallows.
const LAND := {
	"luminous_wilds": [Color("23605a"), Color("6fd6a4"), Color("3d2a63"), Color("d9b98a"), Color("0d1440"), Color("1f7f96")],
	"ember_sanctum": [Color("6a3036"), Color("ff9a55"), Color("32161f"), Color("e0a070"), Color("1c0f2c"), Color("7c3550")],
	"frost_citadel": [Color("8fb8e8"), Color("ffffff"), Color("3d66ad"), Color("5f7fc0"), Color("081440"), Color("2f86c8")],
	"astral_ruins": [Color("9a6488"), Color("ffd9b8"), Color("4a2a5c"), Color("ffe3b0"), Color("170f3a"), Color("6a4aa0")],
	"the_equinox": [Color("a99bb8"), Color("fff0de"), Color("4c3f66"), Color("c48cff"), Color("120c2c"), Color("5b4496")],
}
const LANDMARKS := preload("res://art/sprites/map_landmarks.png")
const LANDMARK := Vector2(224, 208)
const FORTRESS := preload("res://art/sprites/map_fortress.png")
## How large landmarks are drawn on the world map.
const LANDMARK_SIZE := 0.42
## Seconds for a world to come down, or up, and for the clouds to leave all four.
const ARRIVE_TIME := {"sky": 6.0, "sea": 3.6, "mist": 4.0}
## The clouds leave one world after the other: how much later each is, and how long each takes.
const CLOUD_GAP := 0.45
const CLOUD_TIME := 2.65
const NOWHERE := Vector2i(-99, -99)
## Which landmark each place uses. A world's own map shows it too.
const LANDMARK_OF := {"tutorial": 0, "wilds": 1, "ember": 2, "frost": 3, "astral": 4, "arena": 5}
## What drifts over each kind of land: color, and how fast it rises (or falls, below 0).
const WEATHER := {
	"luminous_wilds": [Color("b8ffd8"), 5.0], "ember_sanctum": [Color("ffae5a"), 16.0],
	"frost_citadel": [Color("ffffff"), -13.0], "astral_ruins": [Color("ffe9a8"), 7.0], "the_equinox": [Color("c79aff"), 9.0],
}
const DECOR := {"luminous_wilds": "wilds", "ember_sanctum": "ember", "frost_citadel": "frost", "astral_ruins": "astral", "the_equinox": "equinox"}
const DONE := Color("ffd27a")
## What a level is about: its symbol in rows of pixels, its color and its name.
const FOCUS := {
	"platforming": {"icon": ["...#...", "..###..", ".#####.", "...#...", ".#.#.#.", "..###..", "...#..."], "color": Color("7fe6b0"), "name": "PLATFORMING"},
	"combat": {"icon": ["#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", "##...##", "##...##"], "color": Color("ff8a70"), "name": "COMBAT"},
	"puzzle": {"icon": [".###...", "#...#..", "#...#..", ".###...", "..#....", "..###..", "..##..."], "color": Color("7fd4ff"), "name": "PUZZLE"},
	"boss": {"icon": ["#.....#", "##...##", ".#####.", ".#.#.#.", ".#####.", "..###..", "..#.#.."], "color": Color("ff6fd8"), "name": "BOSS"},
	"rules": {"icon": ["..#.#..", ".#####.", "##...##", ".#.#.#.", "##...##", ".#####.", "..#.#.."], "color": Color("ffd27a"), "name": "NEW RULES"},
	"free": {"icon": ["..#....", "..##...", "..###..", "..####.", "..###..", "..##...", "..#...."], "color": Color("c9b8ff"), "name": "FREE PLAY"},
	"targets": {"icon": ["..###..", ".#...#.", "#..#..#", "#.###.#", "#..#..#", ".#...#.", "..###.."], "color": Color("ff6f88"), "name": "TARGETS"},
}

var _stage := MenuStage.new()
var _face := Node2D.new()
var _sea := ColorRect.new()
var _sea_look := ShaderMaterial.new()
var _list := MenuList.new()
var _rows: Array = []
## The places on this map: worlds, or a world's levels.
var _places: Array = []
var _spots: Array[Vector2i] = []
var _tiles := {}
## The square that leads back to the world map.
var _exit := NOWHERE
var _sheets := {}
var _at := Vector2i.ZERO
var _from := Vector2i.ZERO
var _moved := 1.0
var _side := 1
## Squares still to walk after a click or tap, and whether to open what is at the end.
var _way: Array[Vector2i] = []
var _opens := false
var _time := 0.0
var _left := 0.0
var _state := KelvinState.FLOW
## The list of people to race or watch, while it is open.
var _board: BoardPage
var _note := ""
var _note_left := 0.0
## Worlds still to be shown arriving, first one now, and how far along it is from 0 to 1.
var _arriving: Array[int] = []
var _arrival := 0.0
var _land: Image
var _land_view: ImageTexture
static var _last_spot := {}
## The level he was just playing, which is where the map puts him.
static var came_from := ""


## Progress from another device can open more of the map.
func _on_arrived() -> void:
	get_tree().reload_current_scene.call_deferred()


func _ready() -> void:
	var world := Game.world(Game.place)
	if is_instance_valid(CloudSave.here):
		CloudSave.here.arrived.connect(_on_arrived)
	add_child(_stage)
	_stage.setup(world.get("theme", "astral_ruins"))
	_rows = world.map.duplicate() if world.has("map") else Game.catalog().map.duplicate()
	_places = world.levels if world.has("map") else Game.catalog().worlds
	if not world.has("map"):
		_add_parts()
	TouchControls.join(get_tree())
	_find_middle()
	get_viewport().size_changed.connect(_find_middle)
	_read_map(world.get("theme", ""))
	_at = _first_spot()
	if not can_walk(_at):
		_at = _spots[0]
	_from = _at
	add_child(_sea)
	_paint_sea()
	add_child(_face)
	_face.draw.connect(_draw_map)
	_list.wide = 300.0
	_list.visible = false
	_list.backed.connect(func() -> void: _list.visible = false)
	add_child(_list)


## Turning a phone, or resizing the window, moves the middle.
func _find_middle() -> void:
	_left = (get_viewport_rect().size.x - TILE * _rows[0].length()) * 0.5
	_sea_look.set_shader_parameter("origin", Vector2(_left, TOP))
	_list.position.x = get_viewport_rect().size.x * 0.5
	if _board != null:
		_board.position.x = _list.position.x


func touch_mode() -> TouchControls.Mode:
	return TouchControls.Mode.NONE if _list.visible or _board != null else TouchControls.Mode.BACK


## The level he just left, or where he last stood. The first time, the first level he has not finished.
func _first_spot() -> Vector2i:
	var from := came_from
	came_from = ""
	for i in _places.size():
		if from != "" and _places[i].id == from:
			_last_spot[Game.place] = _spots[i]
			return _spots[i]
	if _last_spot.has(Game.place):
		return _last_spot[Game.place]
	if is_level_map():
		var last := 0
		for i in _places.size():
			if Game.is_built(_places[i]):
				last = i
				if not Progress.has_finished(_places[i]):
					break
		return _spots[last]
	return _spots[0]


## Lays the hidden worlds that have opened onto the map, and lists whatever opened since last time.
func _add_parts() -> void:
	for i in _places.size():
		var place: Dictionary = _places[i]
		if not Progress.is_unlocked(place):
			# A world that closes again, when Open everything goes off, arrives again later.
			Progress.unsee(place.id)
			continue
		if place.has("map_part"):
			var part: Dictionary = place.map_part
			for y in part.rows.size():
				var row: int = part.at[1] + y
				_rows[row] = _rows[row].left(part.at[0]) + part.rows[y] + _rows[row].substr(part.at[0] + part.rows[y].length())
		elif not _is_open(i):
			continue
		if place.has("after") and not Progress.has_seen(place.id):
			_arriving.append(i)


## The way a world arrives: "sky", "sea", or "mist" when it was only hidden by clouds.
func _arrives(index: int) -> String:
	return _places[index].get("arrives", "mist")


func is_arriving() -> bool:
	return not _arriving.is_empty()


## How far a world has come: 0 not yet, 1 all the way.
func _here(index: int) -> float:
	if index not in _arriving:
		return 1.0
	if index not in _coming():
		return 0.0
	return _cloud_part(index, _arrival) if _arrives(index) == "mist" else _arrival


func _cloud_part(index: int, arrival: float) -> float:
	return clampf((arrival * ARRIVE_TIME.mist - _coming().find(index) * CLOUD_GAP) / CLOUD_TIME, 0.0, 1.0)


## The clouds lift from all four worlds in one go. Everything else comes alone.
func _coming() -> Array[int]:
	var first := _arrives(_arriving[0])
	if first != "mist":
		return [_arriving[0]]
	return _arriving.filter(func(i: int) -> bool: return _arrives(i) == first)


func _arrive(delta: float) -> void:
	var index := _arriving[0]
	var kind := _arrives(index)
	var before := _arrival
	_arrival = minf(_arrival + delta / ARRIVE_TIME[kind], 1.0)
	if kind == "sky" and before < LANDED and _arrival >= LANDED:
		SoundBoard.menu(self, &"menu_pick")
	if kind == "mist":
		for i in _coming():
			if _cloud_part(i, before) < MapClouds.BURST and _cloud_part(i, _arrival) >= MapClouds.BURST:
				SoundBoard.menu(self, &"vent")
	if kind == "sea":
		_raise_land(index, smoothstep(0.0, 0.8, _arrival))
	if _arrival >= 1.0:
		for i in _coming():
			_arriving.erase(i)
			Progress.see(_places[i].id)
		_arrival = 0.0


## Lifts a world's island out of the sea: the shader turns heights into coast.
func _raise_land(index: int, up: float) -> void:
	var part: Dictionary = _places[index].map_part
	for y in part.rows.size():
		for x in part.rows[y].length():
			var spot := Vector2i(part.at[0] + x, part.at[1] + y)
			if _is_land(spot):
				_land.set_pixelv(spot, Color(up, up, up))
	_land_view.update(_land)


func _read_map(theme: String) -> void:
	_spots.resize(_places.size())
	_spots.fill(NOWHERE)
	for y in _rows.size():
		for x in _rows[y].length():
			var letter: String = _rows[y][x]
			if letter == ">":
				_exit = Vector2i(x, y)
			var number := 10 if letter == "0" else int(letter)
			if letter.is_valid_int() and number <= _places.size():
				_spots[number - 1] = Vector2i(x, y)
	for y in _rows.size():
		for x in _rows[y].length():
			var spot := Vector2i(x, y)
			_tiles[spot] = {"letter": _rows[y][x], "theme": theme if theme != "" else _theme_near(spot)}


func _theme_near(spot: Vector2i) -> String:
	var best := 0
	for i in _spots.size():
		if Vector2(_spots[i] - spot).length() < Vector2(_spots[best] - spot).length():
			best = i
	return _places[best].theme


## Hands the shape and colors of the land to the shader that draws it.
func _paint_sea() -> void:
	var grid := Vector2i(_rows[0].length(), _rows.size())
	_land = Image.create(grid.x, grid.y, false, Image.FORMAT_L8)
	var paints: Array[Image] = []
	for i in 3:
		paints.append(Image.create(grid.x, grid.y, false, Image.FORMAT_RGB8))
	for spot: Vector2i in _tiles:
		_land.set_pixelv(spot, Color.WHITE if _is_land(spot) else Color.BLACK)
		for i in 3:
			paints[i].set_pixelv(spot, LAND[_tiles[spot].theme][i])
	_sea_look.shader = preload("res://scripts/effects/map.gdshader")
	_land_view = ImageTexture.create_from_image(_land)
	_sea_look.set_shader_parameter("land", _land_view)
	for i in 3:
		_sea_look.set_shader_parameter(["tops", "rims", "cliffs"][i], ImageTexture.create_from_image(paints[i]))
	var home: Array = LAND[Game.world(Game.place).get("theme", "luminous_wilds")]
	_sea_look.set_shader_parameter("deep", home[4])
	_sea_look.set_shader_parameter("shallow", home[5])
	_sea_look.set_shader_parameter("grid", Vector2(grid))
	_sea_look.set_shader_parameter("origin", Vector2(_left, TOP))
	_sea_look.set_shader_parameter("tile", TILE)
	_sea.material = _sea_look
	_sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in _arriving:
		if _arrives(i) == "sea":
			_raise_land(i, 0.0)


## The index of the place he is standing on, or -1.
func place_here() -> int:
	return _spots.find(_at)


func can_walk(spot: Vector2i) -> bool:
	return _tiles.has(spot) and (_tiles[spot].letter in ["+", "="] or spot in _spots or spot == _exit)


func is_level_map() -> bool:
	return Game.world(Game.place).has("map")


func walk(way: Vector2i) -> void:
	if way.x != 0:
		_side = way.x
	if _moved < 1.0 or not can_walk(_at + way):
		return
	_from = _at
	_at += way
	_moved = 0.0
	_last_spot[Game.place] = _at


func _process(delta: float) -> void:
	_time += delta
	_note_left -= delta
	_moved = minf(_moved + delta / STEP_TIME, 1.0)
	if is_arriving():
		_arrive(delta)
	elif not _list.visible and _board == null and _moved >= 1.0:
		var way := Vector2i(int(signf(Input.get_axis("move_left", "move_right"))), int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("aim_up")))
		if way != Vector2i.ZERO:
			_way.clear()
			_opens = false
		if not _way.is_empty():
			walk(_way.pop_front() - _at)
		elif _opens:
			_opens = false
			choose()
			if not is_inside_tree():
				return # It opened another screen.
		elif way.x != 0 and can_walk(_at + Vector2i(way.x, 0)):
			walk(Vector2i(way.x, 0))
		elif way.y != 0:
			walk(Vector2i(0, way.y))
	_sea.size = get_viewport_rect().size
	_sea_look.set_shader_parameter("size", _sea.size)
	_sea_look.set_shader_parameter("beat", _beat())
	_face.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _list.visible or _board != null or is_arriving():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go_to(_spot_under(event.position))
	elif event.is_action_pressed("ui_accept"):
		choose()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if is_level_map():
			Game.open_map(get_tree())
		else:
			Game.open_title(get_tree())


## Walks to a square that was clicked or tapped. If it is a place, he opens it when he gets there.
func go_to(spot: Vector2i) -> void:
	if spot == NOWHERE:
		return
	var way := _way_to(spot)
	if way.is_empty() and spot != _at:
		return
	_way = way
	_opens = spot in _spots or spot == _exit


## The place whose picture was hit, or else the piece of road, or NOWHERE.
func _spot_under(at: Vector2) -> Vector2i:
	var best := NOWHERE
	# Worlds are large landmarks that stand up from their square. Levels are one square.
	var middle := Vector2.ZERO if is_level_map() else Vector2(0, -20)
	var nearest := 17.0 if is_level_map() else 46.0
	for spot in _spots + [_exit]:
		var far := (_spot_middle(spot) + middle).distance_to(at)
		if spot != NOWHERE and can_walk(spot) and far < nearest:
			nearest = far
			best = spot
	if best != NOWHERE:
		return best
	var tile := Vector2i(((at - Vector2(_left, TOP)) / TILE).floor())
	return tile if can_walk(tile) else NOWHERE


## The shortest way there along the paths, without the square he stands on. Empty if there is none.
func _way_to(goal: Vector2i) -> Array[Vector2i]:
	var came := {_at: _at}
	var open: Array[Vector2i] = [_at]
	while not open.is_empty() and not came.has(goal):
		var here: Vector2i = open.pop_front()
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			if can_walk(here + side) and not came.has(here + side):
				came[here + side] = here
				open.append(here + side)
	var way: Array[Vector2i] = []
	if came.has(goal):
		while goal != _at:
			way.push_front(goal)
			goal = came[goal]
	return way


func choose() -> void:
	if _at == _exit:
		SoundBoard.menu(self, &"menu_pick")
		Game.open_map(get_tree())
		return
	var index := place_here()
	if index < 0:
		return
	var here: Dictionary = _places[index]
	if is_level_map() and Game.is_built(here):
		if here.get("is_lab", false):
			Game.play(get_tree(), here)
		else:
			_show_card(here)
	elif not is_level_map() and not Progress.is_unlocked(here):
		_note = "BEAT %s FIRST" % " AND ".join(Progress.missing(here).map(func(w: Dictionary) -> String: return w.name.to_upper()))
		_note_left = 2.0
	elif here.has("map"):
		Game.open_map(get_tree(), here.id)
	elif here.has("levels") and here.levels.size() == 1:
		Game.play(get_tree(), here.levels[0])
	else:
		_note = "%s IS STILL BEING BUILT" % here.name.to_upper()
		_note_left = 2.0


func _show_card(info: Dictionary, first := 0) -> void:
	CreatorTimes.refresh(get_tree(), [info])
	var items: Array[Dictionary] = [
		{"label": "Play", "act": func() -> void: Game.play(get_tree(), info)},
		{"label": "Race", "act": _open_board.bind(info, "race")},
		{"label": "Watch", "act": _open_board.bind(info, "watch")},
		{"label": "Back", "act": func() -> void: _list.visible = false},
	]
	_list.position = Vector2(get_viewport_rect().size.x * 0.5, 184)
	_list.show_items(items, first, 0.1)


## Everyone who can be raced or watched on a level.
func _open_board(info: Dictionary, wants: String) -> void:
	_list.visible = false
	_board = BoardPage.new()
	_board.info = info
	_board.wants = wants
	_board.position.x = get_viewport_rect().size.x * 0.5
	_board.z_index = 5
	add_child(_board)
	_board.closed.connect(func() -> void:
		_board.queue_free()
		_board = null
		_show_card(info, 1 if wants == "race" else 2))


func _spot_middle(spot: Vector2) -> Vector2:
	return Vector2(_left, TOP) + (spot + Vector2(0.5, 0.5)) * TILE


func _is_land(spot: Vector2i) -> bool:
	return _tiles.has(spot) and _tiles[spot].letter not in [".", "="] and not _is_floating(spot)


## The fortress hangs in the air, with only a landing under it.
func _is_floating(spot: Vector2i) -> bool:
	var index := _spots.find(spot)
	return index >= 0 and _arrives(index) == "sky" and not is_level_map()


## Bridges to a new world unroll last.
func _is_built_yet(spot: Vector2i) -> bool:
	if not is_arriving() or is_level_map():
		return true
	for index in _arriving:
		if not _places[index].has("map_part"):
			continue
		var part: Dictionary = _places[index].map_part
		if Rect2i(part.at[0], part.at[1], part.rows[0].length(), part.rows.size()).has_point(spot):
			var far := absi(spot.x - _spots[index].x) / 4.0
			return _here(index) > 0.80 + 0.19 * (1.0 - far)
	return true


func _beat() -> float:
	return _stage.music.flow.pulse_at(_stage.music.flow.center.x)


func _draw_map() -> void:
	var view := _face.get_viewport_rect().size
	for spot: Vector2i in _tiles:
		if can_walk(spot) and _tiles[spot].letter == "=" and _is_built_yet(spot):
			_draw_bridge(spot)
	for layer in 3:
		for spot: Vector2i in _tiles:
			if can_walk(spot) and _tiles[spot].letter != "=" and not _is_floating(spot) and _is_built_yet(spot):
				_draw_road(spot, layer)
	# Far things first, so near ones stand in front.
	for y in _rows.size():
		for x in _rows[y].length():
			var spot := Vector2i(x, y)
			if _tiles[spot].letter == "*" and _is_built_yet(spot):
				_draw_decor(spot)
			elif _tiles[spot].letter == "&":
				if Game.place == "targets":
					_draw_range(_spot_middle(spot) + Vector2(0, 10), 1.0, 0.85)
				elif Game.place == "puzzles":
					_draw_jigsaw(_spot_middle(spot) + Vector2(0, 10), 1.0, 0.85)
				else:
					_draw_landmark(LANDMARK_OF.get(Game.place, 0), _spot_middle(spot) + Vector2(0, 10), Color.WHITE)
		if not is_level_map():
			for i in _spots.size():
				if _spots[i].y == y:
					_draw_world(i)
	for i in _spots.size():
		if _spots[i] != NOWHERE and _is_built_yet(_spots[i]):
			_draw_place(i)
	if _exit != NOWHERE:
		_draw_exit()
	_draw_weather()
	for i in _spots.size():
		if not is_level_map() and not _places[i].has("map_part"):
			MapClouds.draw(_face, _spot_middle(_spots[i]) - Vector2(0, 30), _here(i) if _is_open(i) else 0.0, _time, LAND[_places[i].theme][1])
	_draw_kelvin()
	_draw_words(view)


const LANDED := 0.62
const MINI_GAME := Color("35d6c0")

func _draw_world(index: int) -> void:
	var foot := _spot_middle(_spots[index]) - Vector2(0, 5)
	var up := _here(index)
	if _arrives(index) == "sky":
		_draw_fortress(foot + Vector2(0, 12), up)
		return
	if _places[index].id == "targets":
		if up > 0.15:
			_draw_range(foot, up)
		return
	if _places[index].id == "puzzles":
		if up > 0.15:
			_draw_jigsaw(foot, up)
		return
	if _places[index].has("map_part") and up < 1.0:
		# Rising out of the sea, with foam around it.
		var shown := smoothstep(0.15, 0.85, up)
		var size := LANDMARK * LANDMARK_SIZE
		_face.draw_texture_rect_region(LANDMARKS, Rect2(foot - Vector2(size.x * 0.5, size.y * shown), Vector2(size.x, size.y * shown)),
				Rect2(LANDMARK.x * LANDMARK_OF.get(_places[index].id, 0), 0, LANDMARK.x, LANDMARK.y * shown))
		return
	# It jumps up as its clouds burst, and settles.
	var pop := clampf((up - MapClouds.BURST) / 0.40, 0.0, 1.0)
	var is_out := _is_open(index) and pop > 0.0
	var stretch := 1.0 + (sin(pop * PI * 2.5) * 0.30 * (1.0 - pop) if is_out else 0.0)
	_draw_landmark(LANDMARK_OF.get(_places[index].id, 0), foot, Color.WHITE if is_out else Color(0.50, 0.48, 0.70), LANDMARK_SIZE, stretch)


## It comes down slowly out of the light, sinks a little as it stops, and hovers there.
func _draw_fortress(foot: Vector2, here: float) -> void:
	var fall := clampf(here / LANDED, 0.0, 1.0)
	var high := pow(1.0 - fall, 2.2) * 230.0
	var settle := clampf((here - LANDED) / (1.0 - LANDED), 0.0, 1.0)
	var dip := sin(settle * TAU) * 5.0 * (1.0 - settle)
	var size := FORTRESS.get_size() * 0.5
	var bob := sin(_time * 1.1) * 2.0
	# Its shadow on the water, and the light it came down in.
	_face.draw_set_transform(foot + Vector2(0, 6), 0.0, Vector2(1.0, 0.28))
	_face.draw_circle(Vector2.ZERO, 46.0 * (0.4 + 0.6 * fall), Color(0.02, 0.01, 0.10, 0.40 * fall))
	_face.draw_set_transform(Vector2.ZERO)
	if here < 1.0:
		var light := sin(minf(here * 1.15, 1.0) * PI) * 0.34
		var wide := 34.0 + 30.0 * fall
		_face.draw_polygon(PackedVector2Array([Vector2(foot.x - wide, -20), Vector2(foot.x + wide, -20), Vector2(foot.x + wide * 1.5, foot.y), Vector2(foot.x - wide * 1.5, foot.y)]),
				PackedColorArray([Color(0.86, 0.72, 1.0, light), Color(0.86, 0.72, 1.0, light), Color(0.7, 0.5, 1.0, 0.0), Color(0.7, 0.5, 1.0, 0.0)]))
		# Rings run out over the water as it stops.
		for i in 3:
			var ring := clampf((here - LANDED + 0.06 - i * 0.05) / 0.26, 0.0, 1.0)
			if ring > 0.0 and ring < 1.0:
				_face.draw_set_transform(foot + Vector2(0, 6), 0.0, Vector2(1.0, 0.3))
				_face.draw_arc(Vector2.ZERO, 30.0 + 190.0 * ring, 0.0, TAU, 48, Color(0.88, 0.80, 1.0, 0.7 * (1.0 - ring)), 2.5)
				_face.draw_set_transform(Vector2.ZERO)
	_face.draw_texture_rect(FORTRESS, Rect2(foot - Vector2(size.x * 0.5, size.y + high - dip + bob), size), false)


## The world's landmark, standing with its ground on `foot`.
func _draw_landmark(index: int, foot: Vector2, tint: Color, scaled := 0.5, stretch := 1.0) -> void:
	var size := LANDMARK * scaled * Vector2(2.0 - stretch, stretch)
	# Everything on the map hops to the beat, standing on its own foot.
	size *= Vector2(1.0 - 0.01 * _beat(), 1.0 + 0.03 * _beat())
	_face.draw_texture_rect_region(LANDMARKS, Rect2(foot - Vector2(size.x * 0.5, size.y), size), Rect2(Vector2(LANDMARK.x * index, 0), LANDMARK), tint)


## Planks over the water, with a rope along each side.
func _draw_bridge(spot: Vector2i) -> void:
	var middle := _spot_middle(spot)
	var is_flat := can_walk(spot + Vector2i.LEFT) or can_walk(spot + Vector2i.RIGHT)
	var is_tall := can_walk(spot + Vector2i.UP) or can_walk(spot + Vector2i.DOWN)
	for turn: bool in [true, false]:
		if not (is_tall if turn else is_flat):
			continue
		_face.draw_set_transform(middle, PI * 0.5 if turn else 0.0)
		# Where two bridges meet, the planks only fill the sides that lead somewhere.
		var ways: Array = [Vector2i.UP, Vector2i.DOWN] if turn else [Vector2i.LEFT, Vector2i.RIGHT]
		var from := -TILE * 0.5 - 3.0 if can_walk(spot + ways[0]) else -6.0
		var to := TILE * 0.5 + 3.0 if can_walk(spot + ways[1]) else 6.0
		_face.draw_rect(Rect2(from, -5, to - from, 13), Color(0.02, 0.02, 0.10, 0.35))
		_face.draw_rect(Rect2(from, -6, to - from, 12), Color("3a2338"))
		var x := from
		while x < to - 1.0:
			_face.draw_rect(Rect2(x, -5, 3, 10), Color("a8765a") if int((x - from) / 4.0) % 2 == 0 else Color("8f5f50"))
			x += 4.0
		for side: float in [-6.5, 5.5]:
			_face.draw_rect(Rect2(from, side, to - from, 1), Color("e8cfa0"))
	_face.draw_set_transform(Vector2.ZERO)


## A worn road: a dark edge, then its surface, then a few pebbles.
func _draw_road(spot: Vector2i, layer: int) -> void:
	var middle := _spot_middle(spot)
	var colors: Array = LAND[_tiles[spot].theme]
	var wide: float = [11.0, 7.0, 0.0][layer]
	var color: Color = colors[2] if layer == 0 else colors[3]
	if layer == 2:
		for i in 3:
			var at := Vector2((spot.x * 31 + i * 17) % 20 - 10, (spot.y * 13 + i * 11 + spot.x * 5) % 5 - 2)
			if not can_walk(spot + Vector2i.RIGHT) and not can_walk(spot + Vector2i.LEFT):
				at = Vector2(at.y, at.x)
			_face.draw_rect(Rect2(middle + at, Vector2(2, 1)), colors[3].darkened(0.35))
		return
	_face.draw_circle(middle, wide * 0.5, Color(color, 0.85))
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if can_walk(spot + way):
			# A slight bend, so roads look walked rather than ruled.
			var bend := Vector2(way.y, way.x) * (sin(spot.x * 2.1 + spot.y * 3.7) * 1.2)
			_face.draw_line(middle, middle + Vector2(way) * TILE * 0.25 + bend, color, wide)
			_face.draw_line(middle + Vector2(way) * TILE * 0.25 + bend, middle + Vector2(way) * TILE * 0.52, color, wide)


## Fireflies, embers, snow or stardust over the islands.
func _draw_weather() -> void:
	var land := _tiles.keys().filter(_is_land)
	for i in 70:
		var spot: Vector2i = land[(i * 37) % land.size()]
		var kind: Array = WEATHER[_tiles[spot].theme]
		var part := fposmod(_time * absf(kind[1]) / 44.0 + i * 0.381, 1.0)
		var up := 44.0 * (part if kind[1] > 0.0 else 1.0 - part)
		var at := _spot_middle(spot) + Vector2(sin(_time * 0.9 + i * 1.7) * 9.0 + (i % 5 - 2) * 5.0, 10.0 - up)
		var size := 1.5 if i % 3 else 2.0
		_face.draw_rect(Rect2(at.round(), Vector2(size, size)), Color(kind[0], sin(part * PI) * (0.65 + 0.35 * _beat())))


func _draw_decor(spot: Vector2i) -> void:
	var theme: String = _tiles[spot].theme
	var pages := ["", "2"]
	var pick := (spot.x * 7 + spot.y * 13) % 12
	var path := "res://art/sprites/%s_decor%s.png" % [DECOR[theme], pages[pick / 6]]
	if not _sheets.has(path):
		_sheets[path] = load(path)
	var sheet: Texture2D = _sheets[path]
	var size := SceneryPlants.CELL * 0.36
	var foot := _spot_middle(spot) + Vector2(0, TILE * 0.4)
	var tall := size * (1.0 + 0.07 * _beat())
	_face.draw_texture_rect_region(sheet, Rect2(foot - Vector2(size * 0.5, tall), Vector2(size, tall)), Rect2(pick % 6 * SceneryPlants.CELL, 0, SceneryPlants.CELL, SceneryPlants.CELL))


func _is_open(index: int) -> bool:
	if is_level_map():
		return Game.is_built(_places[index])
	return Progress.is_unlocked(_places[index]) and _places[index].levels.any(Game.is_built)


func _is_done(index: int) -> bool:
	if is_level_map():
		return Game.is_built(_places[index]) and Records.run_of("best", _places[index]) != null
	return Progress.is_beaten(_places[index])


func _draw_place(index: int) -> void:
	var at := _spot_middle(_spots[index])
	if _places[index].get("is_mini_game", false):
		_draw_token(index, at)
		return
	var is_done := _is_done(index)
	var is_open := _is_open(index)
	var focus: Dictionary = FOCUS.get(_places[index].get("focus", ""), {})
	var color: Color = DONE if is_done else Color("8b84a8") if not is_open else focus.get("color", Color("d8b8ff"))
	var here := _spots[index] == _at
	if is_open:
		# A soft light on the ground that swells on the beat, stronger under Kelvin.
		for i in 3:
			_face.draw_set_transform(at + Vector2(0, 5), 0.0, Vector2(1.0, 0.55))
			_face.draw_circle(Vector2.ZERO, 16.0 + i * 5.0 + _beat() * 14.0, Color(color, 0.06 + 0.07 * float(here) + 0.12 * _beat()))
		_face.draw_set_transform(Vector2.ZERO)
	var size := 19.0 + (2.0 * sin(_time * 5.0) if here else 0.0)
	var box := Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size))
	# A stone plinth: its side, its rim, and a sunken face.
	_face.draw_rect(box.grow(2.0).grow_side(SIDE_BOTTOM, 4.0), Color("140c28"))
	_face.draw_rect(Rect2(box.position + Vector2(0, size), Vector2(size, 4)), color.darkened(0.55))
	_face.draw_rect(box, color)
	_face.draw_rect(Rect2(box.position, Vector2(size, 1.5)), color.lightened(0.6))
	_face.draw_rect(box.grow(-2.5), Color("2c1f55") if is_open else Color("3a3454"))
	_face.draw_rect(Rect2(box.position + Vector2(2.5, 2.5), Vector2(size - 5, 2)), Color("180f36"))
	if is_done:
		_draw_flag(at + Vector2(-size * 0.5 + 1.0, -size * 0.5))
	if not focus.is_empty():
		_draw_icon(focus.icon, at - Vector2(5.25, 5.25), 1.5, color)
		var number := str(index + 1)
		var tag := at + Vector2(8, -13)
		_face.draw_rect(Rect2(tag - Vector2(2, 2), Vector2(PixelLetters.width(number, 1.0) + 4, 11)), Color("140c28"))
		PixelLetters.draw(_face, number, tag, 1.0, Color.WHITE)
		return
	var mark := "" if _is_open(index) else "?"
	PixelLetters.draw(_face, mark, at - Vector2(PixelLetters.width(mark, 1.5) * 0.5, 5.0), 1.5, color)
	if mark == "":
		# A tiny half ice, half fire gate marks a world that is open.
		_face.draw_arc(at, 5.0, PI * 0.5, PI * 1.5, 12, KelvinState.COLORS[KelvinState.ICE], 2.0)
		_face.draw_arc(at, 5.0, -PI * 0.5, PI * 0.5, 12, KelvinState.COLORS[KelvinState.FIRE], 2.0)


## Mini-games are not part of the story, so they get a round token with a star and a ribbon that says so.
func _draw_token(index: int, at: Vector2) -> void:
	var is_done := _is_done(index)
	var color := DONE if is_done else MINI_GAME
	var here := _spots[index] == _at
	for i in 3:
		_face.draw_set_transform(at + Vector2(0, 5), 0.0, Vector2(1.0, 0.55))
		_face.draw_circle(Vector2.ZERO, 16.0 + i * 5.0 + _beat() * 14.0, Color(color, 0.07 + 0.08 * float(here) + 0.12 * _beat()))
	_face.draw_set_transform(Vector2.ZERO)
	var size := 11.5 + (1.0 * sin(_time * 5.0) if here else 0.0)
	_face.draw_circle(at + Vector2(0, 3), size + 2.0, Color("140c28"))
	_face.draw_circle(at + Vector2(0, 2.5), size, color.darkened(0.55))
	_face.draw_circle(at, size, color)
	# Notches that turn slowly around the rim, like a coin's edge.
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0 + _time * 0.4)
		_face.draw_line(at + way * (size - 2.6), at + way * (size - 0.4), color.darkened(0.45), 1.5)
	_face.draw_circle(at, size - 3.0, Color("2c1f55"))
	var star := PackedVector2Array()
	for i in 10:
		star.append(at + Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * (size - 4.2) * (1.0 + 0.12 * _beat()) * (1.0 if i % 2 == 0 else 0.45))
	_face.draw_colored_polygon(star, color.lightened(0.35))
	if is_done:
		_draw_flag(at + Vector2(-size, -size * 0.6))
	var wide := PixelLetters.width("MINI-GAME", 1.0) + 10.0
	var ribbon := Rect2(at + Vector2(-wide * 0.5, size + 5.0), Vector2(wide, 12))
	for side: float in [-1.0, 1.0]:
		var edge := ribbon.get_center().x + side * wide * 0.5
		_face.draw_colored_polygon(PackedVector2Array([Vector2(edge - side * 3, ribbon.position.y + 3), Vector2(edge + side * 6, ribbon.position.y + 3),
				Vector2(edge + side * 3, ribbon.position.y + 9), Vector2(edge + side * 6, ribbon.position.y + 15), Vector2(edge - side * 3, ribbon.position.y + 15)]), color.darkened(0.6))
	_face.draw_rect(ribbon.grow(1.0), Color("140c28"))
	_face.draw_rect(ribbon, color.darkened(0.25))
	_face.draw_rect(Rect2(ribbon.position, Vector2(wide, 1)), color.lightened(0.5))
	PixelLetters.draw_centered(_face, "MINI-GAME", ribbon.position + Vector2(wide * 0.5, 2.5), 1.0, Color.WHITE)


## Two pieces of a puzzle, one ice and one fire, floating over a stone. They drift apart and click together on the beat.
func _draw_jigsaw(foot: Vector2, up := 1.0, scaled := 1.0) -> void:
	var grown := smoothstep(0.1, 0.8, up) * scaled
	# A stepped stone to float over.
	for step: Array in [[25.0, 7.0, 0.0], [18.0, 7.0, 6.0]]:
		var box := Rect2(foot + Vector2(-step[0] * scaled, (-step[1] - step[2]) * scaled), Vector2(step[0] * 2.0, step[1]) * scaled)
		_face.draw_rect(box.grow(1.5), Color("140c28"))
		_face.draw_rect(box, Color("8d6f8c"))
		_face.draw_rect(Rect2(box.position, Vector2(box.size.x, 2.0 * scaled)), Color("f0cdbf"))
	var middle := foot + Vector2(0, (-45.0 - 2.0 * sin(_time * 1.6)) * grown)
	var apart := (2.0 + 3.5 * (1.0 - _beat())) * grown
	for i in 4:
		_face.draw_circle(middle, (13.0 + i * 8.0 + 6.0 * _beat()) * grown, Color(KelvinState.COLORS[KelvinState.FLOW], 0.10 + 0.10 * _beat()))
	var size := 21.0 * grown
	_draw_piece(middle - Vector2(apart, 0), size, false, KelvinState.COLORS[KelvinState.ICE])
	_draw_piece(middle + Vector2(apart, 0), size, true, KelvinState.COLORS[KelvinState.FIRE])


## One puzzle piece. The left one has a knob on its inner side, and the right one has the hole for it.
func _draw_piece(seam: Vector2, size: float, is_right: bool, color: Color) -> void:
	if size < 2.0:
		return
	var out := 1.0 if is_right else -1.0
	var points := PackedVector2Array([Vector2(0, -size)])
	# Its top: a hole in the left piece, a knob on the right one.
	points.append(Vector2(out * size * 0.34, -size))
	for i in 9:
		var turn := lerpf(0.72, -0.72, i / 8.0) * PI
		points.append(Vector2(out * size * 0.55 - out * sin(turn) * size * 0.24, -size + (-1.0 if is_right else 1.0) * (size * 0.17 + cos(turn) * size * 0.24)))
	points.append(Vector2(out * size * 0.76, -size))
	points.append_array([Vector2(out * size * 1.1, -size), Vector2(out * size * 1.1, size), Vector2(0, size)])
	points.append(Vector2(0, size * 0.21))
	for i in 9:
		var turn := lerpf(0.72, -0.72, i / 8.0) * PI
		points.append(Vector2(size * 0.17 + cos(turn) * size * 0.27, sin(turn) * size * 0.27))
	points.append(Vector2(0, -size * 0.21))
	var placed := PackedVector2Array()
	for point in points:
		placed.append(seam + point)
	var shade := PackedVector2Array()
	for point in placed:
		shade.append(point + Vector2(0, size * 0.16))
	_face.draw_colored_polygon(shade, color.darkened(0.62))
	placed.append(placed[0])
	shade.append(shade[0])
	_face.draw_polyline(shade, Color("140c28"), 2.0)
	var tints := PackedColorArray()
	for point in placed.slice(0, -1):
		tints.append(color.lightened(0.55).lerp(color.darkened(0.25), clampf((point.y - seam.y) / size * 0.5 + 0.5, 0.0, 1.0)))
	_face.draw_polygon(placed.slice(0, -1), tints)
	_face.draw_polyline(placed, Color("140c28"), 2.0)
	# A glint, and facets like the crystals have.
	var core := seam + Vector2(out * size * 0.72, size * 0.45)
	_face.draw_line(core + Vector2(-size * 0.18, size * 0.3), core + Vector2(size * 0.2, -size * 0.3), Color(1, 1, 1, 0.5 + 0.4 * _beat()), 1.5)
	_face.draw_line(core + Vector2(-size * 0.02, size * 0.32), core + Vector2(size * 0.24, -size * 0.12), Color(1, 1, 1, 0.25), 1.0)


## A signpost on the way out. It glows once everything here is finished.
func _draw_exit() -> void:
	var at := _spot_middle(_exit)
	var is_beaten := Progress.is_beaten(Game.world(Game.place))
	var color := DONE if is_beaten else Color("d8b8ff")
	var strong := 0.10 + 0.10 * _beat() if is_beaten or _exit == _at else 0.05
	for i in 3:
		_face.draw_set_transform(at + Vector2(0, 5), 0.0, Vector2(1.0, 0.55))
		_face.draw_circle(Vector2.ZERO, 16.0 + i * 6.0 + _beat() * 10.0, Color(color, strong))
	_face.draw_set_transform(Vector2.ZERO)
	var foot := at + Vector2(0, 5)
	var board := Rect2(foot + Vector2(-19, -25 - 1.5 * _beat()), Vector2(38, 15))
	_face.draw_rect(Rect2(foot - Vector2(2, 22), Vector2(4, 24)), Color("140c28"))
	_face.draw_rect(Rect2(foot - Vector2(1, 22), Vector2(2, 23)), Color("a8765a"))
	_face.draw_rect(board.grow(1.5), Color("140c28"))
	_face.draw_rect(board, Color("5a3650"))
	_face.draw_rect(board, color, false, 1.0)
	PixelLetters.draw_centered(_face, "EXIT", board.position + Vector2(19, 4), 1.0, Color.WHITE if is_beaten or _exit == _at else color)


## The target range has no picture of its own yet: a big target on an easel.
func _draw_range(foot: Vector2, up := 1.0, scaled := 1.0) -> void:
	var tall := (1.0 + 0.03 * _beat()) * scaled
	var middle := foot - Vector2(0, 40.0 * tall - (1.0 - up) * 44.0)
	for side: float in [-1.0, 1.0]:
		_face.draw_line(middle, foot + Vector2(side * 20.0 * scaled, 0), Color("140c28"), 7.0 * scaled)
		_face.draw_line(middle, foot + Vector2(side * 20.0 * scaled, 0), Color("a8765a"), 4.0 * scaled)
	PieceField.BULLSEYE.draw_face(_face, middle, 23.0 * tall * smoothstep(0.1, 0.8, up), PieceField.BULLSEYE.RED, _beat())


## A little gold flag that waves over a finished level.
func _draw_flag(foot: Vector2) -> void:
	_face.draw_rect(Rect2(foot - Vector2(1, 15), Vector2(2, 16)), Color("140c28"))
	_face.draw_rect(Rect2(foot - Vector2(0.5, 15), Vector2(1, 15)), Color("fff3d0"))
	for i in 5:
		var lift := sin(_time * 5.0 - i * 0.9) * (0.4 + i * 0.25)
		_face.draw_rect(Rect2(foot + Vector2(0.5 + i * 2.0, -15 + lift + i * 0.4), Vector2(2, 7 - i * 0.9)), DONE if i % 2 == 0 else DONE.darkened(0.15))


func _draw_icon(rows: Array, at: Vector2, size: float, color: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				_face.draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)), color)


func _draw_kelvin() -> void:
	var at := _spot_middle(Vector2(_from).lerp(Vector2(_at), _moved)) + Vector2(0, 4 - sin(_moved * PI) * 6.0 - (1.0 * _beat() if _moved >= 1.0 else 0.0))
	var picked := KelvinSprites.frame_for(&"run" if _moved < 1.0 else &"idle", _time * 14.0, _time)
	_face.draw_set_transform(at, 0.0, Vector2(1.4, 0.45))
	_face.draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.35))
	_face.draw_set_transform(at, 0.0, Vector2(_side, 1) * 0.42)
	_face.draw_texture_rect_region(KelvinSprites.SHEETS[_state][picked[0]], Rect2(-KelvinSprites.FOOT, KelvinSprites.CELL), Rect2(Vector2(KelvinSprites.CELL.x * picked[1], 0), KelvinSprites.CELL))
	_face.draw_set_transform(Vector2.ZERO)


func _draw_words(view: Vector2) -> void:
	var middle := view.x * 0.5
	var world := Game.world(Game.place)
	if is_level_map():
		PixelLetters.draw_centered(_face, world.name.to_upper(), Vector2(middle, 10), 2.0, Color.WHITE)
	else:
		PixelLetters.draw_shaded(_face, "WORLD MAP", Vector2(10 + TouchControls.corner(36.0), 8 + TouchControls.corner(11.0)), 1.0, Color.WHITE)
	var index := place_here()
	if _list.visible:
		_draw_card(middle, _places[index], view)
		return
	var bar := view.y - 52.0
	_face.draw_rect(Rect2(0, bar, view.x, 52), Color(0.04, 0.02, 0.10, 0.82))
	if is_arriving():
		var coming: Dictionary = _places[_arriving[0]]
		PixelLetters.draw_centered(_face, ("THE CLOUDS ARE LIFTING" if _here(_coming()[-1]) < MapClouds.BURST else "%s WORLDS HAVE OPENED" % ["", "", "TWO", "THREE", "FOUR"][mini(_coming().size(), 4)]) if _coming().size() > 1 else "%s HAS OPENED" % coming.name.to_upper() if _arrives(_arriving[0]) != "sky" else "SOMETHING IS COMING DOWN" if _arrival < LANDED else coming.name.to_upper(), Vector2(middle, bar + 14), 2.0, Color.WHITE)
	elif _note_left > 0.0:
		PixelLetters.draw_centered(_face, _note, Vector2(middle, bar + 14), 1.5, DONE)
	elif _at == _exit:
		var left := _places.filter(func(info: Dictionary) -> bool: return Game.is_built(info) and not Progress.has_finished(info) and not info.get("is_lab", false)).size()
		PixelLetters.draw_centered(_face, "BACK TO THE WORLD MAP", Vector2(middle, bar + 7), 2.0, Color.WHITE)
		if not world.levels.all(func(info: Dictionary) -> bool: return info.get("is_lab", false)):
			PixelLetters.draw_centered(_face, "%s COMPLETE" % world.name.to_upper() if left == 0 else "%d LEFT TO FINISH HERE" % left, Vector2(middle, bar + 26), 1.0, DONE if left == 0 else KelvinState.BRIGHT[KelvinState.ICE])
	elif index >= 0:
		var here: Dictionary = _places[index]
		PixelLetters.draw_centered(_face, here.name.to_upper(), Vector2(middle, bar + 7), 2.0, Color.WHITE)
		PixelLetters.draw_centered(_face, _summary(here), Vector2(middle, bar + 26), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	if is_level_map():
		_draw_legend(middle)
	PixelLetters.draw_centered(_face, TouchControls.hint("WASD, ARROWS OR CLICK  WALK     SPACE  OPEN     ESC  BACK", "TAP WHERE YOU WANT TO GO"), Vector2(middle, view.y - 13), 1.0, Color("8f86b8"))


## What the symbols on this map mean.
func _draw_legend(middle: float) -> void:
	var shown := FOCUS.keys().filter(func(id: String) -> bool: return _places.any(func(p: Dictionary) -> bool: return p.get("focus", "") == id))
	var wide := 0.0
	for id: String in shown:
		wide += PixelLetters.width(FOCUS[id].name, 1.0) + 30.0
	var x := middle - (wide - 18.0) * 0.5
	for id: String in shown:
		_draw_icon(FOCUS[id].icon, Vector2(x, 29), 1.0, FOCUS[id].color)
		PixelLetters.draw_shaded(_face, FOCUS[id].name, Vector2(x + 11, 29), 1.0, FOCUS[id].color)
		x += PixelLetters.width(FOCUS[id].name, 1.0) + 30.0


func _summary(here: Dictionary) -> String:
	if not is_level_map():
		if not Progress.is_unlocked(here):
			return "HIDDEN IN THE CLOUDS"
		return ("NOT PART OF THE STORY     " if here.get("is_mini_game", false) else "") + here.about.to_upper() + ("" if here.levels.any(Game.is_built) else "     COMING SOON")
	if not Game.is_built(here):
		return "COMING SOON     " + here.about.to_upper()
	var best := Records.run_of("best", here)
	return here.about.to_upper() + ("     YOUR BEST  " + GhostRun.time_text(best.ticks) if best != null else "")


func _draw_card(middle: float, info: Dictionary, view: Vector2) -> void:
	_face.draw_rect(Rect2(Vector2.ZERO, view), Color(0.04, 0.02, 0.10, 0.6))
	var box := Rect2(middle - 190, 70, 380, 222)
	_face.draw_rect(box, Color("1a1236"))
	_face.draw_rect(box, KelvinState.COLORS[KelvinState.FLOW], false, 1.5)
	PixelLetters.draw_centered(_face, info.name.to_upper(), Vector2(middle, 82), 2.5, Color.WHITE)
	var y := 110.0
	for who: String in ["best"] + Records.goals(Records.CREATORS.keys() + Records.bot_on(info)):
		var ticks := Records.ticks_of(who, info)
		var label := "YOU" if who == "best" else Records.name_of(who).to_upper()
		var time := GhostRun.time_text(ticks) if ticks > 0 else "NO TIME YET" if who == "best" else "UNBEATEN"
		var color := Color("8f86b8") if ticks == 0 and who == "best" else Color.WHITE if who == "best" else DONE
		PixelLetters.draw_shaded(_face, label, Vector2(middle - 150, y), 1.5, color)
		PixelLetters.draw_shaded(_face, time, Vector2(middle + 150 - PixelLetters.width(time, 1.5), y), 1.5, color)
		y += 17.0
