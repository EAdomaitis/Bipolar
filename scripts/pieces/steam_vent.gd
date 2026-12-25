class_name SteamVent
extends Piece
## {"at": on the ground, "reach", "every", "lasts", "offset"}. A column of steam that lifts Kelvin. In Fire State he
## rises much faster. With "every" at 0 it never stops.

const HALF := 22.0
const RISE := {KelvinState.ICE: 150.0, KelvinState.FLOW: 280.0, KelvinState.FIRE: 460.0}

var _at := Vector2.ZERO
var _reach := 0.0
var _clock := 0.0


func build() -> void:
	_at = point("at")
	_reach = number("reach", 200.0)


func start_over() -> void:
	_clock = number("offset", 0.0)


func strength() -> float:
	var every := number("every", 0.0)
	if every <= 0.0:
		return 1.0
	var at := fposmod(_clock, every) - (every - number("lasts", 1.4))
	return clampf(at * 6.0, 0.0, 1.0) if at > 0.0 else 0.0


func step(delta: float) -> void:
	_clock += delta
	var feet := player.global_position
	if strength() < 0.4 or absf(feet.x - _at.x) > HALF + 5.0 or feet.y > _at.y + 2.0 or feet.y < _at.y - _reach or player.is_aiming_rebound:
		return
	player.refresh_air()
	var top: float = RISE[player.temperature.state()]
	# It lets go softly near the top, so he bobs there instead of being thrown.
	top *= clampf((feet.y - (_at.y - _reach)) / 50.0, 0.25, 1.0)
	if player.velocity.y > -top:
		player.velocity.y = maxf(player.velocity.y - 6200.0 * delta, -top)


## How close a vent that comes and goes is to blowing, over its last half second.
func _pressure() -> float:
	var every := number("every", 0.0)
	if every <= 0.0:
		return 0.0
	var wait := every - number("lasts", 1.4) - fposmod(_clock, every)
	return clampf(1.0 - wait / 0.55, 0.0, 1.0) if wait > 0.0 else 0.0


func _draw() -> void:
	var push := strength()
	var pressure := _pressure()
	draw_steam(self, _at, Vector2.UP, _reach, HALF, push, time)
	# Little jets hiss out first.
	if pressure > 0.0:
		for i in 6:
			var part := fposmod(time * 3.2 + i * 0.37, 1.0)
			puff(self, i, _at + Vector2((i - 2.5) * 7.0, -4.0 - 26.0 * part * pressure), 7.0 + 9.0 * part, i * 1.3, Color(1, 0.97, 0.93, 0.6 * (1.0 - part) * pressure))
	_draw_grate(maxf(push, pressure * 0.7))


## A bronze mouth, hot inside, with slats that rattle while it blows.
func _draw_grate(heat: float) -> void:
	var shake := sin(time * 90.0) * 0.8 * heat
	FlowBlast.light(self, _at + Vector2(0, -3), HALF * 1.7, Color(1.0, 0.5, 0.15, 0.25 + 0.4 * heat))
	draw_colored_polygon(PackedVector2Array([_at + Vector2(-HALF - 5, 2), _at + Vector2(-HALF, -6), _at + Vector2(HALF, -6), _at + Vector2(HALF + 5, 2)]), Color("2a1a22"))
	draw_colored_polygon(PackedVector2Array([_at + Vector2(-HALF + 1, -1), _at + Vector2(-HALF + 3, -5), _at + Vector2(HALF - 3, -5), _at + Vector2(HALF - 1, -1)]), Color("7a2a12").lerp(Color("ffd27a"), heat * (0.8 + 0.2 * sin(time * 23.0))))
	for i in 6:
		var x := -HALF + 5.0 + i * 6.8
		draw_line(_at + Vector2(x, -6.0 + shake * (1 if i % 2 == 0 else -1)), _at + Vector2(x - 1.5, 0), Color("5a3a34"), 2.6)
		draw_line(_at + Vector2(x - 0.8, -6.0 + shake * (1 if i % 2 == 0 else -1)), _at + Vector2(x - 2.2, -1), Color("c98a5a"), 0.9)
	draw_line(_at + Vector2(-HALF, -6), _at + Vector2(HALF, -6), Color("d9a06a"), 1.6)
	for side: float in [-1.0, 1.0]:
		draw_circle(_at + Vector2(side * (HALF + 1.0), -2), 2.4, Color("c98a5a"))
		draw_circle(_at + Vector2(side * (HALF + 1.0) - 0.6, -2.7), 0.9, Color("ffe6c0"))


## One soft cloud. Its shape keeps changing.
static func puff(canvas: CanvasItem, seed_: int, at: Vector2, size: float, turn: float, color: Color) -> void:
	canvas.draw_set_transform(at, turn, Vector2.ONE * size / Flames.CELL * 2.0)
	canvas.draw_texture_rect_region(Flames.SHEET, Rect2(-Flames.CELL * 0.5, -Flames.CELL * 0.5, Flames.CELL, Flames.CELL), Rect2((seed_ % Flames.SHAPES) * Flames.CELL, 0, Flames.CELL, Flames.CELL), color)
	canvas.draw_set_transform(Vector2.ZERO)


## Steam that bursts out narrow and fast, billows, curls over and thins away. Streaks show that it lifts. Kettle
## crabs use it too.
static func draw_steam(canvas: CanvasItem, at: Vector2, way: Vector2, reach: float, half: float, strength_: float, now: float) -> void:
	if strength_ <= 0.0:
		return
	var side := way.orthogonal()
	var high := reach * (0.35 + 0.65 * strength_)
	# Clouds at the back, warm and wide, then bright ones in front.
	for layer in 2:
		var count := int(reach / (7.0 if layer == 0 else 5.5))
		for i in count:
			var clock := now * (1.05 + 0.45 * layer) + float(i) / count
			var part := fposmod(clock, 1.0)
			var dice := fposmod(sin((i + layer * 31) * 12.9898 + floorf(clock) * 78.233) * 43758.5453, 1.0)
			var rise := 1.0 - pow(1.0 - part, 1.5)
			var wide := half * (0.45 + 0.55 * smoothstep(0.0, 0.22, part)) * (1.0 if layer == 0 else 0.8)
			var across := (dice * 2.0 - 1.0) * wide + sin(now * 4.0 + i * 1.9 + part * 7.0) * 4.5 * part
			var size := (13.0 + 21.0 * sqrt(part)) * (0.75 + 0.5 * dice) * (1.0 if layer == 0 else 0.72)
			var fade := smoothstep(0.0, 0.07, part) * (1.0 - smoothstep(0.62, 1.0, part)) * strength_
			var color := Color(0.90, 0.66, 0.58, 0.46 * fade) if layer == 0 else Color(1.0, 0.98, 0.95, 0.58 * fade)
			puff(canvas, i * 3 + int(clock * 5.0), at + way * high * rise + side * across, size, (dice - 0.5) * 5.0 + part * (2.5 if dice > 0.5 else -2.5), color)
	# Fast streaks up the middle.
	for i in 9:
		var part := fposmod(now * 2.3 + i * 0.271, 1.0)
		var across := sin(i * 5.7) * half * 0.72
		var low := at + way * high * part * 0.92 + side * (across * (0.6 + 0.4 * part))
		var fade := sin(PI * part) * strength_
		var long := 26.0 + 26.0 * part
		canvas.draw_polygon(PackedVector2Array([low + side * 0.2, low + way * long * 0.8 + side * 1.5, low + way * long, low + way * long * 0.8 - side * 1.5, low - side * 0.2]), PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.6 * fade), Color(1, 1, 1, 0.3 * fade), Color(1, 1, 1, 0.6 * fade), Color(1, 1, 1, 0)]))
	# White-hot where it leaves the mouth.
	for i in 7:
		var part := fposmod(now * 3.4 + i / 7.0, 1.0)
		puff(canvas, i + int(now * 12.0), at + way * 36.0 * part + side * sin(i * 3.1) * half * 0.55, 13.0 + 7.0 * part, i * 1.1, Color(1.0, 0.92 - 0.12 * (1.0 - part), 0.84 - 0.24 * (1.0 - part), 0.7 * (1.0 - part) * strength_))
	# Hot drops thrown off its sides.
	for i in 8:
		var clock := now * 1.7 + i * 0.137
		var part := fposmod(clock, 1.0)
		var out := (1.0 if i % 2 == 0 else -1.0) * (half * 0.5 + part * half * 1.1)
		var spot := at + way * (high * (0.25 + 0.6 * fposmod(sin(i * 9.1 + floorf(clock)) * 57.3, 1.0)) + 16.0 * sin(PI * part)) + side * out
		canvas.draw_circle(spot, 1.3, Color(1, 1, 1, 0.8 * (1.0 - part) * strength_))
