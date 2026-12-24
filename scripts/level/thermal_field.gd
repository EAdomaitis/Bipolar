class_name ThermalField
extends Node2D
## Water that only holds Kelvin up while he skates, and what only fire removes: ice walls and dry thorns.
## Fire spreads through thorns that touch, so a trail of them works like a fuse.

signal fell_in
## Something caught fire: &"wall" or &"thorn", and its place in the list.
signal burned(kind: StringName, index: int)

const WALL_ART := preload("res://art/sprites/ice_wall.png")
const WALL_SIZE := Vector2(48, 100)
const BODY := Vector2(16, 40)
const SINK_DEPTH := 14.0
const BURN_REACH := 14.0
const SURFACE := Color("7fe0ff")
const MAX_BITS := 240
## How long a thorn burns before it lights its neighbors, and before it is gone.
const SPREAD_TIME := 0.07
const THORN_LIFE := 0.3

class Wall:
	var box: Rect2
	var body: StaticBody2D
	## 0 while whole, then 0 to 1 while it burns away.
	var burn := 0.0
	var is_gone := false

class Thorn:
	var box: Rect2
	var body: StaticBody2D
	var near: Array[int] = []
	var is_lit := false
	var is_gone := false
	var age := 0.0

var walls: Array[Wall] = []
var thorns: Array[Thorn] = []
var flames := Flames.new()
var _thorn_art := ThornArt.new()
var shake := 0.0
var _water: Array[Rect2] = []
var _player: Player
var _slabs: Array[Dictionary] = []
var _bits: Array[Dictionary] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func build(level: LevelData, player: Player) -> void:
	_player = player
	_rng.seed = 4
	_water = level.water
	for pool in _water:
		_body(pool, Player.WATER_LAYER, true)
	for foot in level.ice_walls:
		var wall := Wall.new()
		wall.box = Rect2(foot - Vector2(WALL_SIZE.x * 0.5, WALL_SIZE.y), WALL_SIZE)
		wall.body = _body(wall.box, Player.SOLID_LAYER, false)
		walls.append(wall)
	for box in level.thorns:
		var thorn := Thorn.new()
		thorn.box = box
		thorn.body = _body(box, Player.THORN_LAYER, false)
		thorns.append(thorn)
	_link_thorns()
	_thorn_art.thorns = thorns
	add_child(_thorn_art)
	add_child(flames)
	# Checked the moment a dash starts too, so one started against a wall still burns it.
	player.dashed.connect(func(_direction: int) -> void: _burn_near(0.0))
	player.respawned.connect(_refill)


func _body(box: Rect2, layer: int, one_way: bool) -> StaticBody2D:
	var shape := RectangleShape2D.new()
	shape.size = box.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = one_way
	var body := StaticBody2D.new()
	body.position = box.get_center()
	body.collision_layer = 0
	body.set_collision_layer_value(layer, true)
	body.add_child(collider)
	add_child(body)
	return body


## Finds each thorn's touching neighbors by its place on the grid.
func _link_thorns() -> void:
	var cells := {}
	for i in thorns.size():
		var key := Vector2i((thorns[i].box.position / LevelData.THORN).floor())
		cells[key] = cells.get(key, []) + [i]
	for i in thorns.size():
		var key := Vector2i((thorns[i].box.position / LevelData.THORN).floor())
		for y in range(-1, 2):
			for x in range(-1, 2):
				for j: int in cells.get(key + Vector2i(x, y), []):
					if j != i and thorns[j].box.grow(1.0).intersects(thorns[i].box):
						thorns[i].near.append(j)


func _refill() -> void:
	_slabs.clear()
	flames.clear()
	for thorn in thorns:
		thorn.is_lit = false
		thorn.is_gone = false
		thorn.age = 0.0
		thorn.body.set_collision_layer_value(Player.THORN_LAYER, true)
	_thorn_art.queue_redraw()
	for wall in walls:
		wall.is_gone = false
		wall.burn = 0.0
		wall.body.set_collision_layer_value(Player.SOLID_LAYER, true)


func _physics_process(delta: float) -> void:
	if _player == null or _player.is_out:
		return
	_burn_near(delta)
	spread(delta)
	var feet := _player.global_position
	for pool in _water:
		# Far below the pool is another part of the level, not the water.
		if feet.x < pool.position.x or feet.x > pool.end.x or feet.y > pool.end.y + BODY.y:
			continue
		if feet.y > pool.position.y + SINK_DEPTH:
			_splash(Vector2(feet.x, pool.position.y), 34, 210.0)
			fell_in.emit()
			return
		if _player.is_on_floor() and _player.is_skating() and absf(feet.y - pool.position.y) < 3.0:
			_freeze(feet.x, pool.position.y)


func _burn_near(delta: float) -> void:
	if not _player.is_burning():
		return
	var reach := maxf(BURN_REACH, absf(_player.velocity.x) * delta * 2.0)
	var around := Rect2(_player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY).grow_individual(reach, 0, reach, 0)
	burn(around, _player.facing)


## Burns every ice wall and lights every thorn that touches `area`. `side` is the way the pieces fly.
func burn(area: Rect2, side: int) -> void:
	for i in walls.size():
		if not walls[i].is_gone and walls[i].box.intersects(area):
			burn_wall(i, side)
	for i in thorns.size():
		if not thorns[i].is_lit and thorns[i].box.intersects(area):
			light(i)


func burn_wall(index: int, side: int) -> void:
	var wall := walls[index]
	wall.is_gone = true
	wall.body.set_collision_layer_value(Player.SOLID_LAYER, false)
	shake = 0.45
	_shatter(wall.box, side)
	burned.emit(&"wall", index)


func light(index: int) -> void:
	thorns[index].is_lit = true
	# What burns no longer holds him back.
	thorns[index].body.set_collision_layer_value(Player.THORN_LAYER, false)
	burned.emit(&"thorn", index)


## Lets lit thorns burn down and light the ones they touch.
func spread(delta: float) -> void:
	for thorn in thorns:
		if not thorn.is_lit or thorn.is_gone:
			continue
		var before := thorn.age
		thorn.age += delta
		if _rng.randf() < delta * 26.0:
			flames.add(thorn.box.get_center() + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
					Vector2(_rng.randf_range(-50, 50), -30), _rng.randf_range(0.3, 0.65), _rng.randf_range(16, 30))
		if before < SPREAD_TIME and thorn.age >= SPREAD_TIME:
			for j in thorn.near:
				if not thorns[j].is_lit:
					light(j)
		if thorn.age >= THORN_LIFE:
			thorn.is_gone = true
		_thorn_art.queue_redraw()


func _shatter(box: Rect2, side: int) -> void:
	for i in 46:
		var at := box.position + Vector2(_rng.randf(), _rng.randf()) * box.size
		var velocity := Vector2(_rng.randf_range(20, 330) * side, _rng.randf_range(-210, 30))
		if i % 3 != 0:
			flames.add(at, velocity, _rng.randf_range(0.3, 0.7), _rng.randf_range(14, 30))
		else:
			_add(at, velocity, KelvinState.BRIGHT[KelvinState.ICE])


## Leaves a trail of ice under his feet, with a little spray.
func _freeze(x: float, y: float) -> void:
	if _slabs.is_empty() or absf(x - _slabs[-1].x) > 22.0:
		_slabs.append({"x": x, "y": y, "age": 0.0})
	if absf(_player.velocity.x) > 40.0:
		_splash(Vector2(x - 4.0 * _player.facing, y - 1.0), 1, 90.0)


func _splash(at: Vector2, count: int, speed: float) -> void:
	for i in count:
		_add(at, Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, -0.3)) * speed, SURFACE.lerp(Color.WHITE, _rng.randf()))


func _add(at: Vector2, velocity: Vector2, color: Color) -> void:
	if _bits.size() < MAX_BITS:
		_bits.append({"at": at, "velocity": velocity, "age": 0.0, "color": color})


func _process(delta: float) -> void:
	_time += delta
	shake = move_toward(shake, 0.0, delta * 2.5)
	for slab in _slabs:
		slab.age += delta
	_slabs = _slabs.filter(func(s: Dictionary) -> bool: return s.age < 2.4)
	for wall in walls:
		if wall.is_gone:
			wall.burn = move_toward(wall.burn, 1.0, delta * 4.5)
	for bit in _bits:
		bit.age += delta
		bit.velocity.y += 420.0 * delta
		bit.at += bit.velocity * delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < 0.7)
	queue_redraw()


func _draw() -> void:
	for pool in _water:
		_draw_water(pool)
	for slab in _slabs:
		_draw_slab(slab)
	for wall in walls:
		if wall.burn < 1.0:
			var left := 1.0 - wall.burn
			var box := Rect2(wall.box.position + Vector2(0, wall.box.size.y * wall.burn), Vector2(wall.box.size.x, wall.box.size.y * left))
			draw_texture_rect(WALL_ART, box, false, Color.WHITE.lerp(Color(3.0, 1.5, 0.6, 0.0), wall.burn))
	for bit in _bits:
		draw_rect(Rect2(bit.at, Vector2(2.5, 2.5)), Color(bit.color, 1.0 - bit.age / 0.7))


func _draw_slab(slab: Dictionary) -> void:
	var grow := minf(slab.age * 9.0, 1.0) * clampf((2.4 - slab.age) * 2.0, 0.0, 1.0)
	var box := Rect2(slab.x - 12.0 * grow, slab.y - 1.0, 24.0 * grow, 5.0 * grow)
	draw_rect(box.grow(1.0), Color("143058", grow))
	draw_rect(box, Color("8fd4ff"))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1.5)), Color.WHITE)


func _draw_water(pool: Rect2) -> void:
	draw_rect(pool, Color(0.06, 0.22, 0.42, 0.93))
	for band in 5:
		var y := pool.position.y + 9.0 + band * 17.0
		if y > pool.end.y:
			break
		var x := pool.position.x + fposmod(band * 37.0 + _time * (14.0 - band * 5.0), 70.0)
		while x < pool.end.x - 30.0:
			draw_rect(Rect2(x, y, 26.0 - band * 3.0, 1.5), Color(0.45, 0.80, 1.0, 0.30 - band * 0.045))
			x += 70.0 + band * 11.0
	var x := pool.position.x
	while x < pool.end.x:
		var lift := roundf(sin(x * 0.07 + _time * 2.4) * 1.2)
		draw_rect(Rect2(x, pool.position.y + lift, minf(4.0, pool.end.x - x), 2.0), SURFACE)
		x += 4.0
