class_name ClimateField
extends Node2D
## Hot and cold rooms. They pull Kelvin's temperature one step at a time, and dashing pushes back.
## A hot room glows from below, throws embers and makes the air shimmer. A cold one is a blizzard
## that frosts the edges of the picture. ScenePolish draws the shimmer and the frost.

const FADE := 90.0
const HOT := Color(1.0, 0.32, 0.08)
const COLD := Color(0.62, 0.84, 1.0)
const EMBERS_PER_SECOND := 44.0
const FLAKES_PER_SECOND := 60.0
## Seconds for the look to come and go as Kelvin walks in and out.
const CHANGE_TIME := 0.9

## How strongly it shows right now, 0 to 1.
var heat := 0.0
var cold := 0.0
var _zones: Array[Dictionary] = []
var _own := 0
var _player: Player
var _fire := Flames.new()
var _snow := Snowflakes.new()
var _owed := 0.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func build(level: LevelData, player: Player) -> void:
	_zones = level.climates.duplicate()
	_own = _zones.size()
	player.respawned.connect(func() -> void: _zones.resize(_own))
	_player = player
	_rng.seed = 8
	add_child(_fire)
	add_child(_snow)


## Weather that a boss brings. It is gone when Kelvin starts again.
func add_zone(area: Rect2, kind: String, every: float) -> void:
	_zones.append({"area": area, "kind": kind, "every": every})


## The zone at a point, or an empty dictionary.
func zone_at(point: Vector2) -> Dictionary:
	for zone in _zones:
		if zone.area.has_point(point):
			return zone
	return {}


func _physics_process(delta: float) -> void:
	if _player == null or _player.is_out:
		return
	var step := delta * (ReboundField.AIM_SPEED if _player.is_aiming_rebound else 1.0)
	var zone := zone_at(_player.chest())
	if zone.is_empty():
		_player.temperature.settle_drift(step)
	else:
		_player.temperature.drift(1 if zone.kind == "hot" else -1, step, zone.every)


func _view() -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO, size)


func _process(delta: float) -> void:
	if _zones.is_empty():
		return
	_time += delta
	var here: String = zone_at(_player.chest()).get("kind", "")
	heat = move_toward(heat, float(here == "hot"), delta / CHANGE_TIME)
	cold = move_toward(cold, float(here == "cold"), delta / CHANGE_TIME)
	var view := _view()
	for zone in _zones:
		var seen: Rect2 = zone.area.intersection(view)
		if seen.size.x <= 0.0 or seen.size.y <= 0.0:
			continue
		var is_hot: bool = zone.kind == "hot"
		_owed += delta * (EMBERS_PER_SECOND if is_hot else FLAKES_PER_SECOND) * seen.size.x / view.size.x
		while _owed >= 1.0:
			_owed -= 1.0
			if is_hot:
				var at := Vector2(_rng.randf_range(seen.position.x, seen.end.x), _rng.randf_range(seen.get_center().y, seen.end.y))
				_fire.add(at, Vector2(_rng.randf_range(-40, 40), -50), _rng.randf_range(0.8, 1.8), _rng.randf_range(4.0, 9.0), 90.0)
			else:
				var at := Vector2(_rng.randf_range(seen.position.x, seen.end.x + 120.0), _rng.randf_range(seen.position.y - 30.0, seen.end.y - 60.0))
				_snow.add(at, Vector2(_rng.randf_range(-330, -170), _rng.randf_range(40, 110)), _rng.randf_range(0.8, 1.6), _rng.randf_range(5.0, 12.0), 0.1, 10.0)
	queue_redraw()


func _draw() -> void:
	var view := _view()
	for zone in _zones:
		var area: Rect2 = zone.area.intersection(view.grow(FADE))
		if area.size.x <= 0.0 or area.size.y <= 0.0:
			continue
		var is_hot: bool = zone.kind == "hot"
		var color := HOT if is_hot else COLD
		var pulse := 1.0 + 0.12 * sin(_time * 1.7)
		var top := 0.05 if is_hot else 0.20
		var low := (0.20 if is_hot else 0.10) * pulse
		# Soft at both sides, so walking in feels gradual.
		var xs := [area.position.x, minf(maxf(zone.area.position.x + FADE, area.position.x), area.end.x), maxf(minf(zone.area.end.x - FADE, area.end.x), area.position.x), area.end.x]
		var inside := [clampf((area.position.x - zone.area.position.x) / FADE, 0, 1), 1.0, 1.0, clampf((zone.area.end.x - area.end.x) / FADE, 0, 1)]
		for i in 3:
			if xs[i + 1] - xs[i] < 0.5:
				continue
			draw_polygon(PackedVector2Array([Vector2(xs[i], area.position.y), Vector2(xs[i + 1], area.position.y), Vector2(xs[i + 1], area.end.y), Vector2(xs[i], area.end.y)]),
					PackedColorArray([Color(color, top * inside[i]), Color(color, top * inside[i + 1]), Color(color, low * inside[i + 1]), Color(color, low * inside[i])]))
