class_name CombatField
extends Node2D
## Enemies, Kelvin's shots and enemy flames: who hits whom. CombatEffects draws it.

signal hit(at: Vector2)
signal killed(enemy: Enemy)
signal shot_ended(shot: Shot)

class Shot:
	var position := Vector2.ZERO
	var side := 1
	var flown := 0.0
	var is_over := false

const HAND := 14.0
const SHOT_RADIUS := 5.0
## About half a screen. Past this a shot is gone and the next can be fired.
const SHOT_RANGE := 340.0
const RETURN_TIME := 6.0
const BODY := Vector2(16, 40)

## Every kind of enemy, by the name level files use.
var kinds := {"drone": Drone}
var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var player: Player
var _thermal: ThermalField


func build(level: LevelData, target_player: Player, thermal: ThermalField) -> void:
	player = target_player
	_thermal = thermal
	for data in level.enemies:
		var enemy: Enemy = kinds[data.kind].new()
		enemy.home = data.at
		enemy.roam = data.roam
		enemy.return_time = RETURN_TIME if data.returns else INF
		enemy.reset()
		enemies.append(enemy)
	player.attack.fired.connect(_fire)
	player.respawned.connect(start_over)


func start_over() -> void:
	shots.clear()
	for enemy in enemies:
		enemy.reset()


## Thorns do not block an enemy's view, only solid ground and ice do.
func can_see(from: Vector2, to: Vector2) -> bool:
	return _ray(from, to, Player.SOLID_BIT).is_empty()


## How far something can go before ground or thorns, up to `reach`.
func open_distance(from: Vector2, way: Vector2, reach: float) -> float:
	var found := _ray(from, from + way * reach, Player.SOLID_BIT | Player.THORN_BIT)
	return reach if found.is_empty() else from.distance_to(found.position)


func _ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


func hand() -> Vector2:
	return player.chest() + Vector2(player.attack_side() * HAND, 0.0)


## A recorded run shoots through this too.
func _fire() -> void:
	var shot := Shot.new()
	# It starts inside him, so nothing right in front is ever skipped.
	shot.position = player.chest()
	shot.side = player.attack_side()
	shots.append(shot)
	player.attack.shots_out = shots.size()


func _physics_process(delta: float) -> void:
	if player == null or player.is_out:
		return
	var step := delta * (ReboundField.AIM_SPEED if player.is_aiming_rebound else 1.0)
	for enemy in enemies:
		_update_enemy(enemy, step)
		if player.is_out:
			return
	for shot in shots:
		_move_shot(shot, step)
	shots = shots.filter(func(s: Shot) -> bool: return not s.is_over)
	player.attack.shots_out = shots.size()


func _update_enemy(enemy: Enemy, step: float) -> void:
	enemy.flash = move_toward(enemy.flash, 0.0, step * 7.0)
	if enemy.is_gone:
		enemy.rest -= step
		if enemy.rest <= 0.0:
			enemy.reset()
		return
	enemy.update(step, player, self)
	var body := Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	if enemy.flame.size.x > 0.0:
		_thermal.burn(enemy.flame.grow_individual(4, -6, 4, -6), enemy.side)
		if enemy.flame.intersects(body):
			player.hurt(enemy.position, KelvinState.FIRE)
			return
	if enemy.position.distance_to(enemy.position.clamp(body.position, body.end)) >= enemy.radius * 0.8:
		return
	if player.is_burning():
		damage(enemy, enemy.health)
	else:
		player.hurt(enemy.position, KelvinState.FLOW) # A bump only knocks him back.


func _move_shot(shot: Shot, step: float) -> void:
	var from := shot.position
	var far := player.tuning.blast_speed * step
	var to := from + Vector2(shot.side * far, 0)
	var wall := _ray(from, to, Player.SOLID_BIT | Player.THORN_BIT)
	if not wall.is_empty():
		to = wall.position
	var struck: Enemy = null
	var nearest := INF
	for enemy in enemies:
		if enemy.is_gone:
			continue
		var close := Geometry2D.get_closest_point_to_segment(enemy.position, from, to)
		if close.distance_to(enemy.position) <= SHOT_RADIUS + enemy.radius and absf(enemy.position.x - from.x) < nearest:
			nearest = absf(enemy.position.x - from.x)
			struck = enemy
	shot.position = to
	shot.flown += far
	if struck != null:
		shot.position = Vector2(struck.position.x - shot.side * struck.radius * 0.7, shot.position.y)
		damage(struck, 1.0)
	if struck != null or not wall.is_empty():
		shot.is_over = true
		shot_ended.emit(shot)
	elif shot.flown > SHOT_RANGE:
		shot.is_over = true


func damage(enemy: Enemy, amount: float) -> void:
	if enemy.is_gone:
		return
	enemy.flash = 1.0
	enemy.health -= amount
	if enemy.health > 0.0:
		hit.emit(enemy.position)
	else:
		remove(enemy)


func remove(enemy: Enemy) -> void:
	enemy.is_gone = true
	enemy.warning = 0.0
	enemy.flame = Rect2()
	enemy.rest = enemy.return_time
	killed.emit(enemy)
