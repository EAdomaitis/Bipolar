class_name Piece
extends Node2D
## One thing in a level that does something: a gate, a portal, lava. To add a kind, extend this and list it in
## PieceField.KINDS. A piece reads its own numbers from `data`, which can only hold plain values.

const BODY := Vector2(16, 40)

var data := {}
var room: MovementRoom
var player: Player
var field: PieceField
## Things with the same link belong together: a switch and its gate, a fuse and its bridge.
var link := ""
var time := 0.0


## Reads `data`. Called once.
func build() -> void:
	pass


## Every sheet from EnemySheets it can show, so they are loaded before the level starts.
func pictures() -> Array[StringName]:
	return []


## Back to how the level began. Also called each time Kelvin starts again from a checkpoint.
func start_over() -> void:
	pass


## One physics step.
func remember() -> void:
	pass


func step(_delta: float) -> void:
	pass


## Something with the same link was switched on.
func trigger() -> void:
	pass


## Something with the same link caught fire.
func burn() -> void:
	pass


func number(key: String, usual: float) -> float:
	var value: Variant = data.get(key)
	return value if value is float else usual


func point(key: String, usual := Vector2.ZERO) -> Vector2:
	var value: Variant = data.get(key)
	return Vector2(value[0], value[1]) if value is PackedFloat64Array and value.size() >= 2 else usual


func area(key: String) -> Rect2:
	var value: Variant = data.get(key)
	if not value is PackedFloat64Array or value.size() < 3:
		return Rect2()
	return Rect2(value[0], value[1], maxf(value[2], 1.0), maxf(value[3], 1.0) if value.size() > 3 else 14.0)


func him() -> Rect2:
	return Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)


func solid(box: Rect2, layer := Player.SOLID_LAYER, one_way := false) -> StaticBody2D:
	var shape := RectangleShape2D.new()
	shape.size = box.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = one_way
	var body := StaticBody2D.new()
	body.position = box.get_center()
	body.collision_layer = 0
	body.set_collision_layer_value(layer, true)
	body.set_meta("layer", layer)
	body.add_child(collider)
	add_child(body)
	return body


func set_solid(body: StaticBody2D, is_solid: bool) -> void:
	body.set_collision_layer_value(body.get_meta("layer"), is_solid)


## Every shot of his inside an area.
func shots_in(box: Rect2) -> Array[CombatField.Shot]:
	return room.combat.shots.filter(func(s: CombatField.Shot) -> bool: return not s.is_over and box.has_point(s.position))


## True when his fire is on it: the flamethrower, a fire dash or a small fire shot.
func is_burned(box: Rect2) -> bool:
	if room.combat.flame.size.x > 0.0 and room.combat.flame.intersects(box):
		return true
	if player.is_burning() and him().grow(8.0).intersects(box):
		return true
	if shots_in(box).any(func(s: CombatField.Shot) -> bool: return s.element == KelvinState.FIRE):
		return true
	return room.combat.enemies.any(func(e: Enemy) -> bool: return e.flame.size.x > 0.0 and e.flame.intersects(box))


func is_iced(box: Rect2) -> bool:
	return shots_in(box).any(func(s: CombatField.Shot) -> bool: return s.element == KelvinState.ICE)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
