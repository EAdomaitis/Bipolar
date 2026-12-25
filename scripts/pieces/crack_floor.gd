extends Piece
## {"box": [x, y, width]}. Ice that breaks shortly after Kelvin steps on it, and grows back. Fire melts it at once.

const HOLD := 0.5
const MELT := 0.05
const BACK := 3.0
const TILE := 32.0
const EDGE := Color("2f6fae")

var _box := Rect2()
var _body: StaticBody2D
var _left := INF
var _is_gone := false


func build() -> void:
	_box = area("box")
	_box.size.y = 16.0
	_body = solid(_box)
	z_index = 1 # In front of the water and its reflections, or nobody can see it.


func start_over() -> void:
	_left = INF
	_is_gone = false
	set_solid(_body, true)


func step(delta: float) -> void:
	_left -= delta
	if _is_gone:
		# It waits until he is out of the way.
		if _left <= 0.0 and not _box.grow(3.0).intersects(him()):
			start_over()
		return
	var feet := player.global_position
	if _left == INF and player.is_on_floor() and absf(feet.y - _box.position.y) < 3.0 and feet.x > _box.position.x - 8.0 and feet.x < _box.end.x + 8.0:
		_left = number("hold", HOLD)
	if _left < INF and player.is_burning():
		_left = minf(_left, MELT)
	if _left <= 0.0:
		_is_gone = true
		_left = BACK
		set_solid(_body, false)
		field.broke.emit(_box.get_center())


func _draw() -> void:
	var look: Dictionary = EnemySheets.ALL[&"crack"]
	if _is_gone:
		if _left < 0.6:
			draw_rect(_box, Color(0.6, 0.85, 1.0, 0.35 * (1.0 - _left / 0.6)), false, 1.5)
		return
	var is_going := _left < INF
	var shake := sin(time * 80.0) * 1.3 if is_going else 0.0
	var slab := Rect2(_box.position + Vector2(1.5 + shake, 0), _box.size - Vector2(3, 0))
	var x := slab.position.x
	while x < slab.end.x - 0.1:
		var wide := minf(TILE, slab.end.x - x)
		draw_texture_rect_region(look.art, Rect2(x, slab.position.y, wide, 18), Rect2(2, 2, 68 * wide / TILE, 40))
		x += TILE
	# Paler than the water and any stone, with a dark edge, so it reads as a slab of its own.
	draw_rect(slab, Color(0.86, 0.97, 1.0, 0.62))
	draw_rect(slab, EDGE, false, 1.5)
	draw_rect(Rect2(slab.position, Vector2(slab.size.x, 2.5)), Color.WHITE)
	# Cracks run through it, and open up once he is on it.
	var deep := 2.2 if is_going else 1.3
	var at := slab.position.x + 9.0
	var i := 0
	while at < slab.end.x - 8.0:
		var bend := 5.0 if i % 2 == 0 else -5.0
		draw_polyline(PackedVector2Array([Vector2(at, slab.position.y + 2), Vector2(at + bend, slab.position.y + 7), Vector2(at - bend * 0.4, slab.position.y + 11), Vector2(at + bend * 0.6, slab.end.y)]), EDGE, deep)
		at += 17.0
		i += 1
