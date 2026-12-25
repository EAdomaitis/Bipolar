class_name IceShards
extends Node2D
## Broken ice: pieces that tumble, splash, bob up and melt away, with chips, drops, frost dust and rings on the water.
## Anything made of ice breaks with this. Visual only.

const PULL := 900.0
const MAX := 170
## Colors of a piece: its lit top, middle, underside, outline, and bright rim, then what splashes and its dust.
const ICE: Array[Color] = [Color("eafaff"), Color("8fd6f7"), Color("3c84c8"), Color("2f6fae"), Color.WHITE, Color("eafaff"), Color("eafaff")]
## Cooling lava: dark on top, glowing underneath.
const CRUST: Array[Color] = [Color("4c3036"), Color("3a1c22"), Color("e8501a"), Color("1c0c12"), Color("b87a66"), Color("ffb347"), Color("8a4a3a")]

## Set by whoever owns it: pools the pieces can fall into.
var water: Array[Rect2] = []
var palette := ICE
var _pieces: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _crowns: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 41


func clear() -> void:
	for list: Array in [_pieces, _drops, _dust, _rings, _crowns]:
		list.clear()
	queue_redraw()


## `shape` is around its own middle. `ground` is where it bounces, if it can.
func add(shape: PackedVector2Array, at: Vector2, velocity: Vector2, spin: float, life := 1.6, ground := INF, sinks := false) -> void:
	if _pieces.size() < MAX:
		_pieces.append({"shape": shape, "at": at, "velocity": velocity, "turn": 0.0, "spin": spin, "life": life, "age": 0.0, "ground": ground, "pool": null, "sinks": sinks, "sway": _rng.randf() * TAU})


## A handful of chips of all sizes.
func chips(at: Vector2, count: int, speed: float, size: float, ground := INF, spread := Vector2(4, 4)) -> void:
	for i in count:
		var big := size * _rng.randf_range(0.35, 1.0)
		var shape := PackedVector2Array()
		var corners := _rng.randi_range(3, 5)
		for k in corners:
			shape.append(Vector2.from_angle(TAU * (k + _rng.randf_range(-0.25, 0.25)) / corners) * big * _rng.randf_range(0.55, 1.0) * Vector2(0.7, 1.15))
		var out := Vector2.from_angle(_rng.randf_range(-PI, 0.0) if ground < INF else _rng.randf() * TAU)
		add(shape, at + Vector2(_rng.randf_range(-spread.x, spread.x), _rng.randf_range(-spread.y, spread.y)), out * speed * _rng.randf_range(0.35, 1.0), _rng.randf_range(-14, 14), _rng.randf_range(0.5, 1.1), ground)


func puff(at: Vector2, count: int, speed: float, size: float) -> void:
	for i in count:
		_dust.append({"at": at + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-3, 3)), "velocity": Vector2.from_angle(_rng.randf() * TAU) * speed * _rng.randf_range(0.2, 1.0) + Vector2(0, -14), "size": size * _rng.randf_range(0.5, 1.2), "age": 0.0, "life": _rng.randf_range(0.35, 0.9)})


## Water thrown up where something fell in.
func splash(at: Vector2, strength: float) -> void:
	_crowns.append({"at": at, "size": strength, "age": 0.0})
	_rings.append({"at": at, "size": 16.0 + 26.0 * strength, "age": 0.0})
	for i in int(5 + 9 * strength):
		_drops.append({"at": at, "velocity": Vector2(_rng.randf_range(-95, 95) * strength, _rng.randf_range(-260, -90) * (0.5 + 0.5 * strength)), "top": at.y, "size": _rng.randf_range(0.7, 1.7)})


func _process(delta: float) -> void:
	if _pieces.is_empty() and _drops.is_empty() and _dust.is_empty() and _rings.is_empty() and _crowns.is_empty():
		return
	for piece in _pieces:
		_move(piece, delta)
	_pieces = _pieces.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	for drop in _drops:
		drop.velocity.y += PULL * delta
		drop.at += drop.velocity * delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.at.y <= d.top + 1.0 or d.velocity.y < 0.0)
	for list: Array in [_dust, _rings, _crowns]:
		for one: Dictionary in list:
			one.age += delta
	for one in _dust:
		one.velocity *= exp(-3.0 * delta)
		one.at += one.velocity * delta
	_dust = _dust.filter(func(d: Dictionary) -> bool: return d.age < d.life)
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.1)
	_crowns = _crowns.filter(func(c: Dictionary) -> bool: return c.age < 0.4)
	queue_redraw()


func _move(piece: Dictionary, delta: float) -> void:
	piece.age += delta
	if piece.pool != null:
		piece.at.x = clampf(piece.at.x, piece.pool.position.x + 5.0, piece.pool.end.x - 5.0)
	if piece.pool == null:
		piece.velocity.y += PULL * delta
		piece.at += piece.velocity * delta
		for pool in water:
			# Pieces thrown just past the bank slide back in, instead of falling in front of the stone.
			if piece.ground == INF and piece.velocity.y > 0.0 and pool.grow_individual(40, 0, 40, 0).has_point(piece.at):
				piece.at.x = clampf(piece.at.x, pool.position.x + 5.0, pool.end.x - 5.0)
				piece.pool = pool
				splash(Vector2(piece.at.x, pool.position.y), clampf(_reach(piece) / 9.0, 0.25, 1.0))
				piece.velocity *= Vector2(0.5, 0.42)
				piece.spin *= 0.35
		if piece.at.y > piece.ground - 2.0 and piece.velocity.y > 0.0:
			piece.at.y = piece.ground - 2.0
			piece.velocity *= Vector2(0.55, -0.34)
			piece.spin *= 0.5
	else:
		if piece.sinks:
			piece.velocity = piece.velocity.lerp(Vector2(sin(piece.age * 3.0 + piece.sway) * 16.0, 34.0), minf(delta * 3.0, 1.0))
			piece.at += piece.velocity * delta
			piece.turn += piece.spin * delta
			return
		# Ice floats: it dips under, comes up and rocks on the water.
		var top: float = piece.pool.position.y + 2.0 + sin(piece.age * 5.0 + piece.sway) * 1.3
		piece.velocity.y += (top - piece.at.y) * 62.0 * delta
		piece.velocity *= exp(-3.4 * delta)
		piece.at += piece.velocity * delta
		piece.spin += (-sin(piece.turn - piece.get("rest", 0.0)) * 9.0 - piece.spin * 1.6) * delta
	piece.turn += piece.spin * delta


func _reach(piece: Dictionary) -> float:
	var far := 0.0
	for point: Vector2 in piece.shape:
		far = maxf(far, point.length())
	return far


func _draw() -> void:
	for ring in _rings:
		var part: float = ring.age / 1.1
		var points := PackedVector2Array()
		for k in 25:
			points.append(ring.at + Vector2.from_angle(TAU * k / 24.0) * Vector2(1.0, 0.13) * ring.size * (0.25 + 1.2 * sqrt(part)) + Vector2(0, 1.5))
		draw_polyline(points, Color(palette[5], 0.75 * (1.0 - part)), 1.4)
	for crown in _crowns:
		# Foam boils up where it went in.
		var part: float = crown.age / 0.4
		for i in 5:
			var lean := (i - 2) / 2.0
			var high: float = 9.0 * crown.size * sin(PI * part) * (1.0 - 0.5 * absf(lean))
			FlowBlast.light(self, crown.at + Vector2(lean * (5.0 + 10.0 * part) * crown.size, -high * 0.5), (5.0 + high * 0.6), Color(palette[5], 0.8 * (1.0 - part)))
	for piece in _pieces:
		draw_piece(self, piece.shape, piece.at, piece.turn, minf((piece.life - piece.age) / 0.5, 1.0), 1.0, palette)
	for drop in _drops:
		draw_line(drop.at, drop.at - drop.velocity * 0.022, Color(palette[5], 0.75), drop.size)
	for one in _dust:
		var part: float = one.age / one.life
		FlowBlast.light(self, one.at, one.size * (0.6 + part), Color(palette[6], 0.45 * (1.0 - part)))


## One piece of ice, bright where the light from above meets it whichever way it has turned.
static func draw_piece(canvas: CanvasItem, shape: PackedVector2Array, at: Vector2, turn: float, fade: float, size: float, colors := ICE) -> void:
	var points := Transform2D(turn, Vector2.ONE * size, 0.0, at) * shape
	var high := INF
	var low := -INF
	for point in points:
		high = minf(high, point.y)
		low = maxf(low, point.y)
	if low - high < 0.5:
		return
	var shades := PackedColorArray()
	for point in points:
		var part := (point.y - high) / (low - high)
		var shade := colors[0].lerp(colors[1], minf(part * 2.0, 1.0)).lerp(colors[2], maxf(part * 2.0 - 1.0, 0.0) * 0.7)
		shades.append(Color(shade, fade * lerpf(0.97, 0.8, part)))
	canvas.draw_polygon(points, shades)
	var is_turned := Geometry2D.is_polygon_clockwise(points)
	for k in points.size():
		var a := points[k]
		var b := points[(k + 1) % points.size()]
		var up := (b - a).orthogonal().normalized().y
		if not is_turned:
			up = -up
		canvas.draw_line(a, b, Color(colors[4] if up > 0.35 else colors[3], fade * (1.0 if up > 0.35 else 0.75)), 1.8 if up > 0.35 else 1.0)
