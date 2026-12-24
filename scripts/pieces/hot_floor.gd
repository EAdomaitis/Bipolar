extends Piece
## {"box": [x, y, width], "height"}. In Fire State, sprinting on it costs nothing and charges Kelvin up instead.
## A jump then blasts him straight up, higher the fuller he is, and leaves him in Flow State.

const FILL_TIME := 0.7
const LEAST := 0.25
const LOW := 110.0

var _box := Rect2()
var charge := 0.0
var _left := 0.0


func build() -> void:
	_box = area("box")
	player.jumped.connect(_on_jumped)


func start_over() -> void:
	charge = 0.0
	_left = 0.0


func _is_on() -> bool:
	var feet := player.global_position
	return player.is_on_floor() and absf(feet.y - _box.position.y) < 4.0 and feet.x > _box.position.x - 8.0 and feet.x < _box.end.x + 8.0


func step(delta: float) -> void:
	_left -= delta
	var is_charging := _is_on() and player.controls.dash_held and player.temperature.state() == KelvinState.FIRE and absf(player.velocity.x) > 40.0
	if is_charging:
		player.temperature.feed()
		charge = minf(charge + delta / FILL_TIME, 1.0)
		_left = 0.18 # Late jumps still count.
	elif _left <= 0.0:
		charge = 0.0


func _on_jumped() -> void:
	if charge < LEAST or player.is_puppet:
		return
	var part := charge
	charge = 0.0
	player.temperature.spend()
	player.blast_up(lerpf(LOW, number("height", 330.0), part))
	room.thermal.shake = maxf(room.thermal.shake, 0.5)
	room.thermal.flames.burst(player.global_position, 34, 300.0, 34.0)
	field.lit.emit(player.global_position)


func _draw() -> void:
	draw_rect(Rect2(_box.position, Vector2(_box.size.x, 7)), Color("ff6a1e"))
	draw_rect(Rect2(_box.position, Vector2(_box.size.x, 2.5)), Color("ffe58a"))
	for i in 4:
		draw_rect(Rect2(_box.position.x, _box.position.y - 7.0 * (i + 1), _box.size.x, 7.0), Color(1.0, 0.5, 0.12, (0.16 - i * 0.035) * (1.0 + 0.3 * sin(time * 4.0))))
	var x := _box.position.x + 12.0
	while x < _box.end.x - 6.0:
		var part := fposmod(time * 0.9 + x * 0.013, 1.0)
		var y := _box.position.y - part * 26.0
		draw_polyline(PackedVector2Array([Vector2(x - 5, y), Vector2(x, y - 5), Vector2(x + 5, y)]), Color(1.0, 0.85, 0.5, 0.55 * (1.0 - part)), 1.5)
		x += 26.0
	if charge > 0.0:
		var at := player.global_position + Vector2(0, -20)
		draw_arc(at, 26.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 32, Color("ffe07a") if charge < 1.0 else Color.WHITE, 3.0)
		if charge >= 1.0:
			draw_circle(at, 30.0 + 3.0 * sin(time * 30.0), Color(1.0, 0.7, 0.2, 0.22))
