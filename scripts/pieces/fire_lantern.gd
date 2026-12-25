extends Piece
## {"at": middle, "every": seconds to light again}. A fire in an iron bowl. Touching it heats Kelvin one step. With "full" it heats him
## all the way to Fire State. It never overheats him.

const REACH := 24.0
const FLAMES_PER_SECOND := 95.0
const SPARKS_PER_SECOND := 9.0
## Seconds the fire takes to grow back to full size.
const GROW := 0.7
## Closer to the ground than this it stands on a pole. Higher up it hangs from a chain.
const TALLEST_POLE := 70.0
const IRON := Color("2b2340")
const IRON_LIGHT := Color("6d5f8e")
const FLARE_TIME := 0.45

var _at := Vector2.ZERO
var _rest := 0.0
var _fire := Flames.new()
var _owed := 0.0
var _sparks: Array[Dictionary] = []
var _spark_owed := 0.0
var _size := 1.0
var _flare := 0.0
## Where its pole or chain ends.
var _end := Vector2.ZERO
var _is_hanging := false


func build() -> void:
	_at = point("at")
	add_child(_fire)
	var floor_y := INF
	var roof_y := room.level.bounds.position.y - 60.0
	for box in room.level.solids + room.level.platforms:
		if _at.x < box.position.x or _at.x > box.end.x:
			continue
		if box.position.y > _at.y:
			floor_y = minf(floor_y, box.position.y)
		elif box.end.y < _at.y:
			roof_y = maxf(roof_y, box.end.y)
	_is_hanging = floor_y - _at.y > TALLEST_POLE
	_end = Vector2(_at.x, roof_y if _is_hanging else floor_y)


func start_over() -> void:
	_rest = 0.0
	_size = 1.0
	_sparks.clear()


func is_lit() -> bool:
	return _rest <= 0.0


## Any of its bowls will do.
func _is_touched() -> bool:
	return _bowls().any(func(bowl: Vector2) -> bool: return player.chest().distance_to(bowl) < REACH + 8.0)


func step(delta: float) -> void:
	_rest -= delta
	if is_lit() and player.temperature.state() != KelvinState.FIRE and _is_touched():
		_rest = number("every", 8.0)
		player.temperature.absorb(KelvinState.FIRE)
		if data.get("full", false) == true and player.temperature.state() != KelvinState.FIRE:
			player.temperature.absorb(KelvinState.FIRE)
		field.lit.emit(_at)
		# The fire leaps across to him, so it is clear what lit him.
		_flare = FLARE_TIME
		_size = 0.0
		for bowl in _bowls():
			for i in 60 / _bowls().size():
				var spot: Vector2 = bowl.lerp(player.chest(), randf())
				_fire.add(spot, player.velocity * 0.7 + Vector2.from_angle(TAU * randf()) * 90.0, randf_range(0.3, 0.6), randf_range(20.0, 42.0))


func _process(delta: float) -> void:
	super(delta)
	_flare = move_toward(_flare, 0.0, delta)
	for spark in _sparks:
		spark.age += delta
		spark.at += spark.velocity * delta + Vector2(sin(time * 11.0 + spark.turn) * 30.0 * delta, 0)
	_sparks = _sparks.filter(func(one: Dictionary) -> bool: return one.age < one.life)
	if not is_lit():
		return
	_size = move_toward(_size, 1.0, delta / GROW)
	var bowls := _bowls()
	_owed += FLAMES_PER_SECOND * delta
	while _owed >= 1.0:
		_owed -= 1.0
		var bowl: Vector2 = bowls.pick_random()
		var big := (0.62 if _is_hanging and bowl != _at else 1.0) * (0.35 + 0.65 * _size)
		# Wide and slow at the bottom, thin and quick at the top.
		var out := randf_range(-1.0, 1.0)
		_fire.add(bowl + Vector2(out * 12.0 * big, randf_range(-2.0, 6.0)), Vector2(-out * 26.0, randf_range(-150.0, -60.0) * (1.2 - absf(out))) * big,
				randf_range(0.35, 0.75), randf_range(24.0, 44.0) * big, 150.0)
	_spark_owed += SPARKS_PER_SECOND * delta
	while _spark_owed >= 1.0:
		_spark_owed -= 1.0
		var from: Vector2 = bowls.pick_random()
		_sparks.append({"at": from + Vector2(randf_range(-10, 10), -16), "velocity": Vector2(randf_range(-16, 16), randf_range(-95, -50)), "age": 0.0, "life": randf_range(0.6, 1.3), "turn": randf() * TAU})


## Where it burns: one bowl, or a ring of them on a chandelier.
func _bowls() -> Array[Vector2]:
	if not _is_hanging:
		return [_at]
	return [_at, _at + Vector2(-34, -4), _at + Vector2(34, -4), _at + Vector2(-19, 5), _at + Vector2(19, 5)]


func _draw() -> void:
	var beat := 1.0 + 0.09 * sin(time * 9.0) + 0.05 * sin(time * 23.0)
	var lit := _size if is_lit() else 0.0
	if lit > 0.0:
		for i in 5:
			draw_circle(_at + Vector2(0, -12), (92.0 - i * 17.0) * beat * (0.4 + 0.6 * lit) * (1.25 if _is_hanging else 1.0), Color(1.0, 0.5 + 0.08 * i, 0.15, 0.055 * lit))
	if _is_hanging:
		_draw_chandelier()
	else:
		draw_line(_at + Vector2(0, 18), _end, IRON, 7.0)
		draw_line(_at + Vector2(-1.5, 18), _end + Vector2(-1.5, 0), IRON_LIGHT, 1.5)
		draw_colored_polygon(PackedVector2Array([_end + Vector2(-13, 0), _end + Vector2(-6, -6), _end + Vector2(6, -6), _end + Vector2(13, 0)]), IRON)
		_draw_bowl(_at, 1.0)
	for spark in _sparks:
		var left: float = 1.0 - spark.age / spark.life
		draw_rect(Rect2(spark.at, Vector2.ONE * (1.0 + 1.5 * left)), Color(1.0, 0.55 + 0.4 * left, 0.2, left))
	if not is_lit():
		# A ring that fills until it burns again.
		draw_arc(_at + Vector2(0, -8), 13.0, -PI * 0.5, -PI * 0.5 + TAU * _waited(), 32, Color(1.0, 0.7, 0.3, 0.8), 2.5)
	if _flare > 0.0:
		var part := 1.0 - _flare / FLARE_TIME
		draw_arc(_at, 14.0 + 90.0 * sqrt(part), 0.0, TAU, 48, Color(1.0, 0.8, 0.4, 1.0 - part), 6.0 * (1.0 - part) + 0.5)


func _waited() -> float:
	return clampf(1.0 - _rest / number("every", 8.0), 0.0, 1.0)


## An iron bowl. Its rim glows while it burns, and only embers are left once the fire is taken.
func _draw_bowl(at: Vector2, size: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-19, 6) * size, at + Vector2(19, 6) * size, at + Vector2(12, 19) * size, at + Vector2(-12, 19) * size]), IRON)
	draw_line(at + Vector2(-12, 16) * size, at + Vector2(12, 16) * size, IRON_LIGHT, 1.0)
	var heat := 1.0 if is_lit() else 0.15 + 0.5 * _waited()
	draw_line(at + Vector2(-20, 6) * size, at + Vector2(20, 6) * size, IRON.lerp(Color(1.0, 0.62, 0.2), heat), 3.5 * size)
	if not is_lit():
		for i in 3:
			draw_circle(at + Vector2(i * 8 - 8, 4) * size, 2.2 * size, Color(1.0, 0.4, 0.15, 0.5 + 0.3 * sin(time * 5.0 + i * 2.0)))


## Bowls on an iron ring, on a chain from the ceiling.
func _draw_chandelier() -> void:
	var top := _at + Vector2(0, -44)
	var y := _end.y
	var i := 0
	while y < top.y:
		draw_line(Vector2(_at.x, y), Vector2(_at.x, minf(y + 6.0, top.y)), IRON_LIGHT if i % 2 == 0 else IRON, 5.0 if i % 2 == 0 else 3.0)
		y += 6.0
		i += 1
	for side: float in [-1.0, -0.5, 0.5, 1.0]:
		draw_line(top, _at + Vector2(36.0 * side, 14), IRON_LIGHT.darkened(0.3), 2.0)
	draw_circle(top, 4.0, IRON_LIGHT)
	var ring := PackedVector2Array()
	for k in 33:
		ring.append(_at + Vector2(0, 17) + Vector2.from_angle(TAU * k / 32.0) * Vector2(38, 8))
	draw_polyline(ring, IRON, 6.0)
	draw_polyline(ring, IRON_LIGHT, 1.5)
	for bowl in _bowls():
		_draw_bowl(bowl, 0.55 if bowl != _at else 0.8)
