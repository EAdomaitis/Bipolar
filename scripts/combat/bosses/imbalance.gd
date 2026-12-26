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
		other.show_pose(3 if is_gone else _stance(false), warning if _stance(false) == 1 else 0.0)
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


## The drawing for one half, or for the whole body: 0 rest, 1 wind-up, 2 strike or burst, 3 beaten.
func _stance(is_ice: bool) -> int:
	if is_gone:
		return 3
	match act:
		&"gift":
			return 1 if warning > 0.0 else 2 if t < 1.15 else 0
		&"shards":
			return _strikes(is_ice, 0.7, 0.5, 1 + phase)
		&"embers":
			return _strikes(not is_ice, 0.7, 0.24, 4 + phase)
		&"cross":
			if warning > 0.0:
				return 1
			# They take turns, and one draws back while the other lets go.
			if t >= 0.8 + 0.45 * 4 + 0.1:
				return 0
			return 2 if (int((t - 0.8) / 0.45) % 2 == 0) == is_ice else 1
		&"waves":
			if warning > 0.0 or phase > 1 and t > 1.4 and t < 1.7:
				return 1
			return 2 if t < 1.4 or phase > 1 and t < 2.3 else 0
		&"rain":
			return _strikes(true, 0.6, 0.48, 3 + int(phase / 2))
		&"beams":
			return 1 if warning > 0.0 else 2 if t < 2.2 else 0
		&"spiral":
			return 1 if warning > 0.0 else 2 if t < 3.7 else 0
		&"join":
			return 1 if t < 0.9 else 2 if t < 1.4 else 0
		&"split":
			return 1 if t < 0.4 else 2 if t < 1.0 else 0
	return 0


func _strikes(is_mine: bool, start: float, gap: float, count: int) -> int:
	if not is_mine:
		return 0
	if warning > 0.0:
		return 1
	var now := (t - start) / gap
	return 0 if now >= count else 2 if fposmod(now, 1.0) < 0.62 else 1


func pictures() -> Array[StringName]:
	return [&"imbalance", &"ice_half"]


func look() -> Dictionary:
	var frame := _stance(true)
	var shake := Vector2(sin(clock * 55.0) * 2.0 * warning, 0)
	if is_whole:
		var whole := posed(&"imbalance", frame, 0.10 if frame == 2 else 0.06)
		# The two breathe against each other, so the body never sits still.
		whole.size += Vector2(-0.008, 0.013) * sin(clock * 2.0) + Vector2(-0.04, 0.03) * warning
		if frame == 2:
			whole.size += Vector2(0.018, 0.012) * sin(clock * 23.0)
		if is_swapped:
			whole.size.x *= -1.0
		whole["at"] = shake
		whole["turn"] = sin(clock * 1.3) * 0.012
		return whole
	var picture := posed(&"ice_half", frame, 0.11 if frame == 2 else 0.05, true)
	picture.size += Vector2(-0.008, 0.012) * sin(clock * 1.8) + Vector2(0.0, 0.03) * warning
	picture["at"] = shake * 0.7 + Vector2(0, sin(clock * 1.8) * 3.0 - 3.0)
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	if is_whole:
		_draw_halo(canvas)
		draw_smear(canvas, Color(1.3, 0.9, 1.7))
		return
	draw_smear(canvas, Color(0.7, 1.2, 1.8))
	FlowBlast.light(canvas, position + Vector2(0, -100), 110.0 + 24.0 * warning, Color(0.3, 0.7, 1.0, 0.32))
	if partner() != null and not half.is_gone:
		_draw_chain(canvas, position + Vector2(0, -104), half.position + Vector2(0, -104))


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var frame := _stance(true)
	if act == &"join":
		_draw_joining(canvas)
	elif act == &"split":
		_draw_split(canvas)
	if act == &"waves":
		for i in 1 + int(phase > 1):
			_draw_shock(canvas, since(0.8 + i * 0.9, 0.7))
	if is_whole:
		_draw_seam(canvas, frame)
		return
	_draw_cold(canvas)
	if frame == 1:
		var orb := position + Vector2(side * -44.0, -118)
		draw_gather(canvas, orb, KelvinState.BRIGHT[KelvinState.ICE], 74.0, 16)
	elif frame == 2:
		_draw_cast(canvas, position + Vector2(side * 112.0, -155))


## The chain that still holds them together: links that swing, with a charge running along it to whoever strikes.
func _draw_chain(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	var points := PackedVector2Array()
	var pull := warning
	for i in 33:
		var part := i / 32.0
		var sag := sin(part * PI) * (30.0 - 22.0 * pull + 5.0 * sin(clock * 1.7))
		points.append(from.lerp(to, part) + Vector2(0, sag + sin(part * 24.0 + clock * 9.0) * (2.0 + 3.5 * pull)))
	canvas.draw_polyline(points, Color(0.62, 0.22, 1.0, 0.28 + 0.25 * pull), 12.0)
	for i in 32:
		var a := points[i]
		var b := points[i + 1]
		var way := (b - a).normalized()
		var out := way.orthogonal() * (3.4 if i % 2 == 0 else 1.2)
		var ends := way * (a.distance_to(b) * 0.62)
		var middle_ := (a + b) * 0.5
		var tint := Color("6fd2ff").lerp(Color("ff8a3a"), i / 31.0).lerp(Color("e9a6ff"), 0.45)
		canvas.draw_polyline(PackedVector2Array([middle_ - ends, middle_ + out, middle_ + ends, middle_ - out, middle_ - ends]), Color(0.10, 0.02, 0.20, 0.9), 3.4)
		canvas.draw_polyline(PackedVector2Array([middle_ - ends, middle_ + out, middle_ + ends, middle_ - out, middle_ - ends]), tint, 1.7)
	for i in 3:
		var run := fposmod(clock * (0.45 + 0.8 * pull) + i / 3.0, 1.0)
		var spot := points[int(run * 32.0)]
		FlowBlast.light(canvas, spot, 17.0 + 9.0 * pull, Color(0.95, 0.65, 1.0, 0.9))
		canvas.draw_circle(spot, 2.4, Color.WHITE)


## Cold rolls off her: mist along the floor, and flakes that sink around her.
func _draw_cold(canvas: CanvasItem) -> void:
	for i in 6:
		var part := fposmod(clock * 0.35 + i / 6.0, 1.0)
		var way := -1.0 if i % 2 == 0 else 1.0
		SteamVent.puff(canvas, i, Vector2(position.x + way * (30.0 + 62.0 * part), ground() - 5.0), 14.0 + 13.0 * part, i, Color(0.72, 0.92, 1.0, 0.42 * sin(PI * part)))
	for i in 12:
		var part := fposmod(clock * 0.4 + i * 0.381, 1.0)
		var spot := position + Vector2(sin(i * 2.4) * 66.0 + sin(clock * 1.6 + i) * 9.0, -190.0 + 180.0 * part)
		var arm := 2.6 * sin(PI * part)
		for k in 3:
			var way := Vector2.from_angle(PI * k / 3.0 + clock + i) * arm
			canvas.draw_line(spot - way, spot + way, Color(0.88, 0.98, 1.0, 0.9), 0.9)


## Splinters and a ring of frost leave her hands.
func _draw_cast(canvas: CanvasItem, at: Vector2) -> void:
	var part := clampf((clock - _pose_at) / 0.34, 0.0, 1.0)
	FlowBlast.light(canvas, at, 66.0 * (1.0 - part) + 14.0, Color(0.55, 0.88, 1.0, 1.0 - 0.6 * part))
	canvas.draw_arc(at, 8.0 + 46.0 * sqrt(part), 0.0, TAU, 40, Color(0.85, 0.98, 1.0, 1.0 - part), 3.4 * (1.0 - part) + 0.4)
	for i in 13:
		var way := Vector2(side, 0).rotated((i - 6) * 0.24) * (16.0 + (44.0 + 12.0 * (i * 5 % 4)) * sqrt(part))
		var long := way.normalized() * 11.0 * (1.0 - part)
		var thin := long.orthogonal() * 0.22
		if long.length() > 1.0:
			canvas.draw_colored_polygon(PackedVector2Array([at + way + long, at + way + thin, at + way - long, at + way - thin]), Color(0.82, 0.97, 1.0, 1.0 - part))


## Behind the joined body a ring turns, frost on one side and fire on the other.
func _draw_halo(canvas: CanvasItem) -> void:
	var at := position + Vector2(0, -148)
	var frame := _stance(true)
	var size := 128.0 + 6.0 * sin(clock * 2.0) + 16.0 * float(frame == 2) - 18.0 * warning
	var flip := -1.0 if is_swapped else 1.0
	FlowBlast.light(canvas, at + Vector2(-54.0 * flip, 0), 130.0, Color(0.25, 0.65, 1.0, 0.38))
	FlowBlast.light(canvas, at + Vector2(54.0 * flip, 0), 130.0, Color(1.0, 0.38, 0.08, 0.38))
	for i in 28:
		var way := Vector2.from_angle(TAU * i / 28.0 + clock * 0.45)
		var root := at + way * size
		if way.x * flip < 0.0:
			# Icicles point outward, each its own length.
			var long := 15.0 + 9.0 * sin(i * 2.7)
			var out := way.orthogonal() * 4.0
			canvas.draw_colored_polygon(PackedVector2Array([root - out, root + way * long, root + out]), Color(0.62, 0.9, 1.0, 0.85))
			canvas.draw_line(root - out, root + way * long, Color(1, 1, 1, 0.9), 1.0)
		else:
			for k in 2:
				var part := fposmod(clock * 1.8 + i * 0.37 + k * 0.5, 1.0)
				SteamVent.puff(canvas, i + int(clock * 12.0), root + way * 22.0 * part - Vector2(0, 8.0 * part), 13.0 * (1.0 - 0.5 * part), i + part, Color(1.0, lerpf(0.75, 0.2, part), 0.1, 0.8 * (1.0 - part)))


## The seam where they meet never closes. It spits light, and tears wide when they let go.
func _draw_seam(canvas: CanvasItem, frame: int) -> void:
	var gem := position + Vector2(0, [-145.0, -141.0, -150.0, -120.0][frame])
	var beat := pow(maxf(sin(clock * 4.2), 0.0), 3.0)
	FlowBlast.light(canvas, gem, 34.0 + 16.0 * beat + 26.0 * float(frame == 2), Color(0.95, 0.5, 1.0, 0.85))
	for i in 2 + 2 * int(frame == 2):
		# Lightning runs along it and jumps to both sides.
		var dice := int(clock * 16.0) * 7 + i * 13
		var line := PackedVector2Array([gem])
		var way := Vector2.from_angle(fposmod(sin(dice * 1.7) * 43.7, 1.0) * TAU)
		for k in 5:
			line.append(line[-1] + way * (9.0 + 4.0 * float(frame == 2)) + way.orthogonal() * sin(dice * 2.3 + k * 4.1) * 8.0)
		canvas.draw_polyline(line, Color(0.70, 0.25, 1.0, 0.6), 4.0)
		canvas.draw_polyline(line, Color(1.0, 0.9, 1.0, 0.95), 1.4)
	if frame == 1:
		draw_gather(canvas, gem, Color(1.0, 0.75, 1.0), 116.0, 26)
	elif frame == 2:
		var part := clampf((clock - _pose_at) / 0.45, 0.0, 1.0)
		var flip := -1.0 if is_swapped else 1.0
		if part < 1.0:
			for i in 3:
				canvas.draw_arc(gem, 12.0 + (150.0 - 32.0 * i) * sqrt(part), PI * 0.5, PI * 1.5, 40, Color(Color(0.6, 0.9, 1.0) if flip > 0.0 else Color(1.0, 0.6, 0.2), 1.0 - part), 4.5 * (1.0 - part) + 0.5)
				canvas.draw_arc(gem, 12.0 + (150.0 - 32.0 * i) * sqrt(part), -PI * 0.5, PI * 0.5, 40, Color(Color(1.0, 0.6, 0.2) if flip > 0.0 else Color(0.6, 0.9, 1.0), 1.0 - part), 4.5 * (1.0 - part) + 0.5)
		FlowBlast.light(canvas, position + Vector2(-125.0 * flip, -168), 34.0 + 5.0 * sin(clock * 21.0), Color(0.5, 0.88, 1.0, 0.9))
		FlowBlast.light(canvas, position + Vector2(108.0 * flip, -166), 34.0 + 5.0 * sin(clock * 27.0), Color(1.0, 0.55, 0.15, 0.9))


## They are dragged into one: two streams meet, then everything goes white.
func _draw_joining(canvas: CanvasItem) -> void:
	var at := Vector2(middle(), ground() - 145.0)
	if t < 0.9:
		var part := t / 0.9
		FlowBlast.light(canvas, at, 34.0 + 80.0 * part, Color(0.95, 0.6, 1.0, part))
		for i in 34:
			var run := fposmod(clock * 1.9 + i * 0.381, 1.0)
			var way := -1.0 if i % 2 == 0 else 1.0
			var spot := at + Vector2(way * 220.0 * (1.0 - run), sin(run * 6.0 + i) * 46.0 * (1.0 - run))
			var tint := Color("8fe4ff") if way < 0.0 else Color("ff9a40")
			canvas.draw_line(spot, spot + Vector2(way * (10.0 + 24.0 * run), 0), Color(tint, run), 1.0 + 2.0 * run)
	_draw_flash(canvas, at, since(0.9, 0.6))


## Torn apart again: a bright rip down the middle, and pieces of both fly.
func _draw_split(canvas: CanvasItem) -> void:
	var at := Vector2(middle(), ground() - 130.0)
	if t < 0.4:
		var wide := 9.0 * t / 0.4 + 2.0 * sin(clock * 70.0)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -130), at + Vector2(maxf(wide, 1.0), 0), at + Vector2(0, 128), at + Vector2(-maxf(wide, 1.0), 0)]), Color(1, 0.9, 1.0, 0.95))
	_draw_flash(canvas, at, since(0.4, 0.7))


func _draw_flash(canvas: CanvasItem, at: Vector2, part: float) -> void:
	if part < 0.0 or part >= 1.0:
		return
	FlowBlast.light(canvas, at, 250.0 * (1.0 - part * 0.6), Color(1.0, 0.85, 1.0, pow(1.0 - part, 2.0)))
	for i in 3:
		canvas.draw_arc(at, 20.0 + (250.0 - 60.0 * i) * sqrt(part), 0.0, TAU, 72, Color([Color.WHITE, Color("8fe4ff"), Color("ff9a40")][i], 1.0 - part), 6.0 * (1.0 - part) + 0.5)
	for i in 36:
		var way := Vector2.from_angle(TAU * i / 36.0 + sin(i * 5.0) * 0.1)
		var spot := at + way * (30.0 + (120.0 + 26.0 * (i * 7 % 6)) * sqrt(part)) + Vector2(0, 90.0 * part * part)
		var spin := Vector2.from_angle(part * 9.0 + i) * 6.0 * (1.0 - part)
		if spin.length() > 0.8:
			canvas.draw_colored_polygon(PackedVector2Array([spot + spin, spot + spin.orthogonal() * 0.6, spot - spin, spot - spin.orthogonal() * 0.6]), Color("a9ecff") if way.x < 0.0 else Color("ffab4a"))


## The floor cracks under them when they send the waves: frost one way and fire the other.
func _draw_shock(canvas: CanvasItem, part: float) -> void:
	if part < 0.0 or part >= 1.0:
		return
	var ice_way := 1.0 if place(true).x < middle() + 1.0 else -1.0
	draw_impact(canvas, Vector2(middle() - ice_way * (arena.size.x * 0.5 - 40.0), ground()), part, 70.0, 62.0, Color("4f7fb0"), Color(0.65, 0.93, 1.0), 18)
	draw_impact(canvas, Vector2(middle() + ice_way * (arena.size.x * 0.5 - 40.0), ground()), part, 70.0, 62.0, Color("6b3a38"), Color(1.0, 0.55, 0.12), 18)
	draw_impact(canvas, Vector2(middle(), ground()), part, 80.0, 40.0, Color("5a4a92"), Color(0.95, 0.7, 1.0), 16)


func bot_plan(player: Player) -> Dictionary:
	var state := player.temperature.state()
	# Joined, only one element hurts the side he is on.
	var by_ice := (player.global_position.x < position.x) != is_swapped
	var useful := KelvinState.FIRE if by_ice else KelvinState.ICE
	if state == KelvinState.FLOW:
		for threat in field.threats.all:
			if is_whole and threat.element != useful:
				continue
			if threat.target != null and not threat.is_friendly and threat.position.y > ground() - 120.0:
				return {"x": threat.position.x, "touch": threat.position, "grab": true, "attack": ""}
		return {"x": middle() + (-110.0 if player.global_position.x < middle() else 110.0), "attack": ""}
	var wants_ice := state == KelvinState.FIRE
	var goal := position if wants_ice or is_whole else half.position
	var way := 1.0 if place(true).x < middle() + 1.0 else -1.0
	var x := goal.x + (way if wants_ice else -way) * 130.0
	if is_whole:
		x = position.x + (-150.0 if wants_ice != is_swapped else 150.0)
		if state != useful: # Never through the middle of it.
			return {"x": position.x + (-150.0 if player.global_position.x < position.x else 150.0), "attack": ""}
	return {"x": x, "attack": "hold", "face": 1 if goal.x > x else -1, "keep": act not in [&"rain", &"spiral", &"cross"]}
