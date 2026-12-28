class_name ShotSpawner
extends RefCounted
## Draws what fires rebound targets: a floating gold-rimmed launcher that points where it shoots. Light is drawn in, a
## target grows between its jaws, it kicks back as it fires, and arrows show the way the shots go. Only drawing:
## ReboundField does the firing.

const EDGE := Color("17122b")
const SHELL := Color("3d3166")
const PLATE := Color("6a58a6")
const RIM := Color("ffd27a")
const LANE := 118.0


static func draw(canvas: CanvasItem, shooter: Dictionary, moth: Texture2D, orb: Texture2D, color: Color, time: float) -> void:
	var way: Vector2 = shooter.velocity.normalized() if shooter.velocity != Vector2.ZERO else Vector2.LEFT
	# 0 right after a shot, 1 right before the next.
	var ready := clampf(1.0 - shooter.wait / shooter.every, 0.0, 1.0)
	var since: float = shooter.every - shooter.wait
	var kick := exp(-since * 7.0)
	var strain := pow(ready, 3.0)
	var at: Vector2 = shooter.at + Vector2(0, sin(time * 2.0) * 1.5) + way.orthogonal() * sin(time * 60.0) * 0.8 * strain
	_lane(canvas, shooter.at, way, color, time)
	# Everything below faces right.
	var flip := -1.0 if way.x < 0.0 else 1.0
	var turn := way.angle() if flip > 0.0 else (-way).angle()
	canvas.draw_set_transform(at - way * (kick * 9.0 - strain * 3.0), turn, Vector2(flip, 1))
	for ring in 4:
		canvas.draw_circle(Vector2(6, 0), 16.0 + ring * 6.0, Color(color, 0.05 + 0.07 * strain + 0.06 * kick))
	_fins(canvas, color, time, kick)
	_shell(canvas, color, ready, time)
	_jaws(canvas, color, lerpf(0.10, 0.42, strain) + 0.5 * kick)
	# Light drawn in from in front.
	for i in 7:
		var part := fposmod(time * 1.5 + i * 0.37, 1.0)
		var from := Vector2.from_angle((i - 3.0) * 0.36) * lerpf(44.0, 6.0, part * part) + Vector2(12, 0)
		canvas.draw_circle(from, 1.7 * sin(part * PI), Color(color.lightened(0.5), part * minf(1.0, ready * 1.6)))
	# What it is about to fire, growing.
	var size := 26.0 * smoothstep(0.12, 1.0, ready)
	if size > 1.0:
		canvas.draw_circle(Vector2(15, 0), size * 0.62, Color(color, 0.30))
		if moth == null:
			canvas.draw_texture_rect(orb, Rect2(15.0 - size * 0.5, -size * 0.5, size, size), false)
		else:
			var cell := ReboundField.MOTH_CELL
			var drawn := cell * size / 52.0
			canvas.draw_texture_rect_region(moth, Rect2(Vector2(15, 0) - drawn * 0.5, drawn), Rect2(Vector2.ZERO, cell))
	if since < 0.32:
		_flash(canvas, color, since / 0.32)
	canvas.draw_set_transform(Vector2.ZERO)


static func _lane(canvas: CanvasItem, at: Vector2, way: Vector2, color: Color, time: float) -> void:
	var side := way.orthogonal() * 5.0
	for i in 4:
		var part := fposmod(time * 0.55 + i * 0.25, 1.0)
		var tip := at + way * (34.0 + LANE * part)
		canvas.draw_polyline(PackedVector2Array([tip - way * 5.0 + side, tip, tip - way * 5.0 - side]), Color(color.lightened(0.3), sin(part * PI) * 0.6), 2.0)


static func _shell(canvas: CanvasItem, color: Color, ready: float, time: float) -> void:
	var body := PackedVector2Array([Vector2(-19, -7), Vector2(-11, -14), Vector2(3, -13), Vector2(9, -9), Vector2(9, 9), Vector2(3, 13), Vector2(-11, 14), Vector2(-19, 7)])
	canvas.draw_colored_polygon(_grown(body, 1.14), EDGE)
	canvas.draw_colored_polygon(body, SHELL)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-18, -6), Vector2(-10, -12.5), Vector2(3, -11.5), Vector2(8, -8), Vector2(6, -3), Vector2(-17, -2)]), PLATE)
	canvas.draw_line(Vector2(-10, -12.5), Vector2(3, -11.5), PLATE.lightened(0.5), 1.5)
	for x: float in [-11.0, 4.0]:
		canvas.draw_line(Vector2(x, -13.5), Vector2(x, 13.5), EDGE, 4.4)
		canvas.draw_line(Vector2(x, -13.0), Vector2(x, 13.0), RIM.darkened(0.15), 2.6)
		canvas.draw_line(Vector2(x - 0.6, -13.0), Vector2(x - 0.6, -2.0), RIM.lightened(0.5), 1.0)
	# A window that fills as the next shot comes.
	canvas.draw_circle(Vector2(-3.5, 0), 6.4, EDGE)
	canvas.draw_circle(Vector2(-3.5, 0), 5.0, color.darkened(0.65))
	canvas.draw_circle(Vector2(-3.5, 0), 5.0 * sqrt(ready), color.lightened(0.25 + 0.15 * sin(time * 9.0)))
	canvas.draw_circle(Vector2(-5.0, -1.8), 1.3, Color(1, 1, 1, 0.9))


## Two claws around the muzzle. They open as the shot grows and snap wide when it goes.
static func _jaws(canvas: CanvasItem, color: Color, open: float) -> void:
	for side: float in [-1.0, 1.0]:
		var claw := PackedVector2Array()
		for point: Vector2 in [Vector2(-2, 4), Vector2(8, 6), Vector2(20, 1.5), Vector2(11, -1.5), Vector2(0, -3)]:
			claw.append(Vector2(6, 9.0 * side) + Vector2(point.x, point.y * side).rotated(open * side))
		canvas.draw_colored_polygon(_grown(claw, 1.22), EDGE)
		canvas.draw_colored_polygon(claw, RIM.darkened(0.12))
		canvas.draw_line(claw[1], claw[2], RIM.lightened(0.55), 1.4)
		canvas.draw_circle(claw[2], 1.8, color.lightened(0.5))


static func _fins(canvas: CanvasItem, color: Color, time: float, kick: float) -> void:
	for side: float in [-1.0, 1.0]:
		var sway := 2.0 * sin(time * 3.0 + side) + 5.0 * kick
		var fin := PackedVector2Array([Vector2(-13, 6.0 * side), Vector2(-29 - sway, 13.0 * side), Vector2(-20, 2.0 * side)])
		canvas.draw_colored_polygon(_grown(fin, 1.3), EDGE)
		canvas.draw_colored_polygon(fin, color.darkened(0.2))
	var long := 9.0 + 2.5 * sin(time * 21.0) + 16.0 * kick
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-18, -4.5), Vector2(-19 - long, 0), Vector2(-18, 4.5)]), Color(color.lightened(0.3), 0.85))


static func _flash(canvas: CanvasItem, color: Color, age: float) -> void:
	var left := 1.0 - age
	canvas.draw_circle(Vector2(20, 0), 15.0 * left, Color(1, 1, 1, 0.8 * left))
	canvas.draw_arc(Vector2(20, 0), 8.0 + 26.0 * age, 0, TAU, 32, Color(color.lightened(0.4), left), 3.5 * left)
	for i in 9:
		var out := Vector2.from_angle((i - 4.0) * 0.27)
		var far := 14.0 + 42.0 * sqrt(age) * (0.7 + 0.3 * fposmod(i * 0.61, 1.0))
		canvas.draw_line(Vector2(14, 0) + out * far * 0.6, Vector2(14, 0) + out * far, Color(color.lightened(0.6), left), 2.2 * left)


## The same shape a little larger, for a dark edge.
static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for point in shape:
		middle += point / shape.size()
	var grown := PackedVector2Array()
	for point in shape:
		grown.append(middle + (point - middle) * by)
	return grown
