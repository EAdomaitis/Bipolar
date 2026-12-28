class_name BossBot
extends RefCounted
## Fights bosses the way a careful player would. It looks half a second ahead at every move it could make, throws out
## those that end in a hit, and picks the one that brings it closest to where it wants to be. It proves a fight can be won.

const LOOK := 0.62
const STEP := 0.05
const MOVES: Array[String] = ["", "l", "r", "j", "lj", "rj", "ls", "rs"]
const RUN := 240.0

var room: MovementRoom
var boss: Enemy
var arena: Rect2
var hits := 0
var _was := Vector2.ZERO
var _speed := Vector2.ZERO
var _tick := 0
var _aimed := 0
var _jump_left := 0
var _was_jumping := false
var _dash_wait := 0
## The way it is running, and for how long. Changing its mind costs more the sooner it does it.
var _way := 0
var _ran := 99
## How strongly it sticks to the way it is running. TURN_COST tries another value, to look for a faster Claude time.
## Steps left of standing still to shoot after turning to face the boss.
var _planted := 0
const PLANT := 14
var turn_cost := float(OS.get_environment("TURN_COST")) if OS.has_environment("TURN_COST") else 45.0


func _init(target: MovementRoom, enemy: Enemy, space := Rect2()) -> void:
	room = target
	boss = enemy
	arena = space if space.size.x > 0.0 else enemy.arena
	room.player.was_hurt.connect(func(_e: StringName) -> void: hits += 1)


## The keys for this step.
func keys() -> String:
	_tick += 1
	_dash_wait -= 1
	var player := room.player
	_speed = _speed.lerp((boss.position - _was) * 60.0, 0.5) if _was != Vector2.ZERO else Vector2.ZERO
	_was = boss.position
	if player.is_aiming_rebound:
		_aimed += 1
		# Toward the middle, unless the boss stands there and says to get away.
		var is_right := player.global_position.x > arena.get_center().x
		var is_away: bool = boss.has_method("bot_launches_away") and boss.call("bot_launches_away")
		return ("l" if is_right != is_away else "r") + ("k" if _aimed < 9 else "")
	_aimed = 0
	var plan := _plan()
	if plan.get("grab", false) and not player.is_on_floor():
		var near := player.rebound_field.nearest(player.chest(), 56.0)
		if near != null and near.position.distance_to(plan.touch) < 40.0:
			return "k"
	if _jump_left > 0:
		_jump_left -= 1
	var best := ""
	var least := INF
	var stay := _cost("", plan, LOOK)
	for move in MOVES:
		if move.contains("j") and not player.is_on_floor() and _jump_left <= 0:
			continue
		if move.contains("s") and _dash_wait > 0:
			continue
		var cost := INF
		for lasts: float in ([0.12, 0.3, LOOK] if move.contains("l") or move.contains("r") else [LOOK]):
			cost = minf(cost, _cost(move, plan, lasts))
		var way := int(move.contains("r")) - int(move.contains("l"))
		if way == -_way and way != 0:
			cost += turn_cost * maxf(1.0 - _ran / 30.0, 0.0) + 8.0
		if cost < least:
			least = cost
			best = move
	# He has turned to shoot: only a coming hit moves him off the spot.
	if _planted > 0:
		_planted -= 1
		if stay < 250.0 and not best.contains("j"):
			best = ""
	var chosen := int(best.contains("r")) - int(best.contains("l"))
	_ran = _ran + 1 if chosen == _way or chosen == 0 else 0
	_way = chosen if chosen != 0 else _way
	if best.contains("j") and player.is_on_floor():
		_jump_left = 20
	if best.contains("s"):
		_dash_wait = 26
	var held := best
	if _jump_left > 0 and not held.contains("j"):
		held += "j"
	if held.contains("j") and player.is_on_floor() and _was_jumping:
		held = held.replace("j", "")
	_was_jumping = held.contains("j")
	var attack := _attack(plan)
	if attack.contains("l") or attack.contains("r"):
		if chosen != 0 and stay >= 250.0:
			attack = attack.replace("l", "").replace("r", "") # Getting away comes first.
		else:
			held = held.replace("l", "").replace("r", "")
			_planted = PLANT
			_way = 1 if attack.contains("r") else -1
			_ran = 0
	return held + attack


## {"x": where to stand, "up": height to reach or INF, "attack": "", "tap" or "hold", "face": side to look}
func _plan() -> Dictionary:
	if boss.has_method("bot_plan"):
		return boss.call("bot_plan", room.player)
	var far := 150.0
	var from_right := room.player.global_position.x > boss.position.x
	var x := boss.position.x + (far if from_right else -far)
	if x < arena.position.x + 24.0 or x > arena.end.x - 24.0:
		x = boss.position.x + (-far if from_right else far)
	var plan := {"x": x, "attack": "tap"}
	var above := room.player.global_position.y - boss.body().end.y
	if above > 30.0:
		plan["touch"] = Vector2(x, boss.position.y + 6.0) # Too high for a level shot, so it jumps.
	return plan


func _attack(plan: Dictionary) -> String:
	var what: String = plan.get("attack", "tap")
	var player := room.player
	# Ice or fire he has no use for goes out with a charged shot, before a second hit of it can end him.
	if player.temperature.state() != KelvinState.FLOW and not plan.get("keep", false):
		return "a" if player.attack.charge < 1.0 else ""
	if what == "":
		return ""
	var way: int = plan.get("face", 1 if boss.body().get_center().x > player.global_position.x else -1)
	var turn := ""
	if player.facing != way and absf(player.velocity.x) < 30.0:
		turn = "r" if way > 0 else "l"
	if what == "hold":
		return turn + ("a" if player.attack.charge < 1.0 or player.facing != way else "")
	return turn + "t"


## How bad it is to make a move and hold its direction for `lasts` seconds.
func _cost(move: String, plan: Dictionary, lasts: float) -> float:
	var player := room.player
	var at := player.global_position
	var vy := player.velocity.y
	var on := player.is_on_floor()
	var tops := _surfaces()
	var way := float(move.contains("r")) - float(move.contains("l"))
	var dash := 0.15 if move.contains("s") else 0.0
	if move.contains("j") and on:
		vy = -500.0
	var is_held := move.contains("j")
	var cost := 0.0
	if move.contains("s"):
		cost += 30.0
	if move.contains("j"):
		cost += 6.0
	var nearest := INF
	var t := 0.0
	while t < LOOK:
		t += STEP
		if dash > 0.0:
			dash -= STEP
			at.x += (way if way != 0.0 else float(player.facing)) * 520.0 * STEP
			vy = 0.0
		else:
			at.x += way * RUN * STEP if t <= lasts else 0.0
			vy += (1562.0 if vy < 0.0 and is_held else 2656.0) * STEP
			var next := at.y + vy * STEP
			if vy > 0.0:
				for top in tops:
					if at.y <= top.position.y + 1.0 and next >= top.position.y and at.x > top.position.x - 7.0 and at.x < top.end.x + 7.0:
						next = top.position.y
						vy = 0.0
			at.y = next
		if plan.has("touch"):
			nearest = minf(nearest, (at + Vector2(0, -20)).distance_to(plan.touch))
		at.x = clampf(at.x, arena.position.x + 9.0, arena.end.x - 9.0)
		var hit := _hit(at, t) if t > 0.1 and t > player._safe_left else 0.0
		cost += 900.0 * hit * (1.3 - t)
	cost += absf(at.x - plan.x) * 0.6
	if plan.has("touch"):
		cost += nearest
	if plan.has("up"):
		cost += absf(at.y - plan.up) * 0.5
	# Corners are bad places to be.
	cost += maxf(60.0 - (at.x - arena.position.x), 0.0) * 0.4 + maxf(60.0 - (arena.end.x - at.x), 0.0) * 0.4
	return cost


func _surfaces() -> Array[Rect2]:
	var tops: Array[Rect2] = [Rect2(arena.position.x, arena.end.y, arena.size.x, 1)]
	tops.append_array(room.level.platforms)
	tops.append_array(room.combat.blocks.areas())
	for rock in room.level.solids:
		tops.append(rock)
	for piece in room.pieces.pieces:
		if piece.data.kind == "vine" and not piece.get("is_gone"):
			tops.append(piece.area("box"))
	return tops


## 0 for no hit, 1 for a hit, and more for one that would end him.
func _hit(feet: Vector2, t: float) -> float:
	var state := room.player.temperature.state()
	var worst := 0.0
	var body := Rect2(feet.x - 12.0, feet.y - 42.0, 24.0, 44.0)
	for enemy in room.combat.enemies:
		if not enemy.is_gone and enemy.is_harmful and enemy.is_awake:
			var area := enemy.body()
			if enemy == boss:
				# A boss can say where its wind-up leads, as a player learns to read it.
				if boss.has_method("bot_ahead"):
					area = boss.call("bot_ahead", t)
				else:
					area.position += _speed * t
			if area.grow(4.0).intersects(body):
				worst = maxf(worst, _harm(state, enemy.touch))
	for threat in room.combat.threats.all:
		if threat.is_friendly:
			continue
		var now := maxf(t - threat.delay, 0.0)
		var at := threat.position + threat.velocity * now + Vector2(0, threat.pull * now * now * 0.5)
		if now > 0.0 and Rect2(at - threat.half, threat.half * 2.0).grow(3.0).intersects(body):
			worst = maxf(worst, _harm(state, threat.element))
	return worst


## Too much of one element ends him, and so does a second plain hit. While he is cracked, the other kind seals him.
func _harm(state: StringName, element: StringName) -> float:
	if element == KelvinState.FLOW:
		return 4.0 if room.player.is_cracked else 1.0
	if element == state:
		return 4.0
	return 0.3 if room.player.is_cracked else 1.0
