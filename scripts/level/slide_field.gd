class_name SlideField
extends Node2D
## Ice slides: water running down a 45 degree slope, with a lip at the bottom.
## In Ice State it freezes under Kelvin and he races down it. In other states he wades, slowly.
## This holds the shape of each slope, its numbers and its look. Player does the riding.

## Speeds are in game pixels a second. They are fixed here, because a new slider would clear every saved time.
const START_SPEED := 200.0
const TOP_SPEED := 900.0
const PULL := 720.0
## Holding back slows the slide by this much each second.
const BRAKE := 520.0
const WADE_SPEED := 105.0
## Jumping this many seconds before or after the lip gives a longer launch.
const LIP_EARLY := 0.12
const LIP_LATE := 0.10
const LIP_BOOST := 1.2
## After a launch he floats a little: this much of normal gravity.
const FLIGHT := 0.62
## How fast he can slow himself in the air after a launch, and how gently he slows on landing.
const AIR_BRAKE := 700.0
const COAST := 520.0

const ROUND := 110.0
const STEP := 8.0
## Strips of slope that share one stone tile.
const STRIPS := 14
## The stone starts this far under the water, so its corners never catch his feet.
const BED := 14.0
const DEEP := 9.0
const FROZEN_FOR := 2.4
const MAX_BITS := 260
const WATER := Color(0.08, 0.30, 0.54, 0.95)
const FOAM := Color("7fe0ff")
const ICE := Color("8fd4ff")

class Slope:
	## The water's surface from the top to the lip, always running one way sideways.
	var points := PackedVector2Array()
	var lengths := PackedFloat32Array()
	var length := 0.0
	## 1 when it runs down to the right, -1 to the left.
	var way := 1
	var base := 0.0
	## Seconds of ice left on each point.
	var ice := PackedFloat32Array()

	func _find(far: float) -> int:
		return clampi(lengths.bsearch(far) - 1, 0, points.size() - 2)

	func point(far: float) -> Vector2:
		var i := _find(far)
		return points[i].lerp(points[i + 1], clampf((far - lengths[i]) / (lengths[i + 1] - lengths[i]), 0.0, 1.0))

	## The way down the slope at a place on it.
	func along(far: float) -> Vector2:
		var i := _find(far)
		return (points[i + 1] - points[i]).normalized()

	## How far down the slope the point above or below `x` is, or -1 when there is none.
	func far_at(x: float) -> float:
		var across := (x - points[0].x) * way
		if across < 0.0 or across > absf(points[-1].x - points[0].x):
			return -1.0
		for i in points.size() - 1:
			var next := (points[i + 1].x - points[0].x) * way
			if across <= next:
				var here := (points[i].x - points[0].x) * way
				return lerpf(lengths[i], lengths[i + 1], (across - here) / (next - here))
		return length

var slopes: Array[Slope] = []
## The world's stone, if it has any.
var sheet: Texture2D
var _player: Player
var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _launched_from := Vector2.INF
var _note := {}


## `data` is one entry of LevelData.slides.
static func shape(data: Dictionary) -> Slope:
	var slope := Slope.new()
	slope.way = data.way
	slope.base = data.base
	var tilt := deg_to_rad(45.0)
	var lip := deg_to_rad(data.lip)
	var straight: float = data.drop - ROUND * (1.0 - cos(tilt))
	var spots := PackedVector2Array()
	var pieces := maxi(ceili(straight * sqrt(2.0) / STEP), 1)
	for i in pieces:
		spots.append(Vector2.ONE * straight * i / pieces)
	# Then one smooth bend, from running down to pointing up at the lip.
	var middle := Vector2.ONE * straight + Vector2(sin(tilt), -cos(tilt)) * ROUND
	var bends := maxi(ceili((tilt + lip) * ROUND / STEP), 2)
	for i in bends + 1:
		var turn := lerpf(tilt, -lip, i / float(bends))
		spots.append(middle + Vector2(-sin(turn), cos(turn)) * ROUND)
	for i in spots.size():
		slope.points.append(data.at + Vector2(spots[i].x * slope.way, spots[i].y))
		slope.lengths.append(0.0 if i == 0 else slope.lengths[i - 1] + spots[i].distance_to(spots[i - 1]))
	slope.length = slope.lengths[-1]
	slope.ice.resize(slope.points.size())
	return slope


func build(level: LevelData, player: Player) -> void:
	_player = player
	_rng.seed = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for data in level.slides:
		var slope := shape(data)
		slopes.append(slope)
		_add_bed(slope)
	player.slide_field = self
	player.slid_off.connect(_on_slid_off)
	player.landed.connect(_on_landed)
	player.respawned.connect(func() -> void:
		_launched_from = Vector2.INF
		_bits.clear())


## Solid stone under the water, for shots, enemies and anyone who gets under it.
func _add_bed(slope: Slope) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.set_collision_layer_value(Player.SOLID_LAYER, true)
	for i in slope.points.size() - 1:
		var a := slope.points[i] + Vector2(0, BED)
		var b := slope.points[i + 1] + Vector2(0, BED)
		var part := ConvexPolygonShape2D.new()
		part.points = PackedVector2Array([a, b, Vector2(b.x, slope.base), Vector2(a.x, slope.base)])
		var collider := CollisionShape2D.new()
		collider.shape = part
		body.add_child(collider)
	add_child(body)


## The slope under Kelvin's feet: {"slope", "far", "steps_on"}, or empty. `reach` is how deep he may be in it,
## and `edge` lets him step onto the top from level ground.
func under(feet: Vector2, reach: float, edge: bool) -> Dictionary:
	for slope in slopes:
		var far := slope.far_at(feet.x)
		if far < 0.0:
			continue
		var deep := feet.y - slope.point(far).y
		var steps_on := edge and far < 40.0 and deep < 0.0 and deep > -28.0
		if steps_on or deep >= -0.5 and deep < reach:
			return {"slope": slope, "far": far, "steps_on": steps_on}
	return {}


func _on_slid_off(is_perfect: bool) -> void:
	_launched_from = _player.global_position
	_rings.append({"at": _player.global_position, "age": 0.0, "size": 60.0 if is_perfect else 34.0})
	for i in 40 if is_perfect else 20:
		_spray(_player.global_position, _player.velocity * _rng.randf_range(0.1, 0.6) + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-90, 40)), Color.WHITE if is_perfect else FOAM)


## In the practice rooms, shows how far a launch went.
func _on_landed(_air: float) -> void:
	if _launched_from != Vector2.INF and Game.is_lab():
		_note = {"text": "%d" % absf(_player.global_position.x - _launched_from.x), "at": _player.global_position + Vector2(0, -62), "age": 0.0}
	_launched_from = Vector2.INF


func _spray(at: Vector2, velocity: Vector2, color: Color) -> void:
	if _bits.size() < MAX_BITS:
		_bits.append({"at": at, "velocity": velocity, "age": 0.0, "life": _rng.randf_range(0.25, 0.6), "color": color})


func _physics_process(delta: float) -> void:
	for slope in slopes:
		for i in slope.ice.size():
			slope.ice[i] = maxf(slope.ice[i] - delta, 0.0)
	if _player == null or _player.ride == null or _player.is_out:
		return
	var feet := _player.global_position
	if not _player.is_sliding():
		if absf(_player.ride_speed) > 30.0 and _rng.randf() < 0.4:
			_spray(feet, Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-70, -20)), FOAM)
		return
	# It freezes a little ahead of him.
	var slope: Slope = _player.ride
	for i in slope.points.size():
		if slope.lengths[i] > _player.ride_at - 26.0 and slope.lengths[i] < _player.ride_at + 26.0:
			slope.ice[i] = FROZEN_FOR
	for i in ceili(_player.ride_speed / 260.0):
		_spray(feet - _player.velocity.normalized() * 8.0, _player.velocity * _rng.randf_range(-0.05, 0.25) + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-150, -40)), FOAM.lerp(Color.WHITE, _rng.randf()))


func _process(delta: float) -> void:
	_time += delta
	if slopes.is_empty():
		return
	for bit in _bits:
		bit.age += delta
		bit.velocity.y += 480.0 * delta
		bit.at += bit.velocity * delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	for ring in _rings:
		ring.age += delta * 2.8
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	if not _note.is_empty():
		_note.age += delta
		if _note.age > 2.2:
			_note = {}
	# Water keeps falling off the lip.
	var view := _view()
	for slope in slopes:
		if view.has_point(slope.points[-1]) and _rng.randf() < delta * 50.0:
			_spray(slope.points[-1] + Vector2(0, _rng.randf_range(0, 6)), slope.along(slope.length) * _rng.randf_range(40, 110), FOAM)
	queue_redraw()


func _view() -> Rect2:
	return Rect2(get_canvas_transform().affine_inverse().origin, get_viewport_rect().size).grow(60.0)


func _draw() -> void:
	var view := _view()
	for slope in slopes:
		var box := Rect2(slope.points[0], Vector2.ZERO).expand(slope.points[-1]).expand(Vector2(slope.points[0].x, slope.base))
		if box.intersects(view):
			_draw_stone(slope, view)
			_draw_water(slope, view)
	for bit in _bits:
		draw_rect(Rect2(bit.at, Vector2(2.5, 2.5)), Color(bit.color, 1.0 - bit.age / bit.life))
	for ring in _rings:
		draw_arc(ring.at, 6.0 + ring.size * sqrt(ring.age), 0.0, TAU, 40, Color(0.85, 0.96, 1.0, 1.0 - ring.age), 3.0 * (1.0 - ring.age) + 0.5)
	if not _note.is_empty():
		PixelLetters.draw_centered(self, _note.text, _note.at - Vector2(0, _note.age * 10.0), 2.0, Color(0.85, 0.97, 1.0, clampf(2.2 - _note.age, 0.0, 1.0)))


## Upright strips of the world's stone, darker the deeper they go.
func _draw_stone(slope: Slope, view: Rect2) -> void:
	const SHADE_DEPTH := 130.0
	for i in slope.points.size() - 1:
		var a := slope.points[i]
		var b := slope.points[i + 1]
		if maxf(a.x, b.x) < view.position.x or minf(a.x, b.x) > view.end.x:
			continue
		var top := minf(a.y, b.y)
		var row := floorf(top / 48.0) * 48.0
		while row < minf(slope.base, view.end.y):
			var high := row
			var low := minf(row + 48.0, slope.base)
			var spots := PackedVector2Array([Vector2(a.x, clampf(a.y, high, low)), Vector2(b.x, clampf(b.y, high, low)), Vector2(b.x, low), Vector2(a.x, low)])
			row += 48.0
			if low - minf(spots[0].y, spots[1].y) < 0.1:
				continue
			var uvs := PackedVector2Array()
			var colors := PackedColorArray()
			for j in 4:
				var deep: float = spots[j].y - (a.y if j in [0, 3] else b.y)
				var dark := 1.0 - 0.72 * clampf(deep / SHADE_DEPTH, 0.0, 1.0)
				colors.append(Color(dark, dark, dark + 0.04) if sheet != null else Color(0.16, 0.14, 0.27).lerp(Color(0.08, 0.07, 0.15), 1.0 - dark))
				if sheet != null:
					# A whole number of strips fills one tile, so no strip ever crosses its edge.
					var across := (i % STRIPS + int(j in [1, 2])) * 80.0 / STRIPS
					uvs.append((SceneryStone.FILL.position + Vector2(across, spots[j].y - high) * 2.0) / sheet.get_size())
			_quad(spots, colors, uvs)


## A quad, or a triangle when its top has no height on one side.
func _quad(spots: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array) -> void:
	for corner: Array in [[0, 1, 2], [0, 2, 3]]:
		var part := PackedVector2Array([spots[corner[0]], spots[corner[1]], spots[corner[2]]])
		if absf((part[1] - part[0]).cross(part[2] - part[0])) < 0.05:
			continue
		var tints := PackedColorArray([colors[corner[0]], colors[corner[1]], colors[corner[2]]])
		draw_primitive(part, tints, PackedVector2Array([uvs[corner[0]], uvs[corner[1]], uvs[corner[2]]]) if sheet != null else PackedVector2Array(), sheet)


func _draw_water(slope: Slope, view: Rect2) -> void:
	for i in slope.points.size() - 1:
		var a := slope.points[i]
		var b := slope.points[i + 1]
		if not view.has_point(a) and not view.has_point(b):
			continue
		var cold := clampf(minf(slope.ice[i], slope.ice[i + 1]) * 2.0, 0.0, 1.0)
		var down := Vector2(0, DEEP + 3.0)
		var body := WATER.lerp(ICE, cold)
		draw_primitive(PackedVector2Array([a, b, b + down, a + down]), PackedColorArray([body, body, body.darkened(0.45), body.darkened(0.45)]), PackedVector2Array())
		# Foam rushes down the slope while it is water, and stops dead where it is ice.
		if cold < 1.0:
			for lane in 3:
				var run := fposmod(slope.lengths[i] - _time * (250.0 + lane * 60.0) + lane * 31.0, 58.0 + lane * 13.0)
				if run < 20.0:
					var drop := Vector2(0, 2.5 + lane * 3.0)
					draw_line(a + drop, b + drop, Color(0.62, 0.92, 1.0, (0.75 - lane * 0.2) * (1.0 - cold)), 1.5)
		else:
			if i % 5 == 0:
				draw_line(a + Vector2(0, 2), a + Vector2(3.0 * slope.way, 8), Color(1, 1, 1, 0.5), 1.0)
		var bob := Vector2(0, roundf(sin(slope.lengths[i] * 0.09 - _time * 9.0)) * (1.0 - cold))
		draw_line(a + bob, b + bob, FOAM.lerp(Color.WHITE, cold), 2.0 + cold)
