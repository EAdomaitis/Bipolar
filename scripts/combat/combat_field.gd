class_name CombatField
extends Node2D
## Enemies, blasts and sprays: who hits whom. CombatEffects draws it.

signal hit(at: Vector2, element: StringName)
signal killed(at: Vector2, element: StringName, was_frozen: bool)
signal froze(enemy: Enemy)
signal thawed(enemy: Enemy)
signal shot_ended(shot: Shot)

class Shot:
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var is_charged := false
	var life := 0.75
	var radius := 5.0
	var damage := 1.0
	var struck: Array[Enemy] = []

const HAND := 14.0
## Half the opening angle of the freezing and flame sprays.
const SPRAY_SPREAD := 0.42
const FLAME_DAMAGE := 14.0
const BLOCK_SIZE := Vector2(46, 28)
const BODY := Vector2(16, 40)

## Every kind of enemy, by the name level files use.
var kinds := {"moth": Moth}
var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
## Where the spray points and how far it gets before a wall. Zero length when it is off.
var spray := Vector2.ZERO
var player: Player
var _rebounds: ReboundField
var _thermal: ThermalField


func build(level: LevelData, target_player: Player, rebounds: ReboundField, thermal: ThermalField) -> void:
	player = target_player
	_rebounds = rebounds
	_thermal = thermal
	# Moths that only float in a level can be shot and frozen too, but do no harm.
	for target in rebounds.targets:
		if target.is_moth and not target.is_shot:
			_add("moth", target, true)
	for data in level.enemies:
		var target := ReboundField.Target.new()
		target.position = data.at
		target.home = data.at
		target.element = data.element
		target.is_moth = data.kind == "moth"
		target.return_time = ReboundField.MOTH_RETURN if data.returns else INF
		rebounds.targets.append(target)
		_add(data.kind, target, data.is_calm)
	player.attack.blasted.connect(_fire)
	player.respawned.connect(_start_over)


func _add(kind: String, target: ReboundField.Target, is_calm: bool) -> void:
	var enemy: Enemy = kinds[kind].new()
	enemy.target = target
	enemy.home = target.position
	enemy.is_calm = is_calm
	enemy.reset()
	enemies.append(enemy)


func _start_over() -> void:
	shots.clear()
	spray = Vector2.ZERO
	for enemy in enemies:
		_thaw(enemy, false)
		enemy.reset()


func can_see(from: Vector2, to: Vector2, reach: float) -> bool:
	return from.distance_to(to) <= reach and _ray(from, to).is_empty()


## How far something can go before solid ground, up to `reach`, stopping `margin` short of it.
func open_distance(from: Vector2, way: Vector2, reach: float, margin := 0.0) -> float:
	var found := _ray(from, from + way * (reach + margin))
	return reach if found.is_empty() else maxf(from.distance_to(found.position) - margin, 0.0)


func _ray(from: Vector2, to: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, Player.SOLID_LAYER))


func hand() -> Vector2:
	return player.chest() + Vector2(player.attack_side() * HAND, 0.0)


## Straight ahead, or toward the nearest enemy that is almost straight ahead.
func aim(reach: float, skip_frozen := false) -> Vector2:
	var from := player.chest()
	var ahead := Vector2(player.attack_side(), 0.0)
	var best := ahead
	var nearest := reach
	for enemy in enemies:
		var offset := enemy.target.position - from
		if enemy.is_gone or (skip_frozen and enemy.target.is_frozen) or offset.length() > nearest or absf(ahead.angle_to(offset)) > deg_to_rad(player.tuning.aim_assist):
			continue
		if can_see(from, enemy.target.position, nearest):
			nearest = offset.length()
			best = offset.normalized()
	return best


func _fire(is_charged: bool) -> void:
	var shot := Shot.new()
	shot.position = player.chest()
	shot.is_charged = is_charged
	if is_charged:
		shot.radius = 13.0
		shot.damage = 3.0
	var speed := player.tuning.blast_speed * (1.15 if is_charged else 1.0)
	shot.velocity = aim(speed * shot.life) * speed
	shots.append(shot)


func _physics_process(delta: float) -> void:
	if player == null or player.is_out:
		spray = Vector2.ZERO
		return
	var step := delta * (ReboundField.AIM_SPEED if player.is_aiming_rebound else 1.0)
	for enemy in enemies:
		_update_enemy(enemy, step)
		if player.is_out:
			return
	for shot in shots:
		_move_shot(shot, step)
	shots = shots.filter(func(s: Shot) -> bool: return s.life > 0.0)
	_update_spray(step)


func _update_enemy(enemy: Enemy, step: float) -> void:
	enemy.flash = move_toward(enemy.flash, 0.0, step * 6.0)
	if enemy.target.rest > 0.0:
		if not enemy.is_gone:
			enemy.is_gone = true
			enemy.warning = 0.0
			_thaw(enemy, false)
		return
	if enemy.is_gone:
		enemy.reset()
	if enemy.target.is_frozen:
		enemy.frozen_left -= step
		if enemy.frozen_left <= 0.0:
			_thaw(enemy, true)
		return
	if enemy.target == player.rebound_target:
		return
	enemy.update(step, player, self)
	if enemy.is_calm or not _touches(enemy):
		return
	if player.is_burning() and (player.is_dashing or player.is_sprinting):
		damage(enemy, enemy.health)
	else:
		player.hurt(enemy.target.position, enemy.target.element)


func _touches(enemy: Enemy) -> bool:
	var body := Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	var at := enemy.target.position
	return at.distance_to(at.clamp(body.position, body.end)) < enemy.radius * 0.8


func _move_shot(shot: Shot, step: float) -> void:
	shot.life -= step
	var from := shot.position
	var to := from + shot.velocity * step
	var wall := _ray(from, to)
	if not wall.is_empty():
		to = wall.position
	shot.position = to
	for enemy in enemies:
		if enemy.is_gone or enemy in shot.struck or enemy.target == player.rebound_target:
			continue
		var at := enemy.target.position
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) > shot.radius + enemy.radius:
			continue
		shot.struck.append(enemy)
		damage(enemy, shot.damage)
		if not shot.is_charged:
			shot.life = 0.0
			shot.position = at
			break
	if not wall.is_empty():
		shot.life = 0.0
	if shot.life <= 0.0:
		shot_ended.emit(shot)


func _update_spray(step: float) -> void:
	spray = Vector2.ZERO
	if not player.attack.is_spraying or player.is_aiming_rebound:
		return
	var element := player.temperature.state()
	var from := player.chest()
	var reach := player.tuning.spray_reach
	var way := aim(reach + 20.0, element == KelvinState.ICE)
	spray = way * open_distance(from, way, reach)
	if element == KelvinState.FIRE:
		_thermal.burn(Rect2(from, Vector2.ZERO).expand(from + spray + way * 4.0).grow_individual(0, 10, 0, 10), player.attack_side())
	for enemy in enemies:
		var offset := enemy.target.position - from
		if enemy.is_gone or offset.length() > reach + enemy.radius:
			continue
		# Close up, everything in front of him counts.
		if absf(way.angle_to(offset)) > SPRAY_SPREAD and (offset.length() > 34.0 or way.dot(offset) < 0.0):
			continue
		if not _ray(from, enemy.target.position).is_empty():
			continue
		if element == KelvinState.FIRE:
			damage(enemy, FLAME_DAMAGE * step)
		else:
			freeze(enemy)


func damage(enemy: Enemy, amount: float) -> void:
	if enemy.is_gone:
		return
	enemy.flash = 1.0
	enemy.health -= amount
	var was_frozen := enemy.target.is_frozen
	if enemy.health > 0.0 and not was_frozen:
		hit.emit(enemy.target.position, enemy.target.element)
		return
	enemy.is_gone = true
	enemy.warning = 0.0
	enemy.target.rest = enemy.target.return_time
	_thaw(enemy, false)
	killed.emit(enemy.target.position, enemy.target.element, was_frozen)


## Turns an enemy into a block of ice that Kelvin can stand on.
func freeze(enemy: Enemy) -> void:
	enemy.frozen_left = player.tuning.frozen_time
	if enemy.target.is_frozen:
		return
	enemy.target.is_frozen = true
	enemy.target.wobble = Vector2.ZERO
	enemy.warning = 0.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(BLOCK_SIZE.x, 8.0)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = true
	enemy.block = StaticBody2D.new()
	enemy.block.position = enemy.target.position - Vector2(0, BLOCK_SIZE.y * 0.5 - 4.0)
	enemy.block.collision_layer = 0
	enemy.block.set_collision_layer_value(Player.ONE_WAY_LAYER, true)
	enemy.block.add_child(collider)
	add_child(enemy.block)
	froze.emit(enemy)


func _thaw(enemy: Enemy, is_awake: bool) -> void:
	if not enemy.target.is_frozen:
		return
	enemy.target.is_frozen = false
	enemy.block.queue_free()
	enemy.block = null
	if is_awake:
		thawed.emit(enemy)
