class_name Minotaur
extends Boss
## The ice world's boss. Only fire hurts him. Every blizzard he throws leaves ice behind, and the ice leads up to the
## lantern. Palm down means jump, palm up means stay low.

const RUN := 430.0
const TALL_BOX := Rect2(-44, -186, 88, 186)
## Head down, he is lower.
const LOW_BOX := Rect2(-46, -112, 92, 112)
const STUN := 2.4
const ICE_LIFE := 11.0
## Where the ice he leaves stands: from the middle of the arena, how high, and how wide.
const LOW_ICE: Array[Vector3] = [Vector3(-150, 42, 58), Vector3(-82, 84, 54), Vector3(-14, 122, 54)]
const HIGH_ICE: Array[Vector3] = [Vector3(130, 64, 60), Vector3(66, 122, 56)]

var is_stunned := false


func _init() -> void:
	super()
	title = "THE MINOTAUR"
	max_health = 40.0
	box = TALL_BOX
	chip_damage = 0.0
	touch = KelvinState.ICE
	pause = 1.0
	stages = [0.68, 0.36]
	plans = [[&"low", &"high", &"stomp", &"charge"], [&"high", &"low", &"charge", &"stomp", &"low"], [&"low", &"stomp", &"high", &"charge", &"charge"]]


func reset() -> void:
	super()
	is_stunned = false
	box = TALL_BOX
	side = -1


func takes(element: StringName, _kind: int) -> float:
	return 0.0 if element != KelvinState.FIRE else 1.7 if is_stunned else 1.0


func new_phase() -> void:
	pause = [1.0, 0.8, 0.55][phase - 1]
	if phase == 2 and field.room != null:
		field.room.climate.add_zone(arena, "cold", 6.0)


func rest_step(player: Player) -> void:
	face(player)
	# He keeps near a wall, so the middle stays free for climbing.
	position.x = move_toward(position.x, _wall(), 60.0 * _step)


func _wall() -> float:
	return arena.end.x - 84.0 if position.x > middle() else arena.position.x + 84.0


func _leave_ice(spots: Array[Vector3]) -> void:
	for spot in spots:
		field.blocks.add(Rect2(middle() + spot.x - spot.z * 0.5, ground() - spot.y, spot.z, spot.y), ICE_LIFE)


func low(player: Player) -> void:
	if t < 0.05:
		face(player)
	if warn(1.0 if phase < 3 else 0.8):
		return
	var index := beat(1.0 if phase < 3 else 0.8, 0.62, mini(phase, 2))
	if index >= 0:
		field.threats.wave(Vector2(position.x + side * 60.0, ground()), side * (330.0 + phase * 25.0), KelvinState.ICE, 30.0)
		field.slammed.emit(Vector2(position.x + side * 70.0, ground()))
	if once(1.5):
		_leave_ice(LOW_ICE)
	if t > 2.0:
		done()


## A wall of wind from his head down to just above a standing Kelvin.
func high(player: Player) -> void:
	if t < 0.05:
		face(player)
	if warn(1.0 if phase < 3 else 0.8):
		return
	var index := beat(1.0, 0.09, 12)
	if index >= 0:
		var y := ground() - 66.0 - (index * 5 % 8) * 16.0
		field.threats.throw(Vector2(position.x + side * 60.0, y), Vector2(side * 380.0, 0), KelvinState.ICE, &"icicle", 6.0)
	if once(1.6):
		_leave_ice(HIGH_ICE)
	if t > 2.4:
		done()


func stomp(player: Player) -> void:
	if warn(0.8):
		return
	if once(0.8):
		field.slammed.emit(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			field.threats.wave(Vector2(position.x + way * 40.0, ground()), way * 390.0, KelvinState.FLOW, 22.0)
		for i in 3 + phase:
			var x := arena.position.x + 40.0 + fposmod(player.global_position.x - arena.position.x + (i - 1) * 88.0, arena.size.x - 80.0)
			var icicle := field.threats.throw(Vector2(x, arena.position.y + 14.0), Vector2(0, 40), KelvinState.ICE, &"icicle", 8.0)
			icicle.delay = 0.7 + i * 0.12
			icicle.pull = 800.0
	if t > 1.7:
		done()


func charge(player: Player) -> void:
	if is_stunned:
		if t > STUN:
			is_stunned = false
			done()
		return
	if t < 1.3:
		warn(1.3)
		face(player)
		# His stamping shakes ice up. From the second step a jump clears him.
		if once(0.15):
			_leave_ice(LOW_ICE if phase % 2 == 1 else HIGH_ICE)
		return
	box = LOW_BOX
	position.x += side * RUN * _step
	var edge := arena.end.x - 62.0 if side > 0 else arena.position.x + 62.0
	if (position.x - edge) * side >= 0.0:
		position.x = edge
		is_stunned = true
		box = TALL_BOX
		t = 0.0
		field.slammed.emit(position + Vector2(side * 40.0, -90.0))


## The pictures between two poses: which sheet (0 blizzard, 1 body) and which frame. -1 for none.
func _between() -> Vector2i:
	match act:
		&"low":
			return Vector2i(0, 0) if t < 0.12 else Vector2i(0, 1) if absf(t - 1.0) < 0.07 else Vector2i(0, 2) if t > 1.75 else Vector2i(-1, 0)
		&"high":
			return Vector2i(0, 3) if t < 0.12 else Vector2i(0, 4) if absf(t - 1.0) < 0.07 else Vector2i(0, 5) if t > 2.1 else Vector2i(-1, 0)
		&"stomp":
			return Vector2i(1, 0) if t < 0.12 else Vector2i(1, 1) if t > 1.4 else Vector2i(-1, 0)
		&"charge":
			if is_stunned:
				return Vector2i(1, 4) if t < 0.3 else Vector2i(1, 5) if t > STUN - 0.4 else Vector2i(-1, 0)
			if warning <= 0.0:
				return [Vector2i(-1, 0), Vector2i(1, 2), Vector2i(-1, 0), Vector2i(1, 3)][int(clock * 12.0) % 4]
	return Vector2i(-1, 0)


func pictures() -> Array[StringName]:
	return [&"minotaur_attack", &"minotaur_body", &"minotaur_damage", &"minotaur_rage_attack", &"minotaur_rage_body", &"minotaur_walk", &"minotaur_blizzard_between", &"minotaur_body_between"]


func look() -> Dictionary:
	var sheet := &"minotaur_attack"
	var frame := int(clock * 1.6) % 2
	match act:
		&"low":
			frame = 2 if warning > 0.0 else 3
		&"high":
			frame = 4 if warning > 0.0 else 5
		&"stomp":
			sheet = &"minotaur_body"
			frame = 0 if warning > 0.0 else 1
		&"charge":
			sheet = &"minotaur_body"
			frame = 5 if is_stunned else 2 if warning > 0.0 else 3 + int(clock * 7.0) % 2
		_:
			if absf(position.x - _wall()) > 2.0 and phase < 3:
				sheet = &"minotaur_walk"
				frame = int(clock * 6.0) % 6
			elif flash > 0.3 and phase < 3:
				sheet = &"minotaur_damage"
				frame = 0
			elif phase == 2:
				sheet = &"minotaur_damage"
				frame = 1
	if phase < 3:
		var between := _between()
		if between.x >= 0:
			sheet = &"minotaur_blizzard_between" if between.x == 0 else &"minotaur_body_between"
			frame = between.y
	if phase == 3:
		var raging := StringName(String(sheet).replace("minotaur_", "minotaur_rage_"))
		if EnemySheets.has(raging):
			sheet = raging
		elif act == &"rest":
			sheet = &"minotaur_damage"
			frame = 2
	if is_gone:
		sheet = &"minotaur_damage"
		frame = 4
	var shiver := sin(clock * 80.0) * 2.0 * warning if act == &"charge" else 0.0
	return {"sheet": sheet, "frame": frame, "at": Vector2(shiver, 0), "size": Vector2(1.0, 1.0 + sin(clock * 3.0) * 0.008)}


## For the bot: up the ice to the lantern, then fire at him.
func bot_plan(player: Player) -> Dictionary:
	if player.temperature.state() == KelvinState.FIRE:
		var side_ := 1.0 if player.global_position.x > position.x else -1.0
		return {"x": position.x + side_ * 115.0, "attack": "tap", "keep": true}
	var lantern: Vector2 = field.room.pieces.pieces[0].point("at")
	if act == &"charge" and not is_stunned:
		var row: Array[Vector3] = LOW_ICE if phase % 2 == 1 else HIGH_ICE
		var spot := row[0 if ground() - player.global_position.y < row[0].y - 6.0 else 1]
		return {"x": middle() + spot.x, "up": ground() - spot.y, "attack": ""}
	if player.global_position.y < ground() - 70.0 or field.blocks.count() > 0:
		# Climb the row of ice one step at a time.
		var steps: Array[Vector3] = LOW_ICE if field.blocks.has_at(Rect2(middle() + LOW_ICE[0].x - 29.0, ground() - 42.0, 58, 42)) else HIGH_ICE
		var height := ground() - player.global_position.y
		for spot in steps:
			if spot.y > height + 12.0:
				return {"x": middle() + spot.x, "up": ground() - spot.y, "attack": ""}
		return {"x": player.global_position.x, "touch": lantern, "attack": ""}
	return {"x": middle() + (-200.0 if position.x > middle() else 200.0), "attack": ""}
