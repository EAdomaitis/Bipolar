extends Piece
## {"at": middle, "link", "stays": seconds, or 0 for good, "needs": "ice", "fire" or "flow" for only that kind of shot}.
## A star that any shot turns on. Everything with the same link hears it.

const HALF := 13.0

var _at := Vector2.ZERO
var is_on := false
var _left := 0.0
var _pop := 0.0


func build() -> void:
	_at = point("at")


func start_over() -> void:
	is_on = false
	_left = 0.0


func step(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 3.0)
	if is_on and number("stays", 0.0) > 0.0:
		_left -= delta
		if _left <= 0.0:
			is_on = false
			field.trigger(link)
	for shot in shots_in(Rect2(_at, Vector2.ZERO).grow(HALF + 6.0)):
		if data.get("needs", "") != "" and String(shot.element) != data.needs:
			continue
		var was_on := is_on
		is_on = true
		_left = number("stays", 0.0)
		if shot.kind == CombatField.Kind.PELLET:
			shot.is_over = true
		if not was_on:
			_pop = 1.0
			field.switched.emit(_at)
			field.trigger(link)
		return


func color() -> Color:
	return KelvinState.COLORS.get(StringName(data.get("needs", "")), Color("ffd27a"))


func _draw() -> void:
	var shade := color()
	var size := HALF * (1.0 + _pop * 0.5)
	draw_circle(_at, size * 1.9, Color(shade, 0.10 + (0.2 if is_on else 0.05 * sin(time * 3.0))))
	draw_circle(_at, size, Color("17122b"))
	draw_arc(_at, size, 0, TAU, 28, shade, 2.0)
	for i in 4:
		var way := Vector2.from_angle(TAU * i / 4.0 + (time * 2.0 if is_on else 0.0))
		var out := way.orthogonal() * 3.2
		draw_colored_polygon(PackedVector2Array([_at + way * size * 0.85, _at + out, _at - out]), Color.WHITE if is_on else Color(shade, 0.65))
	if is_on and number("stays", 0.0) > 0.0:
		draw_arc(_at, size + 5.0, -PI * 0.5, -PI * 0.5 + TAU * _left / number("stays", 1.0), 32, Color.WHITE, 2.0)
