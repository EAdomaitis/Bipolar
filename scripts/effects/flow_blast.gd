class_name FlowBlast
extends Node2D
## Flow State's charged shot: a spinning heart of energy with ribbons winding round it, violet fire streaming off, waves
## of air left behind, and lightning that jumps to whatever is near. It gathers, leaves, flies and lands. Visual only.

const SHEET := preload("res://art/sprites/flow_blast.png")
const CELL := Vector2(176, 128)
## The middle of every round picture in the sheet.
const HEART := Vector2(108, 64)
## Pictures in the sheet.
const SPIN := 5
const STAR := 6
const CRESCENTS := 7
const VIOLET := Color("9a3bff")
const PINK := Color("f08cff")
const WHITE := Color("fff2ff")
const RIBBONS := 3
const RIBBON_STEPS := 24
const RIBBON_STEP := 5.0
## How far apart the waves it leaves in the air are.
const WAVE_EVERY := 42.0
const WAVE_LIFE := 0.42
const FIRE_EVERY := 5.0
const LAND_LIFE := 0.5
const MAX_SPARKS := 160
const FLARE_LIFE := 0.26

static var _glow: GradientTexture2D

var plasma := Flames.new()
var _bolts := {}
var _waves: Array[Dictionary] = []
var _landings: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _time := 0.0
var _fed := 0.0
var _flare_age := FLARE_LIFE
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 73
	plasma.make_violet()
	plasma.show_behind_parent = true
	add_child(plasma)


## A soft round light.
static func glow() -> GradientTexture2D:
	if _glow == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


static func light(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(glow(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


func clear() -> void:
	plasma.clear()
	_bolts.clear()
	_waves.clear()
	_landings.clear()
	_sparks.clear()
	queue_redraw()


func leave(at: Vector2, way: float) -> void:
	for i in 26:
		plasma.add(at + Vector2(0, _rng.randf_range(-6, 6)), Vector2(way * _rng.randf_range(80, 460), _rng.randf_range(-210, 210)), _rng.randf_range(0.16, 0.42), _rng.randf_range(16, 34), 20.0)
	# What is thrown back past him.
	for i in 10:
		plasma.add(at, Vector2(-way * _rng.randf_range(90, 260), _rng.randf_range(-150, 40)), _rng.randf_range(0.15, 0.3), _rng.randf_range(10, 20), 20.0)
	for i in 3:
		_waves.append({"at": at + Vector2(way * i * 13.0, 0), "age": -i * 0.05, "size": 1.5 - i * 0.25})
	_landings.append({"at": at + Vector2(way * 9.0, 0), "age": 0.0, "turn": 0.0, "size": 0.5, "is_flash": true})
	_scatter(at, Vector2(way, 0), 12, 0.9)


func land(at: Vector2, way: Vector2, is_wall: bool) -> void:
	_landings.append({"at": at, "age": 0.0, "turn": _rng.randf() * TAU, "size": 1.25 if is_wall else 0.95, "is_flash": false})
	plasma.burst(at, 34 if is_wall else 20, 300.0, 34.0)
	for i in 2:
		_waves.append({"at": at, "age": -i * 0.06, "size": 2.0 - i * 0.6, "is_round": true})
	_scatter(at, -way if is_wall else way, 22 if is_wall else 12, 1.35 if is_wall else 0.7)


func _scatter(at: Vector2, way: Vector2, count: int, spread: float) -> void:
	for i in count:
		if _sparks.size() < MAX_SPARKS:
			_sparks.append({"at": at, "velocity": way.rotated(_rng.randf_range(-spread, spread)) * _rng.randf_range(120, 430), "age": 0.0, "life": _rng.randf_range(0.25, 0.6), "size": _rng.randf_range(1.2, 2.6)})


## Keeps up with every charged shot in the air.
func follow(shots: Array, step: float) -> void:
	_time += step
	_flare_age += step
	var flying := {}
	for shot: CombatField.Shot in shots:
		if shot.kind != CombatField.Kind.BOLT or shot.is_over:
			continue
		flying[shot] = true
		var at: Vector2 = shot.shown_at()
		if not _bolts.has(shot):
			_bolts[shot] = {"from": at, "wave": 0.0}
		var known: Dictionary = _bolts[shot]
		var gone: float = known.from.distance_to(at)
		# Fire is laid along the whole way, so it streams instead of puffing.
		var far := 0.0
		while far + FIRE_EVERY <= gone:
			far += FIRE_EVERY
			var spot: Vector2 = known.from.move_toward(at, far)
			var off := sin((shot.flown + far) * 0.09) * 8.0
			plasma.add(spot - shot.way * 5.0 + Vector2(0, off + _rng.randf_range(-3, 3)), shot.way * _rng.randf_range(60, 190) + Vector2(0, off * 7.0), _rng.randf_range(0.14, 0.36), _rng.randf_range(15, 31), 30.0)
		known.from = known.from.move_toward(at, far)
		known.wave += gone
		if known.wave >= WAVE_EVERY:
			known.wave = fmod(known.wave, WAVE_EVERY)
			_waves.append({"at": at - shot.way * 10.0, "age": 0.0, "size": 1.0})
		if _rng.randf() < step * 46.0:
			_scatter(at - shot.way * 8.0 + Vector2(0, _rng.randf_range(-12, 12)), -shot.way, 1, 0.7)
	for shot: Variant in _bolts.keys():
		if not flying.has(shot):
			_bolts.erase(shot)
	for wave in _waves:
		wave.age += step
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w.age < WAVE_LIFE)
	for landing in _landings:
		landing.age += step
	_landings = _landings.filter(func(l: Dictionary) -> bool: return l.age < LAND_LIFE)
	for spark in _sparks:
		spark.age += step
		spark.velocity *= exp(-2.6 * step)
		spark.velocity.y += 260.0 * step
		spark.at += spark.velocity * step
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.age < s.life)
	queue_redraw()


func _draw() -> void:
	for wave in _waves:
		_draw_wave(wave)
	for shot: CombatField.Shot in _bolts:
		_draw_bolt(shot.shown_at(), shot.way.x, shot.flown)
	for landing in _landings:
		_draw_landing(landing)
	for spark in _sparks:
		var part: float = spark.age / spark.life
		draw_line(spark.at, spark.at - spark.velocity * 0.05, Color(WHITE.lerp(VIOLET, part), 1.0 - part * part), spark.size * (1.0 - part * 0.6))


func _draw_bolt(at: Vector2, way: float, flown: float) -> void:
	var beat := sin(_time * 34.0)
	light(self, at, 74.0 + beat * 5.0, Color(VIOLET, 0.55))
	light(self, at, 36.0, Color(PINK, 0.7))
	_draw_ribbons(at, way, flown, false)
	# Two whirls turning against each other, so it never looks like one picture.
	_picture(SPIN, at, 0.78 + 0.05 * beat, _time * 25.0 * way, Color.WHITE)
	_picture(SPIN, at, 0.46 - 0.04 * beat, -_time * 37.0 * way, Color(1.5, 1.3, 1.6, 0.9))
	_draw_ribbons(at, way, flown, true)
	# Pressed air piling up in front, wave after wave.
	for i in 3:
		var part := fposmod(_time * 6.5 + i / 3.0, 1.0)
		var reach := 21.0 + part * 11.0
		var half := 1.15 - part * 0.35
		var middle := 0.0 if way > 0.0 else PI
		var points := PackedVector2Array()
		for k in 15:
			var angle := middle + lerpf(-half, half, k / 14.0)
			points.append(at + Vector2.from_angle(angle) * Vector2(reach, reach * 1.05))
		for k in 14:
			var thick := sin(PI * (k + 0.5) / 14.0)
			draw_line(points[k], points[k + 1], Color(WHITE.lerp(PINK, part), (1.0 - part) * thick), 3.6 * thick * (1.0 - part * 0.5))
	light(self, at, 13.0 + beat * 2.0, WHITE)
	draw_circle(at, 4.6 + beat, Color.WHITE)
	_draw_lightning(at, 3, 34.0, 1.0)


## Ribbons wind round its path like the threads of a screw. Half of each passes behind it.
func _draw_ribbons(at: Vector2, way: float, flown: float, is_front: bool) -> void:
	for ribbon in RIBBONS:
		var last := Vector2.ZERO
		for k in RIBBON_STEPS + 1:
			var back := k * RIBBON_STEP
			if back > flown + 6.0:
				break
			var part := k / float(RIBBON_STEPS)
			var angle := _time * 30.0 - k * 0.46 + TAU * ribbon / RIBBONS
			var wide := (7.0 + 11.0 * sin(minf(part * 3.0, 1.0) * PI * 0.5)) * pow(1.0 - part, 0.55)
			var spot := at + Vector2(-way * back, sin(angle) * wide)
			var near := cos(angle)
			if k > 0 and (near > 0.0) == is_front:
				var color := VIOLET.lerp(PINK, 0.5 + 0.5 * near).lerp(WHITE, maxf(near, 0.0) * (1.0 - part) * 0.8)
				draw_line(last, spot, Color(color, (1.0 - part) * (0.95 if is_front else 0.6)), (1.0 - part) * (3.4 if is_front else 2.2) + 0.7)
			last = spot


## Forked lightning, thrown anew many times a second.
func _draw_lightning(at: Vector2, count: int, reach: float, strength: float, canvas: CanvasItem = self, color := VIOLET) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(_time * 26.0) * 7919 + int(at.y)
	for i in count:
		var way := Vector2.from_angle(dice.randf() * TAU)
		var spot := at + way * 9.0
		var points := PackedVector2Array([spot])
		var long := reach * dice.randf_range(0.6, 1.15)
		for k in 5:
			spot += way * long / 5.0 + way.orthogonal() * dice.randf_range(-6.0, 6.0)
			points.append(spot)
		canvas.draw_polyline(points, Color(color, 0.55 * strength), 3.4)
		canvas.draw_polyline(points, Color(WHITE, 0.95 * strength), 1.1)


func _draw_wave(wave: Dictionary) -> void:
	if wave.age < 0.0:
		return
	var part: float = wave.age / WAVE_LIFE
	var open := 1.0 - pow(1.0 - part, 3.0)
	var size: Vector2 = (Vector2(40, 40) if wave.get("is_round", false) else Vector2(9, 25)) * open * float(wave.size)
	var points := PackedVector2Array()
	for k in 33:
		points.append(wave.at + Vector2.from_angle(TAU * k / 32.0) * size)
	draw_polyline(points, Color(VIOLET, (1.0 - part) * 0.4), 5.0 * (1.0 - part) + 0.5)
	draw_polyline(points, Color(PINK.lerp(WHITE, 1.0 - part), (1.0 - part) * 0.75), 2.0 * (1.0 - part) + 0.5)


## A white star, then crescents thrown apart, with light and lightning hanging on after them.
func _draw_landing(landing: Dictionary) -> void:
	var part: float = landing.age / LAND_LIFE
	var at: Vector2 = landing.at
	var size: float = landing.size
	light(self, at, 120.0 * size * (0.6 + part), Color(VIOLET, 0.8 * (1.0 - part)))
	light(self, at, 60.0 * size, Color(WHITE, pow(1.0 - part, 3.0)))
	if landing.is_flash:
		# Thin rays, so the burst never hides him.
		for i in 9:
			var way := Vector2.from_angle(TAU * i / 9.0 + 0.3)
			var far := (18.0 + 13.0 * absf(sin(i * 2.7))) * sqrt(part) * 1.6
			draw_line(at + way * far * 0.5, at + way * far, Color(WHITE, pow(1.0 - part, 2.0)), 2.4 * (1.0 - part))
	elif part < 0.22:
		_picture(STAR, at, size * (0.8 + part * 3.2), landing.turn, Color.WHITE)
	else:
		var late := (part - 0.22) / 0.78
		_picture(CRESCENTS, at, size * (0.85 + late * 1.1), landing.turn + late * 1.6, Color(1, 1, 1, 1.0 - late * late))
		_picture(CRESCENTS, at, size * (0.5 + late * 0.7), -landing.turn - late * 2.4, Color(1.4, 1.2, 1.5, 0.8 * (1.0 - late)))
	if not landing.is_flash and part < 0.8:
		_draw_lightning(at, 5, 58.0 * size, 1.0 - part)


## How many pieces a charge is built from. Each one arrives and locks in, so how full it is can be read at a glance.
const PIECES := {KelvinState.ICE: 6, KelvinState.FIRE: 7, KelvinState.FLOW: 5}


func flare() -> void:
	_flare_age = 0.0


## The charge at his hand is built piece by piece from what his state is made of: ice shards that lock into a star,
## fire that catches tongue by tongue, or comets that fall into orbit. Once it is full it comes alive.
func draw_charge(canvas: CanvasItem, at: Vector2, charge: float, side: float, state := KelvinState.FLOW) -> void:
	var color: Color = KelvinState.COLORS[state]
	var is_ready := charge >= 1.0
	var beat := sin(_time * 32.0)
	light(canvas, at, 18.0 + 34.0 * charge + (beat * 5.0 if is_ready else 0.0), Color(color, 0.3 + 0.4 * charge))
	match state:
		KelvinState.ICE:
			_ice_star(canvas, at, charge, side)
		KelvinState.FIRE:
			_sun(canvas, at, charge, side)
		_:
			_orbits(canvas, at, charge, side)
	if is_ready:
		_draw_lightning(at, 2, 30.0, 0.8, canvas, color)
	if _flare_age < FLARE_LIFE:
		# Four long rays, there and gone.
		var part := _flare_age / FLARE_LIFE
		light(canvas, at, 46.0 * (1.0 - part), Color(WHITE, 0.9 * (1.0 - part)))
		for i in 4:
			var way := Vector2.from_angle(PI * 0.5 * i)
			var out := way.orthogonal() * 3.4 * (1.0 - part)
			var tip := at + way * (44.0 if i % 2 == 0 else 28.0) * (0.5 + 0.5 * sqrt(part))
			if out.length() > 0.3:
				canvas.draw_colored_polygon(PackedVector2Array([at + out, tip, at - out]), Color(1, 1, 1, 1.0 - part * part))


## How far piece `i` of `count` has come: 0 not started, 1 in place.
func _come(charge: float, i: int, count: int) -> float:
	return clampf((charge * (count + 0.6) - i) / 1.6, 0.0, 1.0)


## A crystal with a lit side and a dark side. `fat` is half its width.
static func crystal(canvas: CanvasItem, from: Vector2, way: Vector2, long: float, fat: float, fade := 1.0, flash := 0.0) -> void:
	var out := way.orthogonal() * fat
	var tip := from + way * long
	var neck := from + way * long * 0.38
	var rim := PackedVector2Array([from - way * 1.4, neck + out * 1.35, tip + way * 1.8, neck - out * 1.35])
	canvas.draw_colored_polygon(rim, Color(0.04, 0.10, 0.34, fade))
	# The light comes from above, whichever way it has turned.
	var lit := Color("e4f8ff").lerp(Color.WHITE, flash)
	var dark := Color("3f8fe8").lerp(Color.WHITE, flash)
	var above := 1.0 if out.y < 0.0 else -1.0
	canvas.draw_colored_polygon(PackedVector2Array([from, neck + out * above, tip]), Color(lit, fade))
	canvas.draw_colored_polygon(PackedVector2Array([from, neck - out * above, tip]), Color(dark, fade))


func _ice_star(canvas: CanvasItem, at: Vector2, charge: float, side: float) -> void:
	var count: int = PIECES[KelvinState.ICE]
	var is_ready := charge >= 1.0
	var turn := (_time * (5.0 if is_ready else 0.9) + charge * 1.6) * side
	for i in count:
		var come := _come(charge, i, count)
		if come <= 0.0:
			continue
		# It falls in turning, point first, and snaps into its place.
		var eased := come * come * come
		var way := Vector2.from_angle(turn + TAU * i / count + (1.0 - eased) * 1.5 * side)
		var snap := clampf(1.0 - absf(come - 0.96) / 0.2, 0.0, 1.0)
		var far := lerpf(34.0, 4.5, eased)
		var long := lerpf(6.0, 13.5, eased) + 4.0 * snap
		if come < 0.95:
			canvas.draw_line(at + way * (far + long), at + way.rotated(0.3 * side) * (far + long + 13.0), Color(0.7, 0.92, 1.0, 0.5 * come), 1.4)
		crystal(canvas, at + way * far, way, long, 3.4, minf(come * 3.0, 1.0), snap)
		if come >= 1.0:
			# Side needles, so that whole it is a snowflake.
			for lean: float in [-0.75, 0.75]:
				var branch := way.rotated(lean)
				canvas.draw_line(at + way * 10.0, at + way * 10.0 + branch * 5.5, Color(0.9, 0.98, 1.0, 0.95), 1.5)
	if is_ready:
		for i in count:
			var way := Vector2.from_angle(-turn * 0.6 + TAU * (i + 0.5) / count)
			crystal(canvas, at + way * 5.0, way, 8.0 + 1.5 * sin(_time * 22.0 + i), 2.0)
	light(canvas, at, 6.0 + 7.0 * charge, Color(0.85, 0.97, 1.0))
	canvas.draw_circle(at, 1.6 + 1.6 * charge, Color.WHITE)


## A curled tongue of flame: deep red, orange and yellow, one inside the other.
func _tongue(canvas: CanvasItem, at: Vector2, angle: float, from: float, long: float, fat: float, side: float) -> void:
	const STEPS := 6
	for layer in 3:
		var size: float = [1.0, 0.74, 0.44][layer]
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for k in STEPS + 1:
			var part := float(k) / STEPS
			var way := Vector2.from_angle(angle - part * part * 1.15 * side)
			var spot := at + way * (from + long * size * part)
			var wide := fat * size * sin(PI * minf(0.22 + part * 0.78, 1.0))
			left.append(spot + way.orthogonal() * wide)
			if k < STEPS:
				right.append(spot - way.orthogonal() * wide)
		right.reverse()
		left.append_array(right)
		if Geometry2D.triangulate_polygon(left).is_empty():
			continue # Too small to have an inside yet.
		canvas.draw_colored_polygon(left, [Color("c4260c"), Color("ff7a1e"), Color("ffe07a")][layer])


func _sun(canvas: CanvasItem, at: Vector2, charge: float, side: float) -> void:
	var count: int = PIECES[KelvinState.FIRE]
	var is_ready := charge >= 1.0
	var turn := _time * (9.0 if is_ready else 3.0 + 3.0 * charge) * side
	var heart := 3.0 + 5.5 * charge
	for i in count:
		var come := _come(charge, i, count)
		if come <= 0.05:
			continue
		# It catches high, then burns down to size and keeps licking.
		var lick := 1.0 + 0.22 * sin(_time * 27.0 + i * 2.4) + 0.12 * sin(_time * 43.0 + i * 5.1)
		var catch := 1.0 + 0.7 * sin(PI * come)
		_tongue(canvas, at, turn + TAU * i / count, heart * 0.55, (8.0 + 8.0 * charge + (4.0 if is_ready else 0.0)) * lick * catch * minf(come * 2.0, 1.0), (3.0 + 1.8 * charge) * minf(come * 1.6, 1.0), side)
	canvas.draw_circle(at, heart + 1.2, Color("e2430f"))
	canvas.draw_circle(at, heart, Color("ffa62e"))
	# Its face boils.
	for i in 3:
		var way := Vector2.from_angle(-turn * 0.7 + TAU * i / 3.0)
		canvas.draw_circle(at + way * heart * 0.42, heart * 0.42, Color("ffe07a"))
	light(canvas, at, heart * 1.5, Color(1.0, 0.97, 0.8))


## Comets on tilted paths, some passing behind the light in the middle and some in front.
func _orbits(canvas: CanvasItem, at: Vector2, charge: float, side: float) -> void:
	var count: int = PIECES[KelvinState.FLOW]
	var is_ready := charge >= 1.0
	for is_front: bool in [false, true]:
		if is_front:
			var beat := sin(_time * 24.0)
			light(canvas, at, 9.0 + 9.0 * charge + beat, PINK)
			light(canvas, at, 5.0 + 6.0 * charge, WHITE)
			# The heart is a turning four-pointed star, bigger with every comet.
			for i in 4:
				var way := Vector2.from_angle(_time * 3.0 * side + TAU * i / 4.0)
				var out := way.orthogonal() * (1.2 + 1.4 * charge)
				canvas.draw_colored_polygon(PackedVector2Array([at + out, at + way * (5.0 + 8.0 * charge) * (1.0 + 0.12 * beat), at - out]), Color.WHITE)
		for i in count:
			var come := _come(charge, i, count)
			if come <= 0.0:
				continue
			var tilt := PI * i / count + 0.3
			var speed := (8.0 + 6.0 * charge + (5.0 if is_ready else 0.0)) * (1.0 if i % 2 == 0 else -1.0) * side
			var wide := lerpf(44.0, 17.0 + (i % 3) * 2.0, 1.0 - pow(1.0 - come, 2.0))
			var last := Vector2.ZERO
			for k in 13:
				var part := k / 12.0
				var angle := _time * speed + i * 1.9 - part * 1.9 * signf(speed)
				var spot := at + (Vector2(cos(angle), sin(angle) * 0.34) * (wide + part * 7.0 * (1.0 - come))).rotated(tilt)
				if k > 0 and (sin(angle) > 0.0) == is_front:
					var fade := (1.0 - part) * minf(come * 3.0, 1.0) * (1.0 if is_front else 0.6)
					canvas.draw_line(last, spot, Color(VIOLET, fade * 0.8), 4.6 * (1.0 - part) + 0.8)
					canvas.draw_line(last, spot, Color(PINK.lerp(WHITE, 1.0 - part), fade), 2.2 * (1.0 - part) + 0.5)
				if k == 0 and (sin(angle) > 0.0) == is_front:
					light(canvas, spot, 6.5, Color(PINK, 0.9))
					canvas.draw_circle(spot, 1.9, Color.WHITE)
				last = spot


static func draw_on(canvas: CanvasItem, points: PackedVector2Array, color: Color, under := VIOLET) -> void:
	canvas.draw_polyline(points, Color(under, color.a * 0.5), 3.0)
	canvas.draw_polyline(points, color, 1.2)


func charge_sparks(at: Vector2, charge: float, step: float) -> void:
	_fed += step * 34.0 * charge
	while _fed >= 1.0:
		_fed -= 1.0
		var out := Vector2.from_angle(_rng.randf() * TAU)
		plasma.add(at + out * _rng.randf_range(12, 24), -out * _rng.randf_range(90, 170), _rng.randf_range(0.12, 0.24), _rng.randf_range(8, 17) * (0.6 + charge * 0.5), 10.0)


func _picture(frame: int, at: Vector2, size: float, turn: float, tint: Color) -> void:
	draw_set_transform(at, turn, Vector2.ONE * size * 0.5)
	draw_texture_rect_region(SHEET, Rect2(-HEART, CELL), Rect2(Vector2(CELL.x * frame, 0), CELL), tint)
	draw_set_transform(Vector2.ZERO)
