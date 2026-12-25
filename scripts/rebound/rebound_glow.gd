class_name ReboundGlow
extends RefCounted
## How the game says "you can rebound off this", drawn around whatever the thing looks like.
## Gold always means it: sparks circle it, and it leaves a gold trail when it flies.
## Once Kelvin can reach it, four arrows snap out, since a rebound launches him.

const GOLD := Color("ffd27a")
const HOT := Color("fff3d6")
const SPARKS := 3
const TAIL := 7
const SNAP_TIME := 0.16


## Sparks on tilted circles around `at`. `strength` runs from 0 to 1.
static func sparks(canvas: CanvasItem, at: Vector2, radius: float, time: float, strength := 1.0) -> void:
	for i in SPARKS:
		var tilt := TAU * i / SPARKS / 2.0 + time * 0.35
		var before := Vector2.INF
		for step in TAIL:
			var angle := time * 5.2 + TAU * i / SPARKS - step * 0.17
			var spot := at + Vector2(cos(angle) * radius, sin(angle) * radius * 0.42).rotated(tilt)
			var left := 1.0 - float(step) / TAIL
			if before != Vector2.INF:
				canvas.draw_line(before, spot, Color(GOLD, 0.9 * left * strength), 0.8 + 2.0 * left)
			before = spot
			if step == 0:
				canvas.draw_circle(spot, 4.4, Color(GOLD, 0.25 * strength))
				canvas.draw_circle(spot, 1.9, Color(HOT, strength))


## A ribbon of gold behind something flying along `way`, with embers that fall away from it.
static func trail(canvas: CanvasItem, at: Vector2, way: Vector2, width: float, length: float, time: float, strength := 1.0) -> void:
	var out := way.orthogonal()
	for side: int in [-1, 1]:
		var before := at + out * side * width
		for i in range(1, 9):
			var far := i / 8.0
			var wave := sin(time * 26.0 - i * 1.1 + side) * 2.2 * far
			var spot := at - way * length * far + out * (side * width * (1.0 - far) + wave)
			canvas.draw_line(before, spot, Color(GOLD, 0.7 * (1.0 - far) * strength), 2.0 * (1.0 - far) + 0.4)
			before = spot
	for i in 6:
		var age := fposmod(time * 1.9 + i / 6.0, 1.0)
		var drift := out * sin(i * 2.4) * (width + 9.0 * age)
		canvas.draw_circle(at - way * length * (0.3 + age) + drift, 1.5 * (1.0 - age), Color(HOT, 0.9 * (1.0 - age) * strength))


## A flickering gold line around `shape`, which is drawn on top of it afterwards.
static func outline(canvas: CanvasItem, shape: PackedVector2Array, time: float, strength := 1.0) -> void:
	var line := shape.duplicate()
	line.append(shape[0])
	var beat := 0.75 + 0.25 * sin(time * 14.0)
	canvas.draw_polyline(line, Color(GOLD, 0.28 * beat * strength), 7.0)
	canvas.draw_polyline(line, Color(GOLD, beat * strength), 3.4)


## Kelvin can reach it: arrows snap outward, then breathe. `since` is how long ago that began.
static func arrows(canvas: CanvasItem, at: Vector2, radius: float, since: float, time: float) -> void:
	var snap := clampf(since / SNAP_TIME, 0.0, 1.0)
	var out := ease(snap, 0.3)
	var from := radius * lerpf(0.4, 1.0, out) + (1.0 - snap) * 4.0 + sin(time * 9.0) * 1.3
	for i in 4:
		var way := Vector2.from_angle(PI / 4.0 + TAU * i / 4.0)
		var side := way.orthogonal()
		var tip := at + way * (from + 7.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip + way * 2.6, tip - way * 9.0 + side * 6.6, tip - way * 5.4, tip - way * 9.0 - side * 6.6]), Color(0.09, 0.06, 0.2, 0.75 * out))
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - way * 7.6 + side * 4.6, tip - way * 4.6, tip - way * 7.6 - side * 4.6]), Color(GOLD.lerp(HOT, 0.5 + 0.5 * sin(time * 9.0)), out))
	if snap < 1.0:
		canvas.draw_arc(at, radius * (0.6 + snap), 0, TAU, 28, Color(GOLD, 0.7 * (1.0 - snap)), 1.5)
