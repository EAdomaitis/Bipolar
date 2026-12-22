class_name ReboundField
extends Node2D
## Everything Kelvin can rebound off: floating, moving and fired targets.
## Slows itself down while the player is aiming. Prototype targets are all neutral.

class Target:
	var position := Vector2.ZERO
	var home := Vector2.ZERO
	var goal := Vector2.ZERO
	var travel_time := 0.0
	var velocity := Vector2.ZERO
	var is_shot := false
	var was_redirected := false
	var life := INF
	var rest := 0.0
	var clock := 0.0
	var pop := 0.0
	var spin := 0.0

const AIM_SPEED := 0.08
const REUSE_DELAY := 0.35
const SHOT_LIFE := 9.0
const ART := preload("res://art/sprites/rebound_target.png")
const ART_SIZE := 28.0
const GOLD := Color("ffd27a")
const HOT := Color("fff3d6")

var targets: Array[Target] = []
var player: Player
var _shooters: Array[Dictionary] = []


func build(level: LevelData, target_player: Player) -> void:
	player = target_player
	player.rebound_field = self
	targets.clear()
	_shooters.clear()
	for data in level.targets:
		if data.type == "shooter":
			_shooters.append({"at": data.at, "velocity": data.velocity, "every": data.every, "wait": 0.2})
			continue
		var target := Target.new()
		target.position = data.at
		target.home = data.at
		target.goal = data.get("to", data.at)
		target.travel_time = data.get("time", 0.0)
		targets.append(target)


## Closest usable target within `reach` that isn't behind a solid wall.
func nearest(from: Vector2, reach: float) -> Target:
	var best: Target = null
	var best_distance := reach
	for target in targets:
		var distance := from.distance_to(target.position)
		if target.rest > 0.0 or distance > best_distance:
			continue
		var ray := PhysicsRayQueryParameters2D.create(from, target.position, 1)
		if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			best = target
			best_distance = distance
	return best


## Kelvin goes one way; a fired target is thrown the other way.
func launch_from(target: Target, direction: Vector2) -> void:
	target.rest = REUSE_DELAY
	target.pop = 1.0
	if target.is_shot:
		target.velocity = -direction * 320.0
		target.was_redirected = true
		target.life = 2.0


func _physics_process(delta: float) -> void:
	var step := delta * (AIM_SPEED if player != null and player.is_aiming_rebound else 1.0)
	for shooter in _shooters:
		shooter.wait -= step
		if shooter.wait <= 0.0:
			shooter.wait += shooter.every
			var shot := Target.new()
			shot.position = shooter.at
			shot.velocity = shooter.velocity
			shot.is_shot = true
			shot.life = SHOT_LIFE
			targets.append(shot)
	for target in targets:
		target.rest -= step
		target.life -= step
		target.clock += step
		if target.is_shot:
			target.position += target.velocity * step
		elif target.travel_time > 0.0:
			var swing := 0.5 - 0.5 * cos(target.clock * PI / target.travel_time)
			target.position = target.home.lerp(target.goal, swing)
	targets = targets.filter(func(t: Target) -> bool: return t.life > 0.0)


func _process(delta: float) -> void:
	for target in targets:
		target.pop = move_toward(target.pop, 0.0, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var active := player.rebound_target if player.is_aiming_rebound else nearest(player.chest(), player.tuning.rebound_reach)
	for shooter in _shooters:
		draw_circle(shooter.at, 11.0, Color("3a2f5e"))
		draw_arc(shooter.at, 11.0, 0, TAU, 24, GOLD, 1.5)
	for target in targets:
		var ready := target.rest <= 0.0
		var is_active := target == active
		var color := HOT if is_active else GOLD
		var fade := 1.0 if ready else 0.35
		var bob := Vector2.ZERO if target.is_shot else Vector2(0, sin(now * 2.2 + target.home.x) * 1.5)
		var at := target.position + bob
		draw_circle(at, 20.0, Color(color, 0.10 * fade))
		target.spin += get_process_delta_time() * (6.0 if is_active else 1.2)
		var size := ART_SIZE * (1.0 + target.pop * 0.35 + (0.12 if is_active else 0.0)) * _energy_left(target)
		draw_set_transform(at, target.spin)
		draw_texture_rect(ART, Rect2(-size * 0.5, -size * 0.5, size, size), false, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
		if target.pop > 0.0:
			draw_arc(at, 12.0 + (1.0 - target.pop) * 30.0, 0, TAU, 32, Color(HOT, target.pop * 0.8), 2.0)
	if active != null and not player.is_aiming_rebound:
		draw_arc(active.position, 18.0, 0, TAU, 32, Color(HOT, 0.8), 1.0)
	if player.is_aiming_rebound:
		_draw_aim()


## Size of a target from 0 to 1: it drains while Kelvin aims, vanishes on launch, then regrows.
## A fired target keeps its size because it is thrown away instead.
func _energy_left(target: Target) -> float:
	if player.is_aiming_rebound and target == player.rebound_target:
		return lerpf(0.4, 1.0, clampf(player.rebound_time_left() / maxf(player.tuning.rebound_aim_time, 0.01), 0.0, 1.0))
	if target.rest > 0.0 and not target.is_shot:
		return 1.0 - target.rest / REUSE_DELAY
	return 1.0


func _draw_aim() -> void:
	var origin := player.chest()
	var direction := player.rebound_direction
	var path := player.tuning.rebound_path(direction)
	for i in range(1, path.size()):
		if i % 3 != 0:
			draw_line(origin + path[i - 1], origin + path[i], Color(HOT, 0.85 * (1.0 - float(i) / path.size())), 1.5)
	var tip := origin + direction * 40.0
	var side := direction.orthogonal() * 6.0
	draw_line(origin + direction * 16.0, tip, HOT, 3.0)
	draw_colored_polygon(PackedVector2Array([tip + direction * 9.0, tip + side, tip - side]), HOT)
	var left := clampf(player.rebound_time_left() / maxf(player.tuning.rebound_aim_time, 0.001), 0.0, 1.0)
	draw_arc(origin, 24.0, -PI / 2, -PI / 2 + TAU * left, 40, Color(GOLD, 0.9), 2.0)
