extends Piece
## {"at": middle, "every": seconds to light again}. A fire in an iron bowl. Touching it heats Kelvin one step. With "full" it heats him
## all the way to Fire State. It never overheats him.

const REACH := 24.0
const FLAMES_PER_SECOND := 42.0
## Closer to the ground than this it stands on a pole. Higher up it hangs from a chain.
const TALLEST_POLE := 70.0
const IRON := Color("2b2340")
const IRON_LIGHT := Color("6d5f8e")
const FLARE_TIME := 0.45

var _at := Vector2.ZERO
var _rest := 0.0
var _fire := Flames.new()
var _owed := 0.0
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


func is_lit() -> bool:
	return _rest <= 0.0


func step(delta: float) -> void:
	_rest -= delta
	if is_lit() and player.temperature.state() != KelvinState.FIRE and player.chest().distance_to(_at) < REACH + 8.0:
		_rest = number("every", 8.0)
		player.temperature.absorb(KelvinState.FIRE)
		if data.get("full", false) == true and player.temperature.state() != KelvinState.FIRE:
			player.temperature.absorb(KelvinState.FIRE)
		field.lit.emit(_at)
		# The fire leaps across to him, so it is clear what lit him.
		_flare = FLARE_TIME
		for i in 26:
			var spot := _at.lerp(player.chest(), i / 25.0)
			_fire.add(spot, player.velocity * 0.5 + Vector2.from_angle(TAU * randf()) * 70.0, randf_range(0.25, 0.5), randf_range(16.0, 32.0))


func _process(delta: float) -> void:
	super(delta)
	_flare = move_toward(_flare, 0.0, delta)
	if not is_lit():
		return
	_owed += FLAMES_PER_SECOND * delta
	while _owed >= 1.0:
		_owed -= 1.0
		_fire.add(_at + Vector2(randf_range(-9.0, 9.0), randf_range(0.0, 8.0)), Vector2(randf_range(-10.0, 10.0), randf_range(-70.0, -30.0)), randf_range(0.35, 0.65), randf_range(14.0, 27.0))


func _draw() -> void:
	var beat := 1.0 + 0.09 * sin(time * 9.0) + 0.05 * sin(time * 23.0)
	if is_lit():
		for i in 4:
			draw_circle(_at + Vector2(0, -4), (58.0 - i * 13.0) * beat, Color(1.0, 0.55 + 0.08 * i, 0.15, 0.07))
	if _is_hanging:
		var y := _end.y
		while y < _at.y - 8.0:
			draw_line(Vector2(_at.x, y), Vector2(_at.x, minf(y + 5.0, _at.y - 8.0)), IRON_LIGHT if int(y / 7.0) % 2 == 0 else IRON, 2.5)
			y += 7.0
		for side: int in [-1, 1]:
			draw_line(Vector2(_at.x, _at.y - 26.0), _at + Vector2(side * 15.0, 9.0), IRON, 2.5)
	else:
		draw_line(_at + Vector2(0, 16), _end, IRON, 6.0)
		draw_line(_at + Vector2(-1, 16), _end + Vector2(-1, 0), IRON_LIGHT, 1.5)
		draw_colored_polygon(PackedVector2Array([_end + Vector2(-10, 0), _end + Vector2(-5, -5), _end + Vector2(5, -5), _end + Vector2(10, 0)]), IRON)
	# The bowl, with a rim that glows while it burns.
	var bowl := PackedVector2Array([_at + Vector2(-16, 7), _at + Vector2(16, 7), _at + Vector2(10, 17), _at + Vector2(-10, 17)])
	draw_colored_polygon(bowl, IRON)
	draw_line(_at + Vector2(-10, 15), _at + Vector2(10, 15), IRON_LIGHT, 1.0)
	var heat := 1.0 if is_lit() else 0.25 + 0.6 * (1.0 - _rest / number("every", 8.0))
	draw_line(_at + Vector2(-17, 7), _at + Vector2(17, 7), IRON.lerp(Color(1.0, 0.62, 0.2), heat), 3.0)
	if not is_lit():
		# Embers, and a ring that fills until it burns again.
		for i in 3:
			draw_circle(_at + Vector2(i * 7 - 7, 5), 2.0, Color(1.0, 0.4, 0.15, 0.5 + 0.3 * sin(time * 5.0 + i * 2.0)))
		draw_arc(_at + Vector2(0, -6), 15.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _rest / number("every", 8.0)), 32, Color(1.0, 0.7, 0.3, 0.7), 2.0)
	if _flare > 0.0:
		var part := 1.0 - _flare / FLARE_TIME
		draw_arc(_at, 14.0 + 70.0 * sqrt(part), 0.0, TAU, 48, Color(1.0, 0.8, 0.4, 1.0 - part), 5.0 * (1.0 - part) + 0.5)
