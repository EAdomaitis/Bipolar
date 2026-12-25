extends Piece
## {"at": middle, "lean": "/" or "\\"}. Turns every shot by a right angle.
## On the ground it is also a ramp to run up. Its solid corner is at the bottom, or at the top with "hangs".

const HALF := 17.0
const WEDGE := 20.0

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


## A wedge of metal with a polished face, so its slant shows which way a shot will go.
func _draw() -> void:
	var up := -1.0 if data.get("hangs", false) == true else 1.0
	# The solid corner is below the slant, or above it when it hangs.
	var side := up if _is_rising else -up
	var corner := _at + Vector2(side, up) * WEDGE
	var one := _at + Vector2(-side, up) * WEDGE
	var two := _at + Vector2(side, -up) * WEDGE
	var out := Vector2(-side, -up).normalized()
	for i in 3:
		draw_circle(_at + out * 4.0, 16.0 + i * 7.0, Color(0.7, 0.92, 1.0, 0.04 + 0.12 * _flash))
	# Dots show the two ways light can take.
	for way: Vector2 in [Vector2(-side, 0), Vector2(0, -up)]:
		for i in 4:
			draw_circle(_at + way * (24.0 + i * 9.0), 1.6, Color(0.85, 0.97, 1.0, (0.6 - i * 0.13) * (0.75 + 0.25 * sin(time * 4.0 - i))))
	var wedge := PackedVector2Array([one, corner, two])
	var edge := PackedVector2Array([one, corner, two, one])
	draw_polyline(edge, GateArt.DARK, 6.0)
	draw_colored_polygon(wedge, GateArt.METAL)
	var middle := (one + corner + two) / 3.0
	draw_colored_polygon(PackedVector2Array([one.lerp(middle, 0.42), corner.lerp(middle, 0.42), two.lerp(middle, 0.42)]), GateArt.METAL.darkened(0.4))
	draw_line(one, corner, GateArt.METAL_LIGHT, 1.6)
	draw_line(corner, two, GateArt.METAL_LIGHT.darkened(0.25), 1.6)
	draw_circle(corner.lerp(middle, 0.42), 2.0, GateArt.METAL_LIGHT)
	# The face: a bright band with a glint that slides along it.
	var glass := Color(0.62, 0.86, 1.0).lerp(Color.WHITE, _flash)
	draw_line(one, two, GateArt.DARK, 9.0)
	draw_line(one, two, glass, 6.0)
	draw_line(one + out * 2.0, two + out * 2.0, Color.WHITE, 2.0)
	var glint := fposmod(time * 0.45, 1.5)
	if glint < 1.0:
		draw_line(one.lerp(two, maxf(glint - 0.09, 0.0)), one.lerp(two, minf(glint + 0.09, 1.0)), Color.WHITE, 6.0)
	if _flash > 0.0:
		for i in 6:
			var ray := out.rotated(lerpf(-1.1, 1.1, i / 5.0))
			draw_line(_at + ray * (8.0 + 18.0 * (1.0 - _flash)), _at + ray * (14.0 + 30.0 * (1.0 - _flash)), Color(1, 1, 1, _flash), 2.0)
