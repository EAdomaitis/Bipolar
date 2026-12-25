extends Piece
## {"box": [x, y, width]}. Ice, or in Ember Sanctum lava crust, that breaks shortly after Kelvin steps on it, and grows back. Fire melts it at once.

const HOLD := 0.5
const MELT := 0.05
const BACK := 3.0
## Only for show: how long before it is back the ice starts to grow.
const REGROW := 1.1
const EDGE := Color("2f6fae")
## In Ember Sanctum the same slab is lava that has crusted over: dark plates with fire in the seams.
const GLOW := Color("ff7a1f")
const HOT := Color("ffe08a")

var _box := Rect2()
var _body: StaticBody2D
var _left := INF
var _is_gone := false
var _under := PackedVector2Array()
var _cracks: Array[PackedVector2Array] = []
var _bubbles := PackedVector2Array()
## The pieces it breaks into: {"middle", "shape"}.
var _parts: Array[Dictionary] = []
## Where his boots cracked it, from its left end.
var _heel := 0.0
var _was_part := 0.0
## Cracks running from there, made anew each time.
var _splits: Array[PackedVector2Array] = []
var _back_at := 9.0
var _is_wet := false
var _is_crust := false


func build() -> void:
	_box = area("box")
	_box.size.y = 16.0
	_body = solid(_box)
	_is_crust = room.level.theme == "ember_sanctum"
	_shape()
	_cut()
	_is_wet = room.level.water.any(func(pool: Rect2) -> bool: return pool.grow(6.0).intersects(_box))
	z_index = 1 # In front of the water and its reflections, or nobody can see it.


func start_over() -> void:
	_left = INF
	_is_gone = false
	_back_at = 9.0
	set_solid(_body, true)


func step(delta: float) -> void:
	_left -= delta
	if _is_gone:
		# It waits until he is out of the way.
		if _left <= 0.0 and not _box.grow(3.0).intersects(him()):
			start_over()
			_back_at = 0.0
		return
	var feet := player.global_position
	if _left == INF and player.is_on_floor() and absf(feet.y - _box.position.y) < 3.0 and feet.x > _box.position.x - 8.0 and feet.x < _box.end.x + 8.0:
		_left = number("hold", HOLD)
		_crack_from(feet.x - _box.position.x)
	if _left < INF and player.is_burning():
		_left = minf(_left, MELT)
	if _left <= 0.0:
		_is_gone = true
		_left = BACK
		set_solid(_body, false)
		_shatter()
		field.broke.emit(_box.get_center())


## Cracks race out from under his boots, and frost jumps off the slab.
func _crack_from(heel: float) -> void:
	_heel = clampf(heel, 4.0, _box.size.x - 4.0)
	_was_part = 0.0
	_splits.clear()
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var spot := Vector2(_heel, 1.0)
			var line := PackedVector2Array([spot])
			var far: float = (_box.size.x - _heel if side > 0.0 else _heel) * [1.0, 0.6, 0.35][k]
			while absf(spot.x - _heel) < far:
				spot.x += side * randf_range(2.5, 10.0)
				spot.y = clampf(spot.y + randf_range(-3.5, 4.0 + k * 1.5), 1.5, maxf(_depth(spot.x) - 1.0, 2.0))
				spot.x = clampf(spot.x, 1.0, _box.size.x - 1.0)
				line.append(spot)
				if spot.x <= 1.0 or spot.x >= _box.size.x - 1.0:
					break
			_splits.append(line)
	field.ice.chips(_box.position + Vector2(_heel, 0), 5, 110.0, 3.0, _box.position.y)
	field.ice.puff(_box.position + Vector2(_heel, 0), 4, 40.0, 13.0)


## Every piece he saw cracking comes loose. Those near him drop, and those further off tip up and slide in after.
func _shatter() -> void:
	var is_melted := player.is_burning()
	# They come to rest on whatever floor is under them, unless there is water first.
	var ground := INF
	if not _is_wet:
		var hit := room.combat._ray(_box.get_center() + Vector2(0, 12), _box.get_center() + Vector2(0, 260), Player.SOLID_BIT)
		if not hit.is_empty():
			ground = hit.position.y
	for part in _parts:
		var away: float = (part.middle.x - _heel) / _box.size.x
		var near := 1.0 - minf(absf(away) * 2.2, 1.0)
		# Under him it goes straight down. Further off it is thrown up and tips over before it lands.
		var push := Vector2(away * 190.0 + randf_range(-45, 45), lerpf(-230.0 * randf_range(0.45, 1.0), 90.0, near))
		field.ice.add(part.shape, _box.position + part.middle, push, away * 13.0 + randf_range(-6.0, 6.0), 0.6 if is_melted else randf_range(1.0, 2.3), ground, randf() < 0.35 + near * 0.6)
	field.ice.chips(_box.position + Vector2(_heel, 4), 16, 240.0, 5.0, ground, Vector2(16, 3))
	for i in 5:
		field.ice.puff(_box.position + Vector2(_box.size.x * (i + 0.5) / 5.0, 2), 2, 55.0, 24.0 if is_melted else 17.0)


## Every slab gets its own ragged underside, cracks and bubbles. The same spot always looks the same.
func _shape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_box.position.x * 7.0 + _box.position.y * 13.0) + 5
	var wide := _box.size.x
	_under.clear()
	var x := 1.0
	while x < wide - 1.0:
		# Thickest in the middle, thin at the ends, like a floe.
		var middle := sin(PI * x / wide)
		_under.append(Vector2(x, 6.0 + 7.0 * middle + rng.randf_range(-2.0, 3.0)))
		x += rng.randf_range(5.0, 11.0)
	_under.append(Vector2(wide - 1.0, 5.0))
	_cracks.clear()
	for start: float in [rng.randf_range(0.18, 0.3), rng.randf_range(0.45, 0.6), rng.randf_range(0.72, 0.86)]:
		var way := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector2(start * wide, 1.5)
		var line := PackedVector2Array([at])
		for k in 3:
			at += Vector2(way * rng.randf_range(2.0, 8.0), rng.randf_range(2.0, 4.0))
			line.append(at)
			if k == 0:
				_cracks.append(PackedVector2Array([at, at + Vector2(-way * rng.randf_range(4.0, 9.0), rng.randf_range(2.0, 5.0))]))
		_cracks.append(line)
	_bubbles.clear()
	for k in 5:
		_bubbles.append(Vector2(rng.randf_range(8.0, wide - 8.0), rng.randf_range(4.5, 8.5)))


## Cuts the slab into uneven pieces, along slanted lines from its top to its underside.
func _cut() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_box.position.x * 3.0) + 11
	var wide := _box.size.x
	var cuts: Array[Vector2] = [Vector2(1, 1)] # x at the top, x at the bottom
	var x := 1.0
	while x < wide - 17.0:
		# Never past the end: a piece that folds over itself cannot be drawn.
		x = minf(x + rng.randf_range(6.0, 21.0), wide - 4.0)
		cuts.append(Vector2(x, minf(maxf(x + rng.randf_range(-8.0, 8.0), cuts[-1].y + 3.0), wide - 4.0)))
	cuts.append(Vector2(wide - 1.0, wide - 1.0))
	_parts.clear()
	for k in cuts.size() - 1:
		var a := cuts[k]
		var b := cuts[k + 1]
		var points := PackedVector2Array([Vector2(a.x, 0), Vector2(b.x, 0)])
		if b.y - a.y > 0.5:
			points.append(Vector2(b.y, _depth(b.y)))
		if b.y - a.y > 5.0:
			var between := (a.y + b.y) * 0.5
			points.append(Vector2(between, _depth(between) + 1.0))
		points.append(Vector2(a.y, _depth(a.y)))
		var middle := Vector2((a.x + b.x + a.y + b.y) * 0.25, 5.0)
		_parts.append({"middle": middle, "shape": Transform2D(0.0, -middle) * points})


## How thick the slab is at `x`.
func _depth(x: float) -> float:
	for k in _under.size() - 1:
		if x <= _under[k + 1].x:
			return lerpf(_under[k].y, _under[k + 1].y, clampf(inverse_lerp(_under[k].x, _under[k + 1].x, x), 0.0, 1.0))
	return _under[-1].y


func _draw() -> void:
	if _is_gone:
		if _left < REGROW:
			_draw_freezing(1.0 - maxf(_left, 0.0) / REGROW)
		return
	if _left < INF:
		_draw_cracking(clampf(1.0 - _left / number("hold", HOLD), 0.0, 1.0))
		return
	_draw_whole()


## Ice grows in from both ends, piece by piece, with needles of frost feeling the way ahead.
func _draw_freezing(part: float) -> void:
	var count := _parts.size()
	for k in count:
		var order := minf(k, count - 1 - k) / maxf((count - 1) * 0.5, 1.0)
		var grown := smoothstep(order * 0.7, order * 0.7 + 0.3, part)
		if grown > 0.0:
			var at: Vector2 = _box.position + _parts[k].middle + Vector2(0, (1.0 - grown) * -4.0)
			IceShards.draw_piece(self, _parts[k].shape, at, 0.0, 0.35 + 0.65 * grown, 0.2 + 0.8 * grown, field.ice.palette)
	for side: float in [-1.0, 1.0]:
		var edge := _box.get_center().x + side * _box.size.x * 0.5 * (1.0 - part)
		FlowBlast.light(self, Vector2(edge, _box.position.y + 3.0), 16.0, Color(1.0, 0.55, 0.2, 0.8) if _is_crust else Color(0.8, 0.95, 1.0, 0.7 * (1.0 - part * 0.5)))
		for i in 5:
			var way := Vector2(-side, (i - 2) * 0.28).normalized()
			draw_line(Vector2(edge, _box.position.y + 3.0), Vector2(edge, _box.position.y + 3.0) + way * (7.0 + 5.0 * absf(sin(time * 31.0 + i * 2.0))), Color(HOT if _is_crust else Color.WHITE, 0.9), 1.1)


## The slab sags under him, its pieces grind apart, and light shows through the cracks.
func _draw_cracking(part: float) -> void:
	if part - _was_part > 0.22:
		_was_part = part
		field.ice.chips(Vector2(clampf(player.global_position.x + randf_range(-9, 9), _box.position.x, _box.end.x), _box.position.y), 3, 120.0, 3.0, _box.position.y)
	if _is_crust:
		for i in 5:
			FlowBlast.light(self, _box.position + Vector2(_box.size.x * (i + 0.5) / 5.0, 10.0), 26.0 + 14.0 * part, Color(1.0, 0.45, 0.1, 0.5 + 0.4 * part))
	for one in _parts:
		var away: float = absf(one.middle.x - _heel) / _box.size.x
		# The crack reaches each piece in turn.
		var loose := smoothstep(away * 0.9, away * 0.9 + 0.35, part)
		var near := maxf(1.0 - away * 1.7, 0.0)
		var sag := loose * (1.0 + 3.0 * near * part)
		var shake := Vector2(sin(time * 83.0 + one.middle.x), cos(time * 71.0 + one.middle.x)) * loose * (0.3 + part * 0.8)
		var tilt: float = loose * part * 0.10 * signf(_heel - one.middle.x) + sin(time * 60.0 + one.middle.x) * 0.02 * loose
		IceShards.draw_piece(self, one.shape, _box.position + one.middle + Vector2(0, sag) + shake, tilt, 1.0, 1.0 - 0.05 * loose, field.ice.palette)
	# Light runs out through the splits, forking and sinking into the ice.
	for line in _splits:
		var shown := clampf(int(line.size() * minf(part * 1.7, 1.0)) + 1, 1, line.size())
		if shown < 2:
			continue
		var points := at_of(line.slice(0, shown), _box.position + Vector2(0, part * 2.0))
		for k in points.size() - 1:
			var thin := 1.0 - 0.6 * k / line.size()
			draw_line(points[k], points[k + 1], Color(GLOW if _is_crust else EDGE, 0.9), (1.2 + (4.0 if _is_crust else 2.0) * part) * thin)
			draw_line(points[k], points[k + 1], Color(HOT if _is_crust else Color.WHITE, 0.45 + 0.35 * sin(time * 55.0 + k)), 0.9 * thin)
		if shown < line.size():
			FlowBlast.light(self, points[-1], 9.0, HOT if _is_crust else Color.WHITE)


func _draw_whole() -> void:
	_back_at += get_process_delta_time()
	if _is_crust:
		_draw_crust()
		return
	var at := _box.position
	var outline := PackedVector2Array([at + Vector2(_box.size.x - 1.0, 0), at + Vector2(1, 0)])
	for low in _under:
		outline.append(at + low)
	# See-through toward the bottom, where it meets the water.
	var shades := PackedColorArray()
	for point in outline:
		shades.append(Color(0.92, 0.99, 1.0, 0.97).lerp(Color(0.36, 0.72, 0.94, 0.72), clampf((point.y - at.y) / 12.0, 0.0, 1.0)))
	draw_polygon(outline, shades)
	# Facets inside, each catching a different light.
	for k in _parts.size():
		var gleam := 0.10 + 0.13 * sin(time * 0.9 + k * 1.9 + at.x)
		if gleam > 0.02:
			draw_colored_polygon(Transform2D(0.0, at + _parts[k].middle) * _parts[k].shape, Color(1, 1, 1, gleam))
	var rim := outline.slice(1)
	rim.append(outline[0])
	draw_polyline(rim, EDGE, 1.5)
	# The water laps at its underside.
	if _is_wet:
		for k in _under.size() - 1:
			var lap := sin(time * 2.6 + _under[k].x * 0.13 + at.x)
			draw_line(at + _under[k] + Vector2(0, 2.0 + lap), at + _under[k + 1] + Vector2(0, 2.0 + lap), Color(0.75, 0.95, 1.0, 0.28 + 0.2 * lap), 1.2)
	for k in _bubbles.size():
		var rise := fposmod(time * 0.16 + k * 0.23, 1.0)
		draw_circle(at + _bubbles[k] + Vector2(sin(time * 2.0 + k) * 1.2, 2.0 - rise * 4.0), 0.8 + 0.5 * rise, Color(1, 1, 1, 0.8 * sin(PI * rise)))
	for line in _cracks:
		draw_polyline(at_of(line, at + Vector2(0.8, 0.8)), Color(1, 1, 1, 0.55), 1.0)
		draw_polyline(at_of(line, at), Color(EDGE, 0.75), 1.0)
	# Snow along the top in uneven drifts.
	draw_line(at + Vector2(1, 1), at + Vector2(_box.size.x - 1.0, 1), Color.WHITE, 2.5)
	for k in _bubbles.size():
		var x: float = _bubbles[k].x
		draw_colored_polygon(PackedVector2Array([at + Vector2(maxf(x - 8.0, 1.0), 1), at + Vector2(x - 2.0, -1.2 - k % 2 * 0.7), at + Vector2(x + 3.0, -1.0), at + Vector2(minf(x + 8.0, _box.size.x - 1.0), 1), at + Vector2(x, 4.0)]), Color.WHITE)
	# A band of light runs over it, and flashes hard when it has just frozen over.
	var glint := fposmod(time * 70.0 + at.x, 260.0)
	if glint < _box.size.x - 14.0:
		draw_colored_polygon(PackedVector2Array([at + Vector2(glint + 5.0, 1), at + Vector2(glint + 11.0, 1), at + Vector2(glint + 7.0, 6), at + Vector2(glint + 1.0, 6)]), Color(1, 1, 1, 0.85))
	if _back_at < 0.35:
		draw_colored_polygon(outline, Color(1, 1, 1, 0.9 * (1.0 - _back_at / 0.35)))


## Dark plates riding on fire. The seams breathe, and what is still liquid drips from underneath.
func _draw_crust() -> void:
	var at := _box.position
	var wide := _box.size.x
	var beat := 0.5 + 0.5 * sin(time * 2.2 + at.x * 0.01)
	for i in 5:
		FlowBlast.light(self, at + Vector2(wide * (i + 0.5) / 5.0, 11.0), 24.0 + 4.0 * beat, Color(1.0, 0.40, 0.08, 0.38 + 0.18 * beat))
	var body := PackedVector2Array([at + Vector2(wide - 1.0, 1), at + Vector2(1, 1)])
	for low in _under:
		body.append(at + low + Vector2(0, 1.5))
	var shades := PackedColorArray()
	for spot in body:
		shades.append(GLOW.lerp(HOT, clampf((spot.y - at.y) / 14.0, 0.0, 1.0) * (0.55 + 0.45 * beat)))
	draw_polygon(body, shades)
	# Plates, each a little smaller than its place, so the fire shows between them.
	for k in _parts.size():
		var float_ := sin(time * 1.6 + k * 1.7) * 0.5
		var place := Transform2D(0.0, Vector2(0.90, 0.80), 0.0, at + _parts[k].middle + Vector2(0, float_ - 0.9))
		var plate: PackedVector2Array = place * (_parts[k].shape as PackedVector2Array)
		draw_colored_polygon(plate, Color("3a2026").lerp(Color("54302f"), 0.5 + 0.5 * sin(k * 2.7)))
		plate.append(plate[0])
		draw_polyline(plate, Color("1c0c12"), 1.2)
		draw_line(plate[0] + Vector2(1, 1), plate[1] + Vector2(-1, 1), Color("b07a68"), 1.5)
		# Small cracks in the plate itself flicker.
		var middle: Vector2 = at + _parts[k].middle
		draw_line(middle + Vector2(-2.5, -1.5), middle + Vector2(1.5, 2.0), Color(GLOW, 0.35 + 0.5 * absf(sin(time * 1.9 + k * 1.3))), 1.1)
	for i in 3:
		var clock := time * 0.55 + i * 0.37 + at.x * 0.003
		var part := fposmod(clock, 1.0)
		var x := wide * (0.15 + 0.7 * fposmod(sin(i * 5.1 + floorf(clock) * 3.7) * 9.7, 1.0))
		var root := at + Vector2(x, _depth(x) + 1.0)
		var fall := maxf(part - 0.55, 0.0) / 0.45
		var tip := root + Vector2(0, 7.0 * minf(part / 0.55, 1.0) + 52.0 * fall * fall)
		if fall <= 0.0:
			draw_line(root, tip, GLOW, 2.6)
		draw_circle(tip, 2.4 * (1.0 - 0.4 * fall), Color(HOT, 1.0 - fall * fall))
	MagmaArt.draw_sparks(self, Rect2(at, Vector2(wide, 4)), time, 34.0, 16.0)
	if _back_at < 0.35:
		draw_colored_polygon(body, Color(HOT, 0.9 * (1.0 - _back_at / 0.35)))


static func at_of(line: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, at) * line
