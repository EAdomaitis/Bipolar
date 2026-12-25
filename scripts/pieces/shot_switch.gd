extends Piece
## {"at": middle, "link", "stays": seconds, or 0 for good, "needs": "ice", "fire" or "flow" for only that kind of shot}.
## A crystal that any shot turns on. Everything with the same link hears it.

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


func place() -> Vector2:
	return _at


## How much of its time is left, from 0 to 1. Always 1 for one that stays on.
func time_left() -> float:
	return clampf(_left / number("stays", 1.0), 0.0, 1.0) if number("stays", 0.0) > 0.0 else 1.0


## A crystal held by four metal claws. Dark and pulsing until it is hit, then the claws open and it blazes.
func _draw() -> void:
	var shade := color()
	var open := 1.0 if is_on else 0.0
	var beat := 0.5 + 0.5 * sin(time * 3.0)
	for ring in 4:
		draw_circle(_at, HALF + 3.0 + ring * 5.0 + _pop * 12.0, Color(shade, (0.09 if is_on else 0.03 + 0.03 * beat)))
	if is_on:
		for i in 8:
			var ray := Vector2.from_angle(TAU * i / 8.0 + time * 0.7)
			draw_line(_at + ray * (HALF + 5.0), _at + ray * (HALF + 10.0 + 3.0 * sin(time * 9.0 + i * 2.0)), Color(shade.lerp(Color.WHITE, 0.4), 0.8), 1.5)
	draw_circle(_at, HALF + 1.5, GateArt.DARK)
	draw_circle(_at, HALF - 0.5, GateArt.DARK.lerp(shade, 0.10 + 0.10 * beat + 0.25 * open))
	draw_arc(_at, HALF, 0, TAU, 32, GateArt.METAL, 3.0)
	draw_arc(_at, HALF + 1.2, PI * 1.05, PI * 1.75, 14, GateArt.METAL_LIGHT, 1.0)
	for i in 4:
		var way := Vector2.from_angle(PI * 0.25 + TAU * i / 4.0)
		var side := way.orthogonal() * 4.0
		var inner := HALF - 4.5 + 4.0 * open
		var claw := PackedVector2Array([_at + way * (HALF + 5.0) + side, _at + way * inner, _at + way * (HALF + 5.0) - side])
		draw_colored_polygon(claw, GateArt.METAL_LIGHT.lerp(shade, 0.3 * open))
		claw.append(claw[0])
		draw_polyline(claw, GateArt.DARK, 1.0)
	GateArt.gem(self, _at, HALF * (0.74 + 0.06 * beat + 0.3 * _pop), shade, 0.12 * beat + 0.88 * open)
	if _pop > 0.0:
		draw_arc(_at, HALF + (1.0 - _pop) * 34.0, 0, TAU, 36, Color(shade.lerp(Color.WHITE, 0.5), _pop), 2.5)
	if is_on and number("stays", 0.0) > 0.0:
		draw_arc(_at, HALF + 7.0, -PI * 0.5, -PI * 0.5 + TAU * time_left(), 36, Color.WHITE, 2.5)
