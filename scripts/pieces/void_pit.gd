extends Piece
## {"box"}. Deep star mist. Falling in starts Kelvin again from the last checkpoint.

var _box := Rect2()


func build() -> void:
	_box = area("box")


func step(_delta: float) -> void:
	if player.global_position.x > _box.position.x and player.global_position.x < _box.end.x and player.global_position.y > _box.position.y + 14.0 and player.global_position.y - BODY.y < _box.end.y:
		player.temperature.set_step(KelvinState.FROZEN if player.temperature.state() == KelvinState.ICE else KelvinState.OVERHEATED)
		if room.meter != null:
			room.meter.word = "LOST IN THE STARS" if room.level.theme in ["astral_ruins", "the_equinox"] else "FELL IN"


func _draw() -> void:
	var tint := Color("5f3bd6") if room.level.theme in ["astral_ruins", "the_equinox"] else Color("0f7f86")
	draw_polygon(PackedVector2Array([_box.position, Vector2(_box.end.x, _box.position.y), _box.end, Vector2(_box.position.x, _box.end.y)]),
			PackedColorArray([Color(tint, 0.25), Color(tint, 0.25), Color(tint.darkened(0.7), 0.95), Color(tint.darkened(0.7), 0.95)]))
	for i in int(_box.size.x / 13.0):
		var part := fposmod(time * (0.12 + 0.05 * sin(i * 3.1)) + i * 0.618, 1.0)
		var at := Vector2(_box.position.x + fposmod(i * 37.7, _box.size.x), _box.end.y - part * (_box.size.y + 14.0))
		draw_circle(at, 1.6, Color(tint.lightened(0.6), 0.9 * sin(part * PI)))
	var x := _box.position.x
	while x < _box.end.x:
		draw_circle(Vector2(x, _box.position.y + 5.0 + sin(x * 0.05 + time) * 3.0), 11.0, Color(tint, 0.22))
		x += 15.0
