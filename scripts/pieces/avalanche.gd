extends Piece
## {"from": x, "speed", "starts": x that sets it off, "to": x where it ends}. A wall of snow that follows Kelvin.
## It never falls far behind, so it always feels close. "top" and "foot" are how high and low it reaches.

const FAR_BEHIND := 330.0

var _x := 0.0
var _was_x := 0.0
var _is_running := false
var _snow := Snowflakes.new()
var _rng := RandomNumberGenerator.new()


func build() -> void:
	add_child(_snow)


func start_over() -> void:
	_x = maxf(number("from", 0.0), player.global_position.x - 420.0)
	_is_running = false


func remember() -> void:
	_was_x = _x


func step(delta: float) -> void:
	if not _is_running:
		_is_running = player.global_position.x > number("starts", 0.0) and player.global_position.x < number("to", 0.0)
		return
	if _x >= number("to", 0.0):
		return
	_x = maxf(_x + number("speed", 240.0) * delta, minf(player.global_position.x - FAR_BEHIND, number("to", 0.0)))
	if player.global_position.x - 8.0 < _x:
		player.temperature.set_step(KelvinState.FROZEN)


func _process(delta: float) -> void:
	super(delta)
	if _is_running and _x < number("to", 0.0):
		room.thermal.shake = maxf(room.thermal.shake, 0.10)
		for i in 5:
			_snow.add(Vector2(_x + _rng.randf_range(-30, 14), player.global_position.y + _rng.randf_range(-170, 90)), Vector2(_rng.randf_range(60, 330), _rng.randf_range(-120, 60)), 0.7, _rng.randf_range(7, 18), 2.0, 60.0)


func _draw() -> void:
	if not _is_running:
		return
	var x := Smooth.between(Vector2(_was_x, 0), Vector2(_x, 0)).x
	var top := player.shown_at().y - 330.0
	var foot := player.shown_at().y + 330.0
	draw_rect(Rect2(x - 700.0, top, 680.0, foot - top), Color(0.88, 0.95, 1.0))
	var y := top
	var i := 0
	while y < foot:
		var puff := 34.0 + 12.0 * sin(time * 9.0 + i * 1.9)
		draw_circle(Vector2(x - 30.0 + 7.0 * sin(time * 13.0 + i), y), puff, Color(0.70, 0.84, 1.0))
		draw_circle(Vector2(x - 38.0 + 7.0 * sin(time * 13.0 + i), y - 5.0), puff * 0.85, Color(0.95, 0.99, 1.0))
		y += 34.0
		i += 1
