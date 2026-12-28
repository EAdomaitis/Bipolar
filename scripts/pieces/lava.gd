extends Piece
## {"box"}. Deadly to touch. With "rise", it climbs at that speed once Kelvin is above "starts" (a height), up to "top".
## It never falls far behind him.

const FAR_BELOW := 300.0
const MOLTEN := preload("res://art/sprites/magma_lake.png")
const POOL := preload("res://art/sprites/magma_pool.png")
## Pits less deep than this use the shallow picture.
const SHALLOW := 24.0
## How high its light reaches.
const SHINE := 78.0

var _box := Rect2()
var _y := 0.0
var _is_rising := false


func build() -> void:
	_box = area("box")


func start_over() -> void:
	_is_rising = false
	_y = _box.position.y
	if number("rise", 0.0) > 0.0:
		# From a checkpoint it starts a fair way below him.
		_y = clampf(player.global_position.y + 210.0, number("top", _box.position.y), _box.position.y)


func surface() -> float:
	return _y


func step(delta: float) -> void:
	var feet := player.global_position
	var rise := number("rise", 0.0)
	if rise > 0.0:
		var is_beside := feet.x > _box.position.x and feet.x < _box.end.x
		if not _is_rising:
			_is_rising = is_beside and feet.y < number("starts", _box.position.y)
		elif _y > number("top", -INF):
			_y = maxf(minf(_y - rise * delta, maxf(feet.y + FAR_BELOW, number("top", 0.0))), number("top", 0.0))
	if feet.x > _box.position.x and feet.x < _box.end.x and feet.y > _y + 7.0 and feet.y - BODY.y < _box.end.y:
		player.temperature.set_step(KelvinState.OVERHEATED)


func _draw() -> void:
	var box := Rect2(_box.position.x, _y, _box.size.x, _box.end.y - _y)
	if box.size.y <= 0.0:
		return
	_draw_shine(box)
	draw_rect(box, Color("1a060e"))
	var is_shallow := box.size.y < SHALLOW
	MagmaArt.draw_strip(self, POOL if is_shallow else MOLTEN, Rect2(box.position - Vector2(0, 2), Vector2(box.size.x, minf(18.0 if is_shallow else 56.0, box.size.y + 2.0))), time, 8.0)
	MagmaArt.draw_bubbles(self, box, time, 60.0)
	_draw_heat(box)
	MagmaArt.draw_sparks(self, box, time, 26.0, 46.0)


## Its light stands in the air over it and breathes, brighter in slow patches that wander along.
func _draw_shine(box: Rect2) -> void:
	var step_ := 16.0
	var x := box.position.x
	while x < box.end.x:
		var wide := minf(step_, box.end.x - x)
		var near := _shine_at(x)
		var far := _shine_at(x + wide)
		var top := box.position.y - SHINE
		draw_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + wide, top), Vector2(x + wide, box.position.y + 2.0), Vector2(x, box.position.y + 2.0)]),
				PackedColorArray([Color(1.0, 0.25, 0.08, 0.0), Color(1.0, 0.25, 0.08, 0.0), Color(1.0, 0.46, 0.12, far), Color(1.0, 0.46, 0.12, near)]))
		x += wide


func _shine_at(x: float) -> float:
	var edge := clampf(minf(x - _box.position.x, _box.end.x - x) / 34.0, 0.0, 1.0)
	return (0.40 + 0.14 * sin(x * 0.021 + time * 0.9) + 0.08 * sin(x * 0.053 - time * 1.7)) * edge


## Low flames lick up where it is hottest.
func _draw_heat(box: Rect2) -> void:
	for i in int(box.size.x / 24.0):
		var clock := time * (0.55 + 0.1 * (i % 3)) + i * 0.43
		var part := fposmod(clock, 1.0)
		var x := box.position.x + 8.0 + fposmod(i * 24.0 + floorf(clock) * 41.0, maxf(box.size.x - 16.0, 1.0))
		var size := (7.0 + 3.0 * (i % 3)) * sin(PI * part)
		SteamVent.puff(self, i, Vector2(x + sin(time * 3.0 + i) * 2.0, box.position.y + 1.0 - 17.0 * part), size, i * 1.7 + time, Color(1.0, lerpf(0.72, 0.22, part), lerpf(0.25, 0.06, part), 0.75 * (1.0 - part)))
