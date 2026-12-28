class_name ReboundField
extends Node2D
## Everything Kelvin can rebound off: floating, moving and fired targets.
## Slows itself down while the player is aiming. Ice and fire ones also shift his temperature.

class Target:
	var position := Vector2.ZERO
	var was_at := Vector2.INF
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
	var element := KelvinState.FLOW
	## A moth is used up by a rebound, and another flies in later.
	var is_moth := false
	## How long it stays away once used. INF means until Kelvin starts again.
	var return_time := 0.0
	var since_used := 0.0
	## Something else draws it, such as an icicle. It only gets the glow, never the training orb.
	var has_own_look := false

const AIM_SPEED := 0.08
const REUSE_DELAY := 0.35
const MOTH_RETURN := 4.0
const SHOT_LIFE := 9.0
const ORBS := {
	KelvinState.FLOW: preload("res://art/sprites/rebound_target.png"),
	KelvinState.ICE: preload("res://art/sprites/rebound_target_ice.png"),
	KelvinState.FIRE: preload("res://art/sprites/rebound_target_fire.png"),
}
const MOTHS := {
	KelvinState.FLOW: preload("res://art/sprites/moth.png"),
	KelvinState.ICE: preload("res://art/sprites/moth_ice.png"),
	KelvinState.FIRE: preload("res://art/sprites/moth_fire.png"),
}
const MOTH_CELL := Vector2(104, 106)
const MOTH_FPS := 24.0
const ART_SIZE := 28.0
const GOLD := ReboundGlow.GOLD
const HOT := ReboundGlow.HOT
const REACH_RING := 21.0

var targets: Array[Target] = []
var player: Player
var _shooters: Array[Dictionary] = []
var _reached: Target
var _reached_for := 0.0


func build(level: LevelData, target_player: Player) -> void:
	player = target_player
	player.rebound_field = self
	targets.clear()
	_shooters.clear()
	for data in level.targets:
		if data.type == "shooter":
			_shooters.append({"at": data.at, "velocity": data.velocity, "every": data.every, "wait": 0.2, "element": data.element, "is_moth": data.is_moth})
			continue
		var target := Target.new()
		target.position = data.at
		target.home = data.at
		target.goal = data.get("to", data.at)
		target.travel_time = data.get("time", 0.0)
		target.element = data.element
		target.is_moth = data.is_moth
		target.return_time = MOTH_RETURN if target.is_moth else REUSE_DELAY
		targets.append(target)
	if not player.respawned.is_connected(_refill):
		player.respawned.connect(_refill)


## Every used moth is back when Kelvin starts again.
func _refill() -> void:
	for target in targets:
		target.rest = 0.0


static func color_of(element: StringName) -> Color:
	return GOLD if element == KelvinState.FLOW else KelvinState.COLORS[element]


## Back to how the level began, so every timed run is the same.
func start_over() -> void:
	targets = targets.filter(func(t: Target) -> bool: return not t.is_shot)
	for target in targets:
		target.rest = 0.0
		target.clock = 0.0
		target.position = target.home
	for shooter in _shooters:
		shooter.wait = 0.2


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
	target.rest = target.return_time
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
			shot.element = shooter.element
			shot.is_moth = shooter.is_moth
			shot.return_time = MOTH_RETURN if shot.is_moth else REUSE_DELAY
			shot.life = SHOT_LIFE
			targets.append(shot)
	for target in targets:
		target.rest -= step
		target.since_used = target.since_used + step if target.rest > 0.0 else 0.0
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
	_reached_for = _reached_for + get_process_delta_time() if active == _reached else 0.0
	_reached = active
	for shooter in _shooters:
		ShotSpawner.draw(self, shooter, MOTHS[shooter.element] if shooter.is_moth else null, ORBS[shooter.element], color_of(shooter.element), now)
	for target in targets:
		var ready := target.rest <= 0.0
		var is_active := target == active
		var color := HOT if is_active else color_of(target.element)
		var fade := 1.0 if ready else 0.35
		var bob := Vector2.ZERO if target.is_shot else Vector2(0, sin(now * 2.2 + target.home.x) * 1.5)
		var at := Smooth.between(target.was_at, target.position) + bob
		if target.is_moth:
			_draw_moth(target, at, is_active, now)
			if ready:
				ReboundGlow.sparks(self, at, 23.0, now + target.home.x, 0.8)
			continue
		if target.has_own_look:
			var left := _energy_left(target)
			draw_circle(at, 17.0 * left, Color(GOLD, 0.12))
			ReboundGlow.sparks(self, at, 21.0 * left, now)
			continue
		draw_circle(at, 20.0, Color(color, 0.10 * fade))
		target.spin += get_process_delta_time() * (6.0 if is_active else 1.2)
		var size := ART_SIZE * (1.0 + target.pop * 0.35 + (0.12 if is_active else 0.0)) * _energy_left(target)
		draw_set_transform(at, target.spin)
		draw_texture_rect(ORBS[target.element], Rect2(-size * 0.5, -size * 0.5, size, size), false, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
		if target.pop > 0.0:
			draw_arc(at, 12.0 + (1.0 - target.pop) * 30.0, 0, TAU, 32, Color(HOT, target.pop * 0.8), 2.0)
	if active != null and not player.is_aiming_rebound:
		ReboundGlow.arrows(self, Smooth.between(active.was_at, active.position), REACH_RING, _reached_for, now)
	if player.is_aiming_rebound:
		_draw_aim()


## Fades out when used and fades back in just before it returns.
func _draw_moth(target: Target, at: Vector2, is_active: bool, now: float) -> void:
	var fade := 1.0
	if target.rest > 0.0:
		fade = maxf(1.0 - target.since_used * 5.0, 1.0 - target.rest / 0.5)
	if fade <= 0.0:
		return
	var color := color_of(target.element)
	draw_circle(at, 24.0, Color(color, 0.12 * fade))
	draw_circle(at, 17.0, Color(color, 0.14 * fade))
	var art: Texture2D = MOTHS[target.element]
	var frame := posmod(int(now * MOTH_FPS + target.home.x), 8)
	var grow := (1.12 if is_active else 1.0) * (1.0 + target.pop * 0.6)
	draw_set_transform(at, 0.0, Vector2.ONE * grow)
	draw_texture_rect_region(art, Rect2(-MOTH_CELL * 0.25, MOTH_CELL * 0.5), Rect2(Vector2(MOTH_CELL.x * frame, 0), MOTH_CELL), Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)


## Size of a target from 0 to 1: it drains while Kelvin aims, vanishes on launch, then regrows.
## A fired target keeps its size because it is thrown away instead.
func _energy_left(target: Target) -> float:
	if player.is_aiming_rebound and target == player.rebound_target:
		return lerpf(0.4, 1.0, clampf(player.rebound_time_left() / maxf(player.tuning.rebound_aim_time, 0.01), 0.0, 1.0))
	if target.rest > 0.0 and not target.is_shot:
		return 1.0 - target.rest / REUSE_DELAY
	return 1.0


func _draw_aim() -> void:
	var origin := player.shown_chest()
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
