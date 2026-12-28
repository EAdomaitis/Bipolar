class_name DialPreview
extends Node2D
## The jump his settings give him, drawn into the world, over a faint line of the jump he has everywhere else.

const NEW := Color("ffd27a")
const USUAL := Color(0.8, 0.78, 1.0, 0.75)
## Only things to rebound off that are this close get a line.
const NEAR := 700.0

var _room: MovementRoom
var _usual := MovementTuning.new()
var _time := 0.0


func setup(room: MovementRoom) -> void:
	_room = room
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 20
	_usual.apply_dict(Records.official_tuning())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _has(key: String) -> bool:
	return _room.level.dials.any(func(d: Dictionary) -> bool: return d.key == key)


func _draw() -> void:
	var player := _room.player
	var from := player.global_position
	if _has("rebound_speed"):
		for target in player.rebound_field.targets:
			if target.position.distance_to(from) < NEAR:
				for way: Vector2 in [Vector2.RIGHT, Vector2(1, -1).normalized()]:
					_line(_on(target.position, _usual.rebound_path(way)), USUAL, 1.0)
					_line(_on(target.position, player.tuning.rebound_path(way)), NEW, 2.0)
		return
	_line(_on(from, path_of(_usual, player.facing)), USUAL, 1.0)
	_line(_on(from, path_of(player.tuning, player.facing)), NEW, 2.0)


static func _on(at: Vector2, path: PackedVector2Array) -> PackedVector2Array:
	return Transform2D(0.0, at) * path


## A jump while holding forward, sprinting when that is a dial, with its extra jumps or its bounces.
static func path_of(tuning: MovementTuning, facing: int) -> PackedVector2Array:
	var speed := maxf(tuning.run_speed, tuning.sprint_speed if tuning.sprint_speed != Dials.normal("sprint_speed") else 0.0) * facing
	var path := tuning.jump_arc(speed)
	for i in int(tuning.extra_jumps): # Each at the top of the one before.
		var top := 0
		for n in path.size():
			if path[n].y < path[top].y:
				top = n
		var from := path[top]
		path = path.slice(0, top + 1)
		path.append_array(_on(from, tuning.jump_arc(speed)))
	if tuning.bounce > 0.0:
		var one := tuning.jump_height
		var hop := MovementTuning.new()
		for spec in MovementTuning.SPECS:
			hop.set(spec.key, tuning.get(spec.key))
		for i in 3:
			one = minf(one * tuning.bounce, MovementTuning.HIGHEST_BOUNCE)
			if one < 8.0:
				break
			# Gravity stays the same, however high he goes.
			hop.rise_time = sqrt(2.0 * one / tuning.rise_gravity())
			hop.jump_height = one
			path.append_array(_on(path[path.size() - 1], hop.jump_arc(speed)))
	return path


## Dashes that run along the way he would go.
func _line(path: PackedVector2Array, color: Color, thick: float) -> void:
	var far := -fposmod(_time * 40.0, 14.0)
	var past := 0.0
	for i in range(1, path.size()):
		var length := path[i].distance_to(path[i - 1])
		# Every dash that touches this short stretch.
		var dash := far + 14.0 * floorf((past - far) / 14.0)
		while dash < past + length and length > 0.0:
			var from := clampf((dash - past) / length, 0.0, 1.0)
			var to := clampf((dash + 9.0 - past) / length, 0.0, 1.0)
			if to > from:
				draw_line(path[i - 1].lerp(path[i], from), path[i - 1].lerp(path[i], to), Color(color, color.a * (1.0 - 0.4 * i / path.size())), thick)
			dash += 14.0
		past += length
	if path.size() > 1:
		draw_circle(path[path.size() - 1], thick * 1.6, color)
