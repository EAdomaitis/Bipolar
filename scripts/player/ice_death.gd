class_name IceDeath
extends Node2D
## How Kelvin freezes to death: frost climbs him, crystals burst out and lock him in, the ice cracks, and he shatters
## into pieces that carry his own picture. Visual only. It has to fit in MovementRoom.DEATH_TIME.

signal broke(at: Vector2)

const FROST_TIME := 0.2
const LOCK_AT := 0.27
const CRACK_AT := 0.38
const BREAK_AT := 0.6
const CRACK := Color("0b2352")
## Half the size of the ice around him, and its middle above his feet.
const SHELL := Vector2(19, 30)
const HEART := Vector2(0, -25)
const CORNERS := 11
## How his picture is cut up: columns and rows.
const CUTS := Vector2i(5, 5)
const CUT_AREA := Rect2(22, 0, 84, 106)

var is_on := false
var _sheet: Texture2D
var _frame := 0
var _feet := Vector2.ZERO
var _side := 1.0
var _lean := 0.0
var _on_floor := false
var _age := 0.0
var _time := 0.0
var _locked := false
var _broken := false
var _shell := PackedVector2Array()
var _crystals: Array[Dictionary] = []
var _cracks: Array[PackedVector2Array] = []
var _bits: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _ice := IceShards.new()
var _snow := Snowflakes.new()


func _init() -> void:
	add_child(_ice)
	add_child(_snow)


## Freezes the picture he was in. `picked` comes from KelvinSprites.frame_for.
func start(sheet: Texture2D, picked: Array, feet: Vector2, side: float, lean: float, on_floor: bool) -> void:
	_sheet = sheet
	_frame = picked[1]
	_feet = feet
	_side = side
	_lean = lean
	_on_floor = on_floor
	_age = 0.0
	_locked = false
	_broken = false
	is_on = true
	_rng.seed = int(absf(feet.x) * 7.0 + absf(feet.y))
	_grow_shell()
	_grow_crystals()
	_grow_cracks()
	queue_redraw()


## He is back. Pieces already flying melt quickly, so nothing hides him.
func stop() -> void:
	for bit in _bits:
		bit.life = minf(bit.life, bit.age + 0.3)
	is_on = false
	queue_redraw()


func _grow_shell() -> void:
	_shell.clear()
	for i in CORNERS:
		var way := Vector2.from_angle(TAU * (i + _rng.randf_range(-0.22, 0.22)) / CORNERS - PI * 0.5)
		var at := HEART + way * SHELL * _rng.randf_range(0.9, 1.14)
		if _on_floor:
			at.y = minf(at.y, 0.0)
		_shell.append(at)


func _grow_crystals() -> void:
	_crystals.clear()
	# On the ground they stand up around his feet. In the air they point every way.
	var count := 12
	for i in count:
		var is_front := i % 3 == 0
		var from := Vector2.ZERO
		var way := Vector2.UP
		if _on_floor and i < 9:
			var across := lerpf(-1.0, 1.0, (i + _rng.randf_range(0.1, 0.9)) / 9.0)
			from = Vector2(across * 21.0, 2.0)
			way = Vector2.UP.rotated(across * 0.85 + _rng.randf_range(-0.12, 0.12))
		else:
			way = Vector2.from_angle(TAU * i / count + _rng.randf_range(-0.2, 0.2) if not _on_floor else -PI * 0.5 + (i - 10) * 0.95)
			from = HEART + way * SHELL * 0.72
		var long := _rng.randf_range(15.0, 25.0) * (0.62 if is_front else 1.0) + (6.0 if i % 4 == 1 else 0.0)
		_crystals.append({"from": from, "way": way, "long": long, "fat": long * 0.17 + 1.2, "front": is_front, "at": 0.05 + 0.17 * i / count})


func _grow_cracks() -> void:
	_cracks.clear()
	for i in 6:
		var spot := HEART + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3))
		var way := Vector2.from_angle(TAU * (i + _rng.randf_range(-0.3, 0.3)) / 6.0)
		var line := PackedVector2Array([spot])
		for k in 5:
			spot += way.rotated(_rng.randf_range(-0.75, 0.75)) * SHELL * 0.21
			line.append(spot)
		_cracks.append(line)


func _process(delta: float) -> void:
	_time += delta
	for bit in _bits:
		bit.age += delta
		bit.velocity.y += IceShards.PULL * delta
		bit.at += bit.velocity * delta
		bit.turn += bit.spin * delta
		if bit.at.y > bit.ground - 3.0 and bit.velocity.y > 0.0:
			bit.at.y = bit.ground - 3.0
			bit.velocity *= Vector2(0.55, -0.32)
			bit.spin *= 0.5
	if not _bits.is_empty():
		_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
		queue_redraw()
	if not is_on:
		return
	_age += delta
	if _age < LOCK_AT and _rng.randf() < delta * 40.0:
		var edge := _feet + Vector2(_rng.randf_range(-12, 12), -50.0 * _age / FROST_TIME)
		_snow.add(edge, Vector2(_rng.randf_range(-30, 30), -20), 0.6, _rng.randf_range(5, 9))
	if _age >= LOCK_AT and not _locked:
		_locked = true
		_ice.puff(_feet + Vector2(0, -4), 7, 100.0, 9.0)
		_ice.chips(_feet + HEART, 7, 190.0, 3.4, _feet.y if _on_floor else INF, Vector2(14, 20))
	if _age >= BREAK_AT and not _broken:
		_shatter()
	queue_redraw()


func _shatter() -> void:
	_broken = true
	var ground := _feet.y if _on_floor else INF
	var heart := _feet + HEART
	var cut := CUT_AREA.size / Vector2(CUTS)
	# The corners inside are shared, so the pieces fit together until they fly.
	var corners := {}
	for y in CUTS.y + 1:
		for x in CUTS.x + 1:
			var loose := Vector2(float(x > 0 and x < CUTS.x), float(y > 0 and y < CUTS.y)) * 0.46
			corners[Vector2i(x, y)] = CUT_AREA.position + (Vector2(x, y) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * loose) * cut
	var pose := _pose()
	var image := _sheet.get_image()
	if image.is_compressed():
		image.decompress()
	for y in CUTS.y:
		for x in CUTS.x:
			var a: Vector2 = corners[Vector2i(x, y)]
			var b: Vector2 = corners[Vector2i(x + 1, y)]
			var c: Vector2 = corners[Vector2i(x + 1, y + 1)]
			var d: Vector2 = corners[Vector2i(x, y + 1)]
			# Two shards out of each cut, split either way.
			for from: Array in ([[a, b, c], [a, c, d]] if _rng.randf() < 0.5 else [[a, b, d], [b, c, d]]):
				_add_bit(from, pose, image, ground)
	_ice.chips(heart, 26, 330.0, 5.5, ground, Vector2(12, 24))
	_ice.puff(heart, 10, 150.0, 14.0)
	_snow.burst(heart, 12, 280.0, 9.0)
	broke.emit(heart)


## Only pieces with some of him in them.
func _add_bit(from: Array, pose: Transform2D, image: Image, ground: float) -> void:
	var middle: Vector2 = (from[0] + from[1] + from[2]) / 3.0
	var filled := 0
	for spot: Vector2 in [middle, (from[0] + middle) * 0.5, (from[1] + middle) * 0.5, (from[2] + middle) * 0.5]:
		var pixel := Vector2i(spot + Vector2(KelvinSprites.CELL.x * _frame, 0)).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
		filled += int(image.get_pixelv(pixel).a > 0.3)
	if filled < 2:
		return
	var at := pose * (middle - KelvinSprites.FOOT)
	var shape := PackedVector2Array()
	var spots := PackedVector2Array()
	for corner: Vector2 in from:
		shape.append(pose.basis_xform(corner - middle))
		spots.append((corner + Vector2(KelvinSprites.CELL.x * _frame, 0)) / _sheet.get_size())
	var out := (at - _feet - HEART).normalized()
	_bits.append({"shape": shape, "spots": spots, "sheet": _sheet, "at": at, "turn": 0.0, "spin": _rng.randf_range(-13, 13), "ground": ground,
			"velocity": out * _rng.randf_range(80, 250) + Vector2(0, -_rng.randf_range(50, 200)), "age": 0.0, "life": _rng.randf_range(0.65, 1.0)})


## From a point in his picture, measured from his feet, to the world.
func _pose() -> Transform2D:
	return Transform2D(_lean, Vector2(_side, 1) * KelvinSprites.SCALE, 0.0, _feet + _shiver())


func _shiver() -> Vector2:
	if _age < LOCK_AT:
		return Vector2(sin(_time * 95.0) * 0.7, 0)
	var worn := clampf((_age - CRACK_AT) / (BREAK_AT - CRACK_AT), 0.0, 1.0)
	return Vector2(sin(_time * 110.0) * 1.7, cos(_time * 83.0) * 0.6) * worn * worn


func _draw() -> void:
	for bit in _bits:
		_draw_bit(bit)
	if not is_on:
		return
	if _broken:
		# One white star where he stood, gone at once.
		var gone := (_age - BREAK_AT) / 0.13
		if gone < 0.95:
			var heart := _feet + HEART
			FlowBlast.light(self, heart, 46.0 + 20.0 * gone, Color(0.8, 0.95, 1.0, 0.7 * (1.0 - gone)))
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				var wide := way.orthogonal() * 3.0 * (1.0 - gone)
				draw_colored_polygon(PackedVector2Array([heart + wide, heart + way * (34.0 + 40.0 * gone) * (1.0 if i % 2 else 0.6), heart - wide]), Color(1, 1, 1, 1.0 - gone))
		return
	var at := _feet + _shiver()
	var flash := clampf(1.0 - absf(_age - LOCK_AT) / 0.09, 0.0, 1.0)
	FlowBlast.light(self, at + HEART, 48.0 + 26.0 * flash, Color(0.4, 0.8, 1.0, minf(_age / LOCK_AT, 1.0) * 0.3 + flash * 0.4))
	_draw_crystals(at, false, flash)
	_draw_depth(at)
	_draw_him()
	_draw_shell(at, flash)
	_draw_crystals(at, true, flash)
	_draw_cracks(at)


## His picture, turning to pale ice from his boots up behind a ragged white line.
func _draw_him() -> void:
	draw_set_transform_matrix(_pose())
	var line := lerpf(KelvinSprites.FOOT.y + 6.0, -12.0, _age / FROST_TIME)
	# His own light goes out once he is locked in.
	var dim := smoothstep(LOCK_AT, BREAK_AT, _age)
	var iced := Color(0.95, 1.25, 1.5).lerp(Color(0.6, 0.86, 1.2), dim)
	var x := 0.0
	while x < KelvinSprites.CELL.x:
		var edge := clampf(roundf(line + (absf(fmod(x, 20.0) - 10.0) - 5.0) * 3.0), 0.0, KelvinSprites.CELL.y)
		_strip(x, 0.0, edge, Color.WHITE)
		_strip(x, edge, minf(edge + 8.0, KelvinSprites.CELL.y), Color(3.5, 3.5, 3.5))
		_strip(x, edge + 8.0, KelvinSprites.CELL.y, iced)
		x += KelvinSprites.STRIP
	draw_set_transform(Vector2.ZERO)


func _strip(left: float, top: float, bottom: float, tint: Color) -> void:
	if bottom > top:
		draw_texture_rect_region(_sheet, Rect2(-KelvinSprites.FOOT + Vector2(left, top), Vector2(KelvinSprites.STRIP, bottom - top)),
				Rect2(KelvinSprites.CELL.x * _frame + left, top, KelvinSprites.STRIP, bottom - top), tint)


## Deep blue ice behind him, so he stands out inside it.
func _draw_depth(at: Vector2) -> void:
	var come := smoothstep(0.1, LOCK_AT, _age)
	if come <= 0.2:
		return
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	for corner in _shell:
		points.append(at + HEART + (corner - HEART) * come)
		shades.append(Color(Color("1a4fa6").lerp(Color("0a1f5c"), clampf(-corner.y / 55.0, 0.0, 1.0)), 0.88))
	draw_polygon(points, shades)


## Clear ice in facets. The low ones form first, and the light comes from above on the left.
func _draw_shell(at: Vector2, flash: float) -> void:
	var middle := HEART + Vector2(-3, -5)
	for i in CORNERS:
		var a := _shell[i]
		var b := _shell[(i + 1) % CORNERS]
		var come := clampf((_age - 0.08 + ((a.y + b.y) * 0.5 / 60.0) * 0.12) / 0.09, 0.0, 1.0)
		if come <= 0.2 or absf((a - middle).cross(b - middle)) < 4.0:
			continue
		var over := 1.0 + 0.14 * sin(come * PI)
		var facet := PackedVector2Array([at + middle, at + middle + (a - middle) * come * over, at + middle + (b - middle) * come * over])
		var out := ((a + b) * 0.5 - middle).normalized()
		var lit := out.dot(Vector2(-0.5, -0.86)) * 0.5 + 0.5
		var deep := Color("2f7fd6").lerp(Color("dff7ff"), lit)
		draw_polygon(facet, PackedColorArray([Color(deep, 0.02 + flash * 0.4), Color(deep, 0.3 + flash * 0.4), Color(deep, 0.3 + flash * 0.4)]))
		draw_line(facet[0].lerp(facet[1], 0.35), facet[1], Color(1, 1, 1, 0.3 * come), 0.8)
		draw_line(facet[1], facet[2], Color(0.04, 0.10, 0.34, come), 2.6)
		draw_line(facet[1], facet[2], Color(Color("7cc6ff").lerp(Color.WHITE, lit), come), 1.3)
	# A gleam runs over it once.
	var run := (_age - LOCK_AT) / 0.16
	if run > 0.0 and run < 1.0:
		var y := lerpf(-46.0, -8.0, run)
		for band: Vector2 in [Vector2(0, 5), Vector2(8, 1.6)]:
			var reach := SHELL.x * 0.8 * sqrt(maxf(1.0 - pow((y + band.x - HEART.y) / SHELL.y, 2.0), 0.05))
			draw_colored_polygon(PackedVector2Array([at + Vector2(-reach, y + band.x + 5), at + Vector2(reach, y + band.x - 5), at + Vector2(reach, y + band.x - 5 + band.y), at + Vector2(-reach, y + band.x + 5 + band.y)]), Color(1, 1, 1, 0.6 * sin(PI * run)))


func _draw_crystals(at: Vector2, front: bool, flash: float) -> void:
	for one in _crystals:
		var come := clampf((_age - one.at) / 0.1, 0.0, 1.0)
		if one.front != front or come < 0.25:
			continue
		# Out fast, a little too far, and back.
		var size := sin(come * PI * 0.5) + 0.22 * sin(come * PI)
		FlowBlast.crystal(self, at + one.from, one.way, one.long * size, one.fat * minf(size, 1.0), 1.0, maxf(1.0 - come, flash))


func _draw_cracks(at: Vector2) -> void:
	var worn := (_age - CRACK_AT) / (BREAK_AT - CRACK_AT - 0.04)
	if worn <= 0.0:
		return
	for line in _cracks:
		var shown := mini(2 + int(worn * 5.0), line.size())
		var points := Transform2D(0.0, at) * line.slice(0, shown)
		draw_polyline(points, CRACK, 1.6 + worn)
		draw_polyline(Transform2D(0.0, Vector2(0.8, 0.8)) * points, Color(1, 1, 1, 0.8), 0.8)
	# Light breaks out through them just before it goes.
	FlowBlast.light(self, at + HEART, 8.0 + 24.0 * worn, Color(0.85, 0.97, 1.0, 0.6 * worn * worn * worn))


## A piece of him inside a piece of ice.
func _draw_bit(bit: Dictionary) -> void:
	var fade := minf((bit.life - bit.age) / 0.35, 1.0)
	IceShards.draw_piece(self, bit.shape, bit.at, bit.turn, fade * 0.8, 1.35)
	if absf((bit.shape[1] - bit.shape[0]).cross(bit.shape[2] - bit.shape[0])) < 2.0:
		return
	draw_set_transform(bit.at, bit.turn)
	draw_colored_polygon(bit.shape, Color(0.8, 1.05, 1.3, fade), bit.spots, bit.sheet)
	draw_set_transform(Vector2.ZERO)
