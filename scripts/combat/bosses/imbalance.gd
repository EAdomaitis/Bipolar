class_name Imbalance
extends Boss
## The last boss: ice and fire in one body, pulling itself apart. One health bar for both halves.
## Ice only feels fire, and fire only feels ice. Flow does nothing. Kelvin gets the state he needs by being hit once
## by one half, or safely, by launching off one of the big slow orbs. A second hit from the same half is too much.
## This is the ice half and the mind of both. ImbalanceHalf is the fire half.

const APART := 240.0

var half: ImbalanceHalf
var is_whole := false
var is_swapped := false
var _turn_count := 0


func _init() -> void:
	super()
	title = "THE IMBALANCE"
	max_health = 80.0
	box = Rect2(-26, -170, 52, 170)
	pause = 0.8
	touch = KelvinState.ICE
	chip_damage = 0.0
	stages = [0.7, 0.36]
	plans = [[&"gift", &"shards", &"embers", &"waves"], [&"join", &"gift", &"beams", &"rain", &"waves", &"gift", &"spiral"], [&"split", &"gift", &"shards", &"embers", &"cross", &"gift", &"waves", &"rain"]]


func reset() -> void:
	super()
	is_whole = false
	is_swapped = false
	side = 1


func partner() -> ImbalanceHalf:
	if half == null:
		for enemy in field.enemies:
			if enemy is ImbalanceHalf:
				half = enemy
	return half


func fall() -> void:
	if partner() != null and not half.is_gone:
		half.owner_fell = true
		field.remove(half)


## Joined, his left side is ice and his right side is fire.
func takes(element: StringName, _kind: int) -> float:
	if is_whole:
		var is_ice := (hit_at.x < position.x) != is_swapped
		return float(element == (KelvinState.FIRE if is_ice else KelvinState.ICE))
	return float(element == KelvinState.FIRE)


func place(is_ice: bool) -> Vector2:
	var way := -1.0 if is_ice != is_swapped else 1.0
	return Vector2(middle() + (0.0 if is_whole else way * APART), ground())


func update(step: float, player: Player, combat: CombatField) -> void:
	super(step, player, combat)
	if is_gone:
		return
	position = position.move_toward(place(true), 420.0 * step)
	var other := partner()
	if other != null and is_awake:
		other.is_awake = true
		other.position = other.position.move_toward(place(false), 420.0 * step)
		# Both halves share one health.
		if other.health < other.max_health:
			health -= other.max_health - other.health
			other.health = other.max_health
			flash = maxf(flash, 0.5)
			if health <= 0.0:
				combat.remove(self)
				return
	side = 1 if player.global_position.x > position.x else -1
	box = Rect2(-26, -170, 52, 170) if not is_whole else Rect2(-52, -230, 104, 230)


func rest_step(_player: Player) -> void:
	pass


func new_phase() -> void:
	pause = [0.8, 0.7, 0.5][phase - 1]
	field.threats.clear()


func join(_player: Player) -> void:
	warning = clampf(t, 0.0, 1.0)
	if once(0.2):
		is_whole = true
		partner().is_joined = true
	if once(0.9):
		slam(position)
		field.threats.ring(position + Vector2(0, -90), 14, 140.0, 0.0, KelvinState.ICE)
	if t > 1.6:
		done()


func split(_player: Player) -> void:
	warning = clampf(t, 0.0, 1.0)
	if once(0.4):
		is_whole = false
		is_swapped = true
		partner().is_joined = false
		slam(position)
	if t > 1.4:
		done()


func _hand(is_ice: bool) -> Vector2:
	return (position if is_ice or partner() == null else half.position) + Vector2(0, -96)


## Two slow orbs, one of each kind. Launching off one takes its element in without the harm.
func gift(player: Player) -> void:
	if warn(0.6):
		return
	if once(0.6):
		for is_ice: bool in [true, false]:
			var from := _hand(is_ice)
			var goal := Vector2(lerpf(from.x, player.global_position.x, 0.5) + (-40.0 if is_ice else 40.0), ground() - 84.0)
			var orb := field.threats.throw(from, (goal - from).normalized() * 95.0, KelvinState.ICE if is_ice else KelvinState.FIRE, &"orb", 12.0)
			orb.life = 5.0
			field.threats.make_grabbable(orb)
	if t > 2.0:
		done()


func shards(player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 0.5, 1 + phase)
	if index >= 0:
		aimed(player.chest(), _hand(true), 5, 0.22, 240.0, KelvinState.ICE, &"icicle", 6.0)
	if t > 0.9 + 0.5 * (1 + phase):
		done()


func embers(player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 0.24, 4 + phase)
	if index >= 0:
		var from := _hand(false)
		var goal := player.global_position + Vector2([0, 80, -80, 40, -40, 120, -120][index], -10)
		var coal := field.threats.throw(from, Vector2(goal.x - from.x, goal.y - from.y - 320.0), KelvinState.FIRE, &"orb", 7.0)
		coal.pull = 640.0
	if t > 2.6:
		done()


## Ice along the floor from one side, and fire from the other.
func waves(_player: Player) -> void:
	if warn(0.8):
		return
	for i in 1 + int(phase > 1):
		if once(0.8 + i * 0.9):
			var ice_way := 1.0 if place(true).x < middle() + 1.0 else -1.0
			slam(Vector2(middle(), ground()))
			field.threats.wave(Vector2(middle() - ice_way * (arena.size.x * 0.5 - 30.0), ground()), ice_way * 260.0, KelvinState.ICE, 26.0)
			field.threats.wave(Vector2(middle() + ice_way * (arena.size.x * 0.5 - 30.0), ground()), -ice_way * 260.0, KelvinState.FIRE, 26.0)
	if t > 2.7:
		done()


## Low on one side, high on the other.
func beams(_player: Player) -> void:
	if warn(0.9):
		return
	var index := beat(0.9, 0.12, 10)
	if index >= 0:
		var is_flipped := _turn % 2 == 0
		for way: int in [-1, 1]:
			var is_low := (way > 0) == is_flipped
			var y := ground() - (18.0 if is_low else 80.0 + (index % 4) * 18.0)
			if not is_low or index % 5 < 2:
				field.threats.throw(Vector2(position.x + way * 60.0, y), Vector2(way * 300.0, 0), KelvinState.ICE if (way < 0) != is_swapped else KelvinState.FIRE, &"icicle" if (way < 0) != is_swapped else &"orb", 7.0)
	if t > 2.6:
		done()


func rain(player: Player) -> void:
	if warn(0.6):
		return
	var index := beat(0.6, 0.24, 6 + phase)
	if index >= 0:
		drop(arena.position.x + fposmod(player.global_position.x - arena.position.x + index * 131.0, arena.size.x), 0.6, KelvinState.ICE if index % 2 else KelvinState.FIRE, &"icicle" if index % 2 else &"orb", 8.0)
	if t > 3.0:
		done()


func spiral(_player: Player) -> void:
	if warn(0.8):
		return
	var index := beat(0.8, 0.13, 22)
	if index >= 0:
		for i in 2:
			field.threats.throw(position + Vector2(0, -130), Vector2.from_angle(index * 0.33 + i * PI) * 135.0, KelvinState.ICE if i == 0 else KelvinState.FIRE, &"star", 5.0)
	if t > 4.0:
		done()


## Both at once.
func cross(player: Player) -> void:
	if warn(0.8):
		return
	var index := beat(0.8, 0.45, 4)
	if index >= 0:
		var is_ice := index % 2 == 0
		aimed(player.chest(), _hand(is_ice), 3, 0.3, 230.0, KelvinState.ICE if is_ice else KelvinState.FIRE, &"icicle" if is_ice else &"orb", 6.0)
	if t > 3.0:
		done()


func look() -> Dictionary:
	if is_whole:
		return {"sheet": &"imbalance", "flips": false, "size": Vector2(-0.78 if is_swapped else 0.78, 0.78 * (1.0 + sin(clock * 2.0) * 0.012)), "at": Vector2(sin(clock * 50.0) * 2.0 * warning, 0)}
	return {"sheet": &"ice_half", "at": Vector2(0, sin(clock * 1.8) * 3.0 - 3.0), "size": Vector2(1.0, 1.0 + 0.03 * warning), "tint": Color.WHITE.lerp(Color(1.4, 1.5, 1.6), warning)}


func draw_under(canvas: CanvasItem, time: float) -> void:
	if not is_awake or is_whole or partner() == null or half.is_gone:
		return
	# The chain that still holds them together.
	var from := position + Vector2(0, -100)
	var to := half.position + Vector2(0, -100)
	var points := PackedVector2Array()
	for i in 25:
		var part := i / 24.0
		points.append(from.lerp(to, part) + Vector2(0, sin(part * PI) * 26.0 + sin(part * 22.0 + time * 9.0) * 3.0))
	canvas.draw_polyline(points, Color(0.75, 0.3, 1.0, 0.25), 7.0)
	canvas.draw_polyline(points, Color(0.92, 0.65, 1.0, 0.85), 1.8)


func bot_plan(player: Player) -> Dictionary:
	var state := player.temperature.state()
	if state == KelvinState.FLOW:
		for threat in field.threats.all:
			if threat.target != null and not threat.is_friendly and threat.position.y > ground() - 120.0:
				return {"x": threat.position.x, "touch": threat.position, "grab": true, "attack": ""}
		return {"x": middle() + (-110.0 if player.global_position.x < middle() else 110.0), "attack": ""}
	var wants_ice := state == KelvinState.FIRE
	var goal := position if wants_ice or is_whole else half.position
	var way := 1.0 if place(true).x < middle() + 1.0 else -1.0
	var x := goal.x + (way if wants_ice else -way) * 130.0
	if is_whole:
		x = position.x + (-150.0 if wants_ice != is_swapped else 150.0)
	return {"x": x, "attack": "tap", "face": 1 if goal.x > x else -1}
