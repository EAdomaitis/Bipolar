extends Piece
## {"at": middle, "lean": "/" or "\\"}. Turns every shot by a right angle.
## On the ground it is also a ramp to run up. Its solid corner is at the bottom, or at the top with "hangs".

const HALF := 17.0
const WEDGE := 20.0
## How far a hanging one reaches into the pillar above it.
const REACH := 8.0

var _at := Vector2.ZERO
var _is_rising := true
var _flash := 0.0
var _seen: Array[CombatField.Shot] = []


func build() -> void:
	_at = point("at")
	_is_rising = data.get("lean", "/") == "/"
	var shape := ConvexPolygonShape2D.new()
	shape.points = _corners()
	var collider := CollisionShape2D.new()
	collider.shape = shape
	var body := StaticBody2D.new()
	body.position = _at
	body.collision_layer = 0
	body.set_collision_layer_value(Player.RAMP_LAYER, true)
	body.add_child(collider)
	add_child(body)


## Low end, solid corner and high end, from the middle.
func _corners() -> PackedVector2Array:
	var up := -1.0 if data.get("hangs", false) == true else 1.0
	var side := up if _is_rising else -up
	return PackedVector2Array([Vector2(-side, up) * WEDGE, Vector2(side, up) * WEDGE, Vector2(side, -up) * WEDGE])


func start_over() -> void:
	_seen.clear()


func step(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 4.0)
	_seen = _seen.filter(func(s: CombatField.Shot) -> bool: return s in room.combat.shots and s.position.distance_to(_at) < 40.0)
	for shot in shots_in(Rect2(_at, Vector2.ZERO).grow(HALF - 4.0)):
		if shot in _seen:
			continue
		_seen.append(shot)
		shot.position = _at
		shot.way = Vector2(-shot.way.y, -shot.way.x) if _is_rising else Vector2(shot.way.y, shot.way.x)
		_flash = 1.0
		room.combat.blocked.emit(_at)


## A block of the world's own stone, cut on a slant, with a polished pane set into the cut.
func _draw() -> void:
	var points := _corners()
	var one := _at + points[0]
	var corner := _at + points[1]
	var two := _at + points[2]
	var out := (_at - corner).normalized()
	var along := (two - one).normalized()
	for i in 3:
		draw_circle(_at + out * 4.0, 16.0 + i * 7.0, Color(0.7, 0.92, 1.0, 0.03 + 0.12 * _flash))
	# Dots show the two ways light can take.
	for way: Vector2 in [Vector2(signf(out.x), 0), Vector2(0, signf(out.y))]:
		for i in 4:
			draw_circle(_at + way * (24.0 + i * 9.0), 1.6, Color(0.85, 0.97, 1.0, (0.6 - i * 0.13) * (0.75 + 0.25 * sin(time * 4.0 - i))))
	_stone(one, corner, two)
	_pane(one, two, out, along)
	if _flash > 0.0:
		for i in 6:
			var ray := out.rotated(lerpf(-1.1, 1.1, i / 5.0))
			draw_line(_at + ray * (8.0 + 18.0 * (1.0 - _flash)), _at + ray * (14.0 + 30.0 * (1.0 - _flash)), Color(1, 1, 1, _flash), 2.0)


func _stone(one: Vector2, corner: Vector2, two: Vector2) -> void:
	var shape := PackedVector2Array([one, corner, two])
	# The pillar it hangs from is rounded underneath, so the stone reaches up into it.
	if data.get("hangs", false) == true:
		var top := Vector2(0, -REACH)
		shape = PackedVector2Array([one, one + top, corner + top, corner, two])
	var sheet: Texture2D = room.pieces.stone if room.pieces != null else null
	if sheet == null:
		draw_colored_polygon(shape, GateArt.METAL)
	else:
		var spots := PackedVector2Array()
		for spot in shape:
			spots.append((SceneryStone.FILL.position + (spot - _at + Vector2(WEDGE, WEDGE + (REACH if shape.size() > 3 else 0.0))) / SceneryStone.SCALE) / sheet.get_size())
		draw_colored_polygon(shape, room.pieces.stone_tint, spots, sheet)
	# Darker toward its back, like the sides of every other block.
	for ring: Array in [[7.0, 0.13], [4.5, 0.2], [2.5, 0.3]]:
		draw_line(corner, two, Color(SceneryStone.LINE, ring[1]), ring[0])
	draw_line(corner, two, SceneryStone.LINE, 1.5)


func _pane(one: Vector2, two: Vector2, out: Vector2, along: Vector2) -> void:
	var low := Color(0.30, 0.52, 0.90).lerp(Color.WHITE, _flash)
	var high := Color(0.72, 0.95, 1.0).lerp(Color.WHITE, _flash)
	draw_line(one, two, SceneryStone.LINE, 8.0)
	var from := one + along * 4.0
	var to := two - along * 4.0
	draw_polygon(PackedVector2Array([from - out * 2.5, to - out * 2.5, to + out * 2.5, from + out * 2.5]), PackedColorArray([low, low.lerp(high, 0.5), high, high.lerp(low, 0.3)]))
	draw_line(from + out * 2.0, to + out * 2.0, Color.WHITE, 1.2)
	# A glint slides along it.
	var glint := fposmod(time * 0.45, 1.8)
	if glint < 1.0:
		draw_line(from.lerp(to, maxf(glint - 0.1, 0.0)), from.lerp(to, minf(glint + 0.1, 1.0)), Color(1, 1, 1, 0.85), 4.0)
	# Clamps hold both ends.
	for end: Vector2 in [from, to]:
		draw_line(end - along * 3.0, end + along * 3.0, SceneryStone.LINE, 11.0)
		draw_line(end - along * 1.8, end + along * 1.8, GateArt.METAL_LIGHT, 8.0)
