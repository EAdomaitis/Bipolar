class_name MapScreen
extends Node2D
## The overworld and each world's own map. Kelvin walks from square to square along the paths.
## Maps are rows of letters in worlds.json: . sea, # land, * land with scenery, + path,
## = bridge, & land with the world's landmark, and 1 to 9 then 0 for the places he can go. Each level shows what it is about.

const TILE := 24.0
const TOP := 11.0
const STEP_TIME := 0.11
## Colors by world: grass, its lit edge, cliff, road, deep sea, shallows.
const LAND := {
	"luminous_wilds": [Color("23605a"), Color("6fd6a4"), Color("3d2a63"), Color("d9b98a"), Color("0d1440"), Color("1f7f96")],
	"ember_sanctum": [Color("6a3036"), Color("ff9a55"), Color("32161f"), Color("e0a070"), Color("1c0f2c"), Color("7c3550")],
	"frost_citadel": [Color("8fb8e8"), Color("ffffff"), Color("3d66ad"), Color("5f7fc0"), Color("081440"), Color("2f86c8")],
	"astral_ruins": [Color("9a6488"), Color("ffd9b8"), Color("4a2a5c"), Color("ffe3b0"), Color("170f3a"), Color("6a4aa0")],
}
const LANDMARKS := preload("res://art/sprites/map_landmarks.png")
const LANDMARK := Vector2(224, 208)
## Which landmark each place uses. A world's own map shows it too.
const LANDMARK_OF := {"tutorial": 0, "wilds": 1, "ember": 2, "frost": 3, "astral": 4, "arena": 5}
## What drifts over each kind of land: color, and how fast it rises (or falls, below 0).
const WEATHER := {
	"luminous_wilds": [Color("b8ffd8"), 5.0], "ember_sanctum": [Color("ffae5a"), 16.0],
	"frost_citadel": [Color("ffffff"), -13.0], "astral_ruins": [Color("ffe9a8"), 7.0],
}
const DECOR := {"luminous_wilds": "wilds", "ember_sanctum": "ember", "frost_citadel": "frost", "astral_ruins": "astral"}
const DONE := Color("ffd27a")
## What a level is about: its symbol in rows of pixels, its color and its name.
const FOCUS := {
	"platforming": {"icon": ["...#...", "..###..", ".#####.", "...#...", ".#.#.#.", "..###..", "...#..."], "color": Color("7fe6b0"), "name": "PLATFORMING"},
	"combat": {"icon": ["#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", "##...##", "##...##"], "color": Color("ff8a70"), "name": "COMBAT"},
	"puzzle": {"icon": [".###...", "#...#..", "#...#..", ".###...", "..#....", "..###..", "..##..."], "color": Color("7fd4ff"), "name": "PUZZLE"},
	"boss": {"icon": ["#.....#", "##...##", ".#####.", ".#.#.#.", ".#####.", "..###..", "..#.#.."], "color": Color("ff6fd8"), "name": "BOSS"},
}

var _stage := MenuStage.new()
var _face := Node2D.new()
var _sea := ColorRect.new()
var _puff := GradientTexture2D.new()
var _sea_look := ShaderMaterial.new()
var _list := MenuList.new()
var _rows: Array = []
## The places on this map: worlds, or a world's levels.
var _places: Array = []
var _spots: Array[Vector2i] = []
var _tiles := {}
var _sheets := {}
var _at := Vector2i.ZERO
var _from := Vector2i.ZERO
var _moved := 1.0
var _side := 1
var _time := 0.0
var _left := 0.0
var _state := KelvinState.FLOW
var _rival := ""
var _note := ""
var _note_left := 0.0
static var _last_spot := {}


func _ready() -> void:
	var world := Game.world(Game.place)
	add_child(_stage)
	_stage.setup(world.get("theme", "astral_ruins"))
	_rows = world.map if world.has("map") else Game.catalog().map
	_places = world.levels if world.has("map") else Game.catalog().worlds
	_left = (get_viewport_rect().size.x - TILE * _rows[0].length()) * 0.5
	_read_map(world.get("theme", ""))
	_at = _last_spot.get(Game.place, _spots[0])
	_from = _at
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.5, Color(1, 1, 1, 0.55))
	_puff.gradient = fade
	_puff.fill = GradientTexture2D.FILL_RADIAL
	_puff.fill_from = Vector2(0.5, 0.5)
	_puff.fill_to = Vector2(1.0, 0.5)
	add_child(_sea)
	_paint_sea()
	add_child(_face)
	_face.draw.connect(_draw_map)
	_list.wide = 300.0
	_list.visible = false
	_list.backed.connect(func() -> void: _list.visible = false)
	add_child(_list)


func _read_map(theme: String) -> void:
	_spots.resize(_places.size())
	for y in _rows.size():
		for x in _rows[y].length():
			var letter: String = _rows[y][x]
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
	var land := Image.create(grid.x, grid.y, false, Image.FORMAT_L8)
	var paints: Array[Image] = []
	for i in 3:
		paints.append(Image.create(grid.x, grid.y, false, Image.FORMAT_RGB8))
	for spot: Vector2i in _tiles:
		land.set_pixelv(spot, Color.WHITE if _is_land(spot) else Color.BLACK)
		for i in 3:
			paints[i].set_pixelv(spot, LAND[_tiles[spot].theme][i])
	_sea_look.shader = preload("res://scripts/effects/map.gdshader")
	_sea_look.set_shader_parameter("land", ImageTexture.create_from_image(land))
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


## The index of the place he is standing on, or -1.
func place_here() -> int:
	return _spots.find(_at)


func can_walk(spot: Vector2i) -> bool:
	return _tiles.has(spot) and (_tiles[spot].letter in ["+", "="] or spot in _spots)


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
	if not _list.visible and _moved >= 1.0:
		var way := Vector2i(int(signf(Input.get_axis("move_left", "move_right"))), int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("aim_up")))
		if way.x != 0 and can_walk(_at + Vector2i(way.x, 0)):
			walk(Vector2i(way.x, 0))
		elif way.y != 0:
			walk(Vector2i(0, way.y))
	_sea.size = get_viewport_rect().size
	_sea_look.set_shader_parameter("size", _sea.size)
	_sea_look.set_shader_parameter("beat", _beat())
	_face.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _list.visible:
		return
	if event.is_action_pressed("ui_accept"):
		choose()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if is_level_map():
			Game.open_map(get_tree())
		else:
			Game.open_title(get_tree())


func choose() -> void:
	var index := place_here()
	if index < 0:
		return
	var here: Dictionary = _places[index]
	if is_level_map() and Game.is_built(here):
		if here.get("is_lab", false):
			Game.play(get_tree(), here)
		else:
			_show_card(here)
	elif here.has("map"):
		Game.open_map(get_tree(), here.id)
	elif here.has("levels") and here.levels.size() == 1:
		Game.play(get_tree(), here.levels[0])
	else:
		_note = "%s IS STILL BEING BUILT" % here.name.to_upper()
		_note_left = 2.0


func _show_card(info: Dictionary) -> void:
	var rivals := Records.rivals(info)
	_rival = rivals[-1] if rivals.size() > 0 else ""
	var items: Array[Dictionary] = [{"label": "Play", "act": func() -> void: Game.play(get_tree(), info, _rival)}]
	if not rivals.is_empty():
		items.append({"label": "Race", "value": func() -> String: return Records.name_of(_rival),
			"adjust": func(by: int) -> void:
				var choices: Array[String] = [""] + rivals
				_rival = choices[posmod(choices.find(_rival) + by, choices.size())]})
		for who in rivals:
			items.append({"label": "Watch " + Records.name_of(who), "act": func() -> void: Game.play(get_tree(), info, who, true)})
	items.append({"label": "Back", "act": func() -> void: _list.visible = false})
	_list.position = Vector2(get_viewport_rect().size.x * 0.5, 176)
	_list.show_items(items, 0, 0.1)


func _spot_middle(spot: Vector2) -> Vector2:
	return Vector2(_left, TOP) + (spot + Vector2(0.5, 0.5)) * TILE


func _is_land(spot: Vector2i) -> bool:
	return _tiles.has(spot) and _tiles[spot].letter not in [".", "="]


func _beat() -> float:
	return _stage.music.flow.pulse_at(_stage.music.flow.center.x)


func _draw_map() -> void:
	var view := _face.get_viewport_rect().size
	for spot: Vector2i in _tiles:
		if can_walk(spot) and _tiles[spot].letter == "=":
			_draw_bridge(spot)
	for layer in 3:
		for spot: Vector2i in _tiles:
			if can_walk(spot) and _tiles[spot].letter != "=":
				_draw_road(spot, layer)
	# Far things first, so near ones stand in front.
	for y in _rows.size():
		for x in _rows[y].length():
			var spot := Vector2i(x, y)
			if _tiles[spot].letter == "*":
				_draw_decor(spot)
			elif _tiles[spot].letter == "&":
				_draw_landmark(LANDMARK_OF.get(Game.place, 0), _spot_middle(spot) + Vector2(0, 10), Color.WHITE)
		if not is_level_map():
			for i in _spots.size():
				if _spots[i].y == y:
					var is_open := _is_open(i)
					_draw_landmark(LANDMARK_OF.get(_places[i].id, 0), _spot_middle(_spots[i]) - Vector2(0, 5), Color.WHITE if is_open else Color(0.50, 0.48, 0.70))
	for i in _spots.size():
		_draw_place(i)
	_draw_weather()
	_draw_kelvin()
	for i in _spots.size():
		if not is_level_map() and not _is_open(i):
			_draw_mist(i)
	_draw_words(view)


## The world's landmark, standing with its ground on `foot`.
func _draw_landmark(index: int, foot: Vector2, tint: Color) -> void:
	var size := LANDMARK * 0.5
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


## Slow mist over a world that is not open yet.
func _draw_mist(index: int) -> void:
	var middle := _spot_middle(_spots[index]) - Vector2(0, 26)
	for i in 16:
		var turn := i * 2.4 + _time * 0.10 * (1.0 if i % 2 else -1.0)
		var at := middle + Vector2(cos(turn) * (16.0 + i * 4.0), sin(turn * 1.3) * 16.0 + (i % 4) * 9.0)
		var size := Vector2(1.5, 0.85) * (22.0 + (i * 7) % 13 + sin(_time * 0.7 + i) * 2.0)
		_face.draw_texture_rect(_puff, Rect2(at - size + Vector2(0, 5), size * 2.0), false, Color(0.30, 0.26, 0.55, 0.45))
		_face.draw_texture_rect(_puff, Rect2(at - size, size * 2.0), false, Color(0.86, 0.84, 1.0, 0.50))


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
	return Game.is_built(_places[index]) if is_level_map() else not _places[index].levels.is_empty()


func _is_done(index: int) -> bool:
	if is_level_map():
		return Game.is_built(_places[index]) and Records.run_of("best", _places[index]) != null
	var levels: Array = _places[index].levels.filter(Game.is_built)
	return not levels.is_empty() and levels.all(func(info: Dictionary) -> bool: return Records.run_of("best", info) != null)


func _draw_place(index: int) -> void:
	var at := _spot_middle(_spots[index])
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
		PixelLetters.draw_shaded(_face, "WORLD MAP", Vector2(12, 10), 2.0, Color.WHITE)
	var index := place_here()
	if _list.visible:
		_draw_card(middle, _places[index], view)
		return
	var bar := view.y - 52.0
	_face.draw_rect(Rect2(0, bar, view.x, 52), Color(0.04, 0.02, 0.10, 0.82))
	if _note_left > 0.0:
		PixelLetters.draw_centered(_face, _note, Vector2(middle, bar + 14), 1.5, DONE)
	elif index >= 0:
		var here: Dictionary = _places[index]
		PixelLetters.draw_centered(_face, here.name.to_upper(), Vector2(middle, bar + 7), 2.0, Color.WHITE)
		PixelLetters.draw_centered(_face, _summary(here), Vector2(middle, bar + 26), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	if is_level_map():
		_draw_legend(middle)
	PixelLetters.draw_centered(_face, "ARROWS  WALK     ENTER OR Z  OPEN     ESC  BACK", Vector2(middle, view.y - 13), 1.0, Color("8f86b8"))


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
		return here.about.to_upper()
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
	for who: String in ["best"] + Records.CREATORS.keys():
		var run := Records.run_of(who, info)
		var label := Records.name_of(who).to_upper()
		var time := GhostRun.time_text(run.ticks) if run != null else "NO TIME YET"
		var color := Color("8f86b8") if run == null else DONE if who == "best" else KelvinState.BRIGHT[KelvinState.ICE]
		PixelLetters.draw_shaded(_face, label, Vector2(middle - 150, y), 1.5, color)
		PixelLetters.draw_shaded(_face, time, Vector2(middle + 150 - PixelLetters.width(time, 1.5), y), 1.5, color)
		y += 17.0
