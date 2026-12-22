extends Node2D
## Shows the temperature idea in the trailer before it exists in the game: moths and orbs that carry
## ice or fire, water that freezes under Ice State, ice walls that Fire State burns, and overheating.
## Only for the trailer. The game's own rules will be built in the temperature milestone.

const MOTHS := {&"flow": preload("res://art/sprites/moth.png"), &"ice": preload("res://art/sprites/moth_ice.png"), &"fire": preload("res://art/sprites/moth_fire.png")}
const ORBS := {&"flow": preload("res://art/sprites/rebound_target.png"), &"ice": preload("res://art/sprites/rebound_target_ice.png"), &"fire": preload("res://art/sprites/rebound_target_fire.png")}
const WALL := preload("res://art/sprites/ice_wall.png")
const WATER_TOP := Color("7fe0ff")

var room: MovementRoom
var meter: TemperatureMeter
var step := 3
## One per rebound target, in the level's order: [element, is a moth].
var carriers: Array = []
## Water from x to x, with its surface height.
var water: Array[Rect2] = []
## Places where Kelvin's step changes by itself: [x, step].
var changes: Array = []
var is_dead := false
var _walls: Array[Dictionary] = []
var _slabs: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _seen: Array[ReboundField.Target] = []
var _gone := {}
var _time := 0.0
var _wet := 0.0
var _shake := 0.0
var _art: KelvinSprites
var _rng := RandomNumberGenerator.new()


func setup(for_room: MovementRoom, layer: CanvasLayer, first_step: int) -> void:
	room = for_room
	_rng.seed = 4
	_art = room.get_node("KelvinArt")
	var field: ReboundField = room.get_node("ReboundField")
	field.hide()
	_seen = field.targets.duplicate()
	meter = TemperatureMeter.new()
	meter.position = Vector2(320, 0)
	layer.add_child(meter)
	tree_exiting.connect(meter.queue_free)
	step = first_step
	meter.step = step
	meter._shown = step
	_art.state = KelvinState.at_step(step)
	_art.effect.state = _art.state
	_art.trail_color = KelvinState.COLORS[_art.state]
	room.player.rebound_started.connect(_on_grab)
	room.player.rebounded.connect(_on_launch)


func add_wall(x: float, ground: float) -> void:
	_walls.append({"at": Vector2(x, ground), "burn": 0.0})


func go_to(new_step: int) -> void:
	step = new_step
	meter.set_step(step)
	_art.change_state(KelvinState.at_step(step))
	if step == KelvinState.OVERHEATED:
		_overheat()


func _overheat() -> void:
	is_dead = true
	_shake = 1.0
	_art.effect.reparent(self)
	_art.effect.burst(KelvinState.FIRE, 3.2)
	_art.effect.state = KelvinState.FLOW # No more flames once he is gone.
	_art.hide()
	room.get_node("AbsorbEffect").hide()
	room.player.velocity = Vector2.ZERO
	room.player.set_physics_process(false)


func _carrier() -> Array:
	var i := _seen.find(room.player.rebound_target)
	return carriers[i] if i >= 0 and i < carriers.size() else [&"flow", false]


var _held: Array = [&"flow", false]
var _held_at := -1


func _on_grab() -> void:
	_held = _carrier()
	_held_at = _seen.find(room.player.rebound_target)
	room.get_node("AbsorbEffect").color = KelvinState.COLORS[_held[0]] if _held[0] != &"flow" else Color("ffc861")


## Taking a target's energy moves the bar one step toward its element.
func _on_launch(_direction: Vector2) -> void:
	if _held[1]:
		_gone[_held_at] = _time
	if _held[0] == &"ice":
		go_to(step - 1)
	elif _held[0] == &"fire":
		go_to(step + 1)


func _process(delta: float) -> void:
	_time += delta
	var player := room.player
	var x := player.global_position.x
	while not changes.is_empty() and x >= changes[0][0]:
		go_to(changes.pop_front()[1])
	for pool in water:
		if player.is_on_floor() and x > pool.position.x and x < pool.end.x and absf(player.global_position.y - pool.position.y) < 6.0:
			if _slabs.is_empty() or x - _slabs[-1].x > 25.0:
				_slabs.append({"x": x, "y": pool.position.y, "age": 0.0})
			_wet -= delta
			if _wet <= 0.0:
				_wet = 0.02
				for i in 2:
					_drops.append({"at": Vector2(x - 4.0, pool.position.y - 1.0), "velocity": Vector2(_rng.randf_range(-150, -20), _rng.randf_range(-130, -40)), "age": 0.0, "color": KelvinState.BRIGHT[&"ice"]})
	for slab in _slabs:
		slab.age += delta
	for wall in _walls:
		if wall.burn == 0.0 and x > wall.at.x - 34.0:
			wall.burn = 0.001
			_shake = 0.45
			for i in 46:
				var hot := i % 3 != 0
				_drops.append({"at": wall.at + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-78, -4)), "velocity": Vector2(_rng.randf_range(20, 330), _rng.randf_range(-210, 30)), "age": 0.0,
						"color": KelvinState.COLORS[&"fire"].lerp(KelvinState.BRIGHT[&"fire"], _rng.randf()) if hot else KelvinState.BRIGHT[&"ice"]})
		elif wall.burn > 0.0:
			wall.burn += delta * 4.5
	for drop in _drops:
		drop.age += delta
		drop.velocity.y += 420.0 * delta
		drop.at += drop.velocity * delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.age < 0.7)
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	room.get_node("Camera").offset = Vector2(sin(_time * 71.0), cos(_time * 57.0)) * _shake * 5.0
	queue_redraw()


func _draw() -> void:
	for wall in _walls:
		if wall.burn < 1.0:
			var size := WALL.get_size() * 0.6
			var left: float = 1.0 - wall.burn
			draw_texture_rect(WALL, Rect2(wall.at - Vector2(size.x * 0.5, size.y * left), Vector2(size.x, size.y * left)), false,
					Color.WHITE.lerp(Color(3.0, 1.5, 0.6, 0.0), wall.burn))
	for pool in water:
		_draw_water(pool)
	for slab in _slabs:
		var grow := minf(slab.age * 9.0, 1.0)
		var tall := 5.0 * grow
		var box := Rect2(slab.x - 12.0 * grow, slab.y - 1.0, 24.0 * grow, tall)
		draw_rect(box.grow(1.0), Color("143058"))
		draw_rect(box, Color("8fd4ff"))
		draw_rect(Rect2(box.position, Vector2(box.size.x, 1.5)), Color.WHITE)
		draw_rect(Rect2(box.position + Vector2(box.size.x * 0.55, 1.5), Vector2(box.size.x * 0.25, tall - 1.5)), Color("5aa8ea"))
	for i in _seen.size():
		_draw_carrier(i)
	for drop in _drops:
		draw_rect(Rect2(drop.at, Vector2(2.5, 2.5)), Color(drop.color, 1.0 - drop.age / 0.7))
	var player := room.player
	if player.is_aiming_rebound:
		var from := player.chest()
		var to := player.rebound_direction
		var tip := from + to * 42.0
		var side := to.orthogonal() * 6.0
		draw_line(from + to * 20.0, tip, Color.WHITE, 3.0)
		draw_colored_polygon(PackedVector2Array([tip + to * 9.0, tip + side, tip - side]), Color.WHITE)


func _draw_carrier(i: int) -> void:
	if i >= carriers.size():
		return
	var element: StringName = carriers[i][0]
	var at: Vector2 = _seen[i].position + Vector2(0, sin(_time * 3.0 + i) * 3.0)
	var color: Color = KelvinState.COLORS[element] if element != &"flow" else Color("ffd27a")
	var fade := 1.0
	if _gone.has(i):
		fade = 1.0 - (_time - _gone[i]) * 5.0
	if fade <= 0.0:
		return
	draw_circle(at, 24.0, Color(color, 0.12 * fade))
	draw_circle(at, 17.0, Color(color, 0.14 * fade))
	if carriers[i][1]:
		var size := MOTHS[element].get_size() * 0.5 as Vector2
		# Wingbeat: the wings are the tall part, so squeezing the height reads as a flap.
		var flap := 0.80 + 0.26 * sin(_time * 26.0 + i)
		draw_set_transform(at, 0.0, Vector2(1.0, flap) * (1.0 + (1.0 - fade)))
		draw_texture_rect(MOTHS[element], Rect2(-size * 0.5, size), false, Color(1, 1, 1, fade))
	else:
		draw_set_transform(at, 0.0, Vector2.ONE * (1.0 + 0.05 * sin(_time * 5.0)))
		draw_texture_rect(ORBS[element], Rect2(-15, -15, 30, 30), false)
	draw_set_transform(Vector2.ZERO)


func _draw_water(pool: Rect2) -> void:
	draw_rect(pool, Color(0.06, 0.22, 0.42, 0.93))
	for band in 5:
		var y := pool.position.y + 9.0 + band * 17.0
		var x := pool.position.x + fposmod(band * 37.0 + _time * (14.0 - band * 5.0), 70.0)
		while x < pool.end.x - 30.0:
			draw_rect(Rect2(x, y, 26.0 - band * 3.0, 1.5), Color(0.45, 0.80, 1.0, 0.30 - band * 0.045))
			x += 70.0 + band * 11.0
	var x := pool.position.x
	while x < pool.end.x:
		var lift := roundf(sin(x * 0.07 + _time * 2.4) * 1.2)
		draw_rect(Rect2(x, pool.position.y + lift, 4.0, 2.0), WATER_TOP)
		x += 4.0
