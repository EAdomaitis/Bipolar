class_name MapScreen
extends Node2D
## The overworld and each world's own map. Kelvin walks from square to square along the paths.
## Maps are rows of letters in worlds.json: . sea, # land, * land with scenery, + path,
## = bridge, and 1 to 9 then 0 for the places he can go. Each level shows what it is about.

const TILE := 24.0
const TOP := 11.0
const STEP_TIME := 0.11
const SEA := Color("101a3c")
const SEA_LIGHT := Color("2b4a86")
## Land colors by world: top, bright edge, cliff.
const LAND := {
	"luminous_wilds": [Color("2a5a5c"), Color("4f9c8c"), Color("3a2a5c")],
	"ember_sanctum": [Color("5a2c34"), Color("b0583a"), Color("2a141c")],
	"frost_citadel": [Color("7fa8d8"), Color("dff0ff"), Color("3a5a98")],
	"astral_ruins": [Color("8a5c7c"), Color("f0b8c0"), Color("43264e")],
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


func _draw_map() -> void:
	var view := _face.get_viewport_rect().size
	_face.draw_rect(Rect2(Vector2.ZERO, view), Color(SEA, 0.80))
	for i in 46:
		# Little waves, each drifting on its own.
		var x := fposmod(i * 97.0 + _time * (5.0 + i % 4 * 2.0), view.x + 30.0) - 15.0
		var y := fposmod(i * 53.0, view.y)
		_face.draw_rect(Rect2(x, y, 9.0 + i % 3 * 4.0, 1.5), Color(SEA_LIGHT, 0.35 + 0.25 * sin(_time * 1.5 + i)))
	for spot: Vector2i in _tiles:
		if _is_land(spot):
			_draw_land(spot)
	for spot: Vector2i in _tiles:
		_draw_path(spot)
	for spot: Vector2i in _tiles:
		if _tiles[spot].letter == "*":
			_draw_decor(spot)
	for i in _spots.size():
		_draw_place(i)
	_draw_kelvin()
	_draw_words(view)


func _draw_land(spot: Vector2i) -> void:
	var colors: Array = LAND[_tiles[spot].theme]
	var box := Rect2(Vector2(_left, TOP) + Vector2(spot) * TILE, Vector2(TILE, TILE))
	if not _is_land(spot + Vector2i.DOWN):
		_face.draw_rect(Rect2(box.position + Vector2(0, TILE), Vector2(TILE, 9)), colors[2])
		_face.draw_rect(Rect2(box.position + Vector2(0, TILE + 9), Vector2(TILE, 3)), Color(SEA_LIGHT, 0.5 + 0.2 * sin(_time * 2.0 + spot.x)))
		_face.draw_rect(Rect2(box.position + Vector2(5 + spot.x * 7 % 9, TILE), Vector2(3, 6)), Color(0, 0, 0, 0.25))
	_face.draw_rect(box, colors[0])
	for i in 3:
		var speck := Vector2((spot.x * 31 + spot.y * 17 + i * 13) % 20 + 2, (spot.x * 11 + spot.y * 29 + i * 7) % 20 + 2)
		_face.draw_rect(Rect2(box.position + speck, Vector2(3, 1.5)), Color(colors[1], 0.35))
	if not _is_land(spot + Vector2i.UP):
		_face.draw_rect(Rect2(box.position, Vector2(TILE, 2.5)), colors[1])
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		if not _is_land(spot + way):
			_face.draw_rect(Rect2(box.position + Vector2(TILE - 1.5 if way.x > 0 else 0.0, 0), Vector2(1.5, TILE)), Color(colors[1], 0.7))


func _draw_path(spot: Vector2i) -> void:
	if not can_walk(spot):
		return
	var middle := _spot_middle(spot)
	var is_bridge: bool = _tiles[spot].letter == "="
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not can_walk(spot + way):
			continue
		for i in 2:
			var at := middle + Vector2(way) * (3.0 + i * 6.0)
			_face.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color("c9b8f0", 0.9) if is_bridge else Color(1, 0.96, 0.85, 0.75))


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
	_face.draw_texture_rect_region(sheet, Rect2(foot - Vector2(size * 0.5, size), Vector2(size, size)), Rect2(pick % 6 * SceneryPlants.CELL, 0, SceneryPlants.CELL, SceneryPlants.CELL))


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
	var focus: Dictionary = FOCUS.get(_places[index].get("focus", ""), {})
	var color: Color = DONE if is_done else Color("8b84a8") if not _is_open(index) else focus.get("color", Color.WHITE)
	var here := _spots[index] == _at
	var size := 19.0 + (2.0 * sin(_time * 5.0) if here else 0.0)
	var box := Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size))
	_face.draw_rect(box.grow(2.0), Color("140c28"))
	_face.draw_rect(box, color)
	_face.draw_rect(box.grow(-2.5), Color("2c1f55") if _is_open(index) else Color("3a3454"))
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


func _draw_icon(rows: Array, at: Vector2, size: float, color: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				_face.draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)), color)


func _draw_kelvin() -> void:
	var at := _spot_middle(Vector2(_from).lerp(Vector2(_at), _moved)) + Vector2(0, 4 - sin(_moved * PI) * 6.0)
	var picked := KelvinSprites.frame_for(&"run" if _moved < 1.0 else &"idle", _time * 14.0, _time)
	_face.draw_set_transform(at, 0.0, Vector2(1.4, 0.45))
	_face.draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.35))
	_face.draw_set_transform(at, 0.0, Vector2(_side, 1) * 0.42)
	_face.draw_texture_rect_region(KelvinSprites.SHEETS[_state][picked[0]], Rect2(-KelvinSprites.FOOT, KelvinSprites.CELL), Rect2(Vector2(KelvinSprites.CELL.x * picked[1], 0), KelvinSprites.CELL))
	_face.draw_set_transform(Vector2.ZERO)


func _draw_words(view: Vector2) -> void:
	var middle := view.x * 0.5
	var world := Game.world(Game.place)
	PixelLetters.draw_centered(_face, world.name.to_upper() if is_level_map() else "WORLD MAP", Vector2(middle, 10), 2.0, Color.WHITE)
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
