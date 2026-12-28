class_name Rootmother
extends Boss
## The jungle's boss. Living bark covers her heart. Only fire burns the bark away, and then everything hurts her
## until it has grown back. Her wings push Kelvin about, and her roots come up through the floor.
## She covers a third of her arena, so each attack shows where it starts: buds open on her antlers, seeds fly up from
## them, ice forms at the tips of her wings, and roots run along the floor from her feet.

const BARK := 5.0
const OPEN_TIME := 6.5
## Where her chest and her antlers are in the drawings.
const CHEST := Vector2(0, -94)
const CROWN := Vector2(0, -166)
## How far to each side her wings and her roots reach.
const WINGS := 112.0
const FEET := 104.0
## A petal hangs on her antlers this long before it flies.
const BUD := 0.4

var bark := BARK
var _open_left := 0.0
var _wind := 0.0
var _shut_at := -9.0
var _singed_at := -9.0
## What is on its way from her to where it will strike. Only drawn.
var _sent: Array[Dictionary] = []


func _init() -> void:
	super()
	title = "THE ROOTMOTHER"
	max_health = 110.0
	box = Rect2(-46, -150, 92, 150)
	pause = 0.75
	stages = [0.66, 0.33]
	plans = [[&"roots", &"petals", &"gust", &"roots", &"seeds"], [&"petals", &"roots", &"seeds", &"gust", &"roots"], [&"gust", &"petals", &"roots", &"spiral", &"seeds", &"roots"]]


func reset() -> void:
	super()
	side = -1
	bark = BARK
	_open_left = 0.0
	_wind = 0.0
	_shut_at = -9.0
	_singed_at = -9.0
	_sent.clear()


func is_open() -> bool:
	return _open_left > 0.0


func heart() -> Vector2:
	return position + Vector2(0, -117 if not is_open() else -92)


func new_phase() -> void:
	bark = BARK
	_open_left = 0.0
	pause = [0.75, 0.6, 0.45][phase - 1]


func takes(shot_element: StringName, kind: int) -> float:
	if is_open():
		return 1.0
	if shot_element == KelvinState.FIRE:
		bark -= 1.0 if kind != -1 else 0.7
		_singed_at = clock
		if bark <= 0.0:
			_open_left = OPEN_TIME
			field.room.thermal.flames.burst(heart(), 40, 260.0, 34.0)
			slam(heart())
		return 0.001
	return 0.0


func update(step: float, player: Player, combat: CombatField) -> void:
	if _open_left > 0.0:
		_open_left -= step
		if _open_left <= 0.0:
			bark = BARK
			_shut_at = clock
	super(step, player, combat)
	_sent = _sent.filter(func(one: Dictionary) -> bool: return clock < one.at + one.long + 0.35)


func rest_step(_player: Player) -> void:
	pass


## Roots come up under him, and to both sides in later phases.
func roots(player: Player) -> void:
	if warn(0.4):
		return
	var index := beat(0.4, 0.55, 3 + phase)
	if index >= 0:
		var x := player.global_position.x + player.velocity.x * 0.25
		_root(x, 0.6)
		if phase > 1:
			_root(x + (90.0 if index % 2 == 0 else -90.0), 0.7)
	if t > 0.4 + 0.55 * (3 + phase) + 0.5:
		done()


## A root runs along the floor to `x`, and bursts out there after `delay`.
func _root(x: float, delay: float) -> void:
	x = clampf(x, arena.position.x + 14.0, arena.end.x - 14.0)
	spout(x, delay, KelvinState.FLOW, 96.0)
	_sent.append({"is_root": true, "from": Vector2(clampf(x, position.x - FEET, position.x + FEET), ground()), "to": Vector2(x, ground()), "at": clock, "long": delay})


## Petals open along her antlers one by one. Each hangs there for a moment, then turns after him, slowly.
func petals(player: Player) -> void:
	if warn(0.7):
		return
	var count := 4 + phase * 2
	var index := beat(0.7, 0.22, count)
	if index >= 0:
		var way := Vector2.from_angle(lerpf(-PI + 0.25, -0.25, float(index) / (count - 1)))
		var petal := field.threats.throw(position + CROWN + way * Vector2(56, 26), way * 150.0, KelvinState.FIRE if index % 3 == 0 else KelvinState.ICE, &"star", 6.0)
		petal.delay = BUD
		petal.homing = 1.3
		petal.life = 4.2
	if t > 2.6 + BUD:
		done()


## Her wings blow him toward the wall. Ice forms at their tips and rides the wind.
func gust(player: Player) -> void:
	if warn(0.8):
		return
	var way := 1.0 if player.global_position.x > position.x else -1.0
	_wind = way
	if not player.is_dashing and not player.is_aiming_rebound:
		player.velocity.x += way * 900.0 * _step
	var index := beat(0.8, 0.26, 6)
	if index >= 0:
		var ice := field.threats.throw(Vector2(position.x + way * WINGS, ground() - 24.0 - (index % 3) * 46.0), Vector2(way * 270.0, 0), KelvinState.ICE, &"icicle", 6.0)
		ice.delay = 0.25
	if t > 2.7:
		_wind = 0.0
		done()


## Seeds fly up from her antlers to the ceiling, and fall from there.
func seeds(player: Player) -> void:
	if warn(0.6):
		return
	var index := beat(0.6, 0.2, 6 + phase)
	if index >= 0:
		var x := clampf(arena.position.x + fposmod(player.global_position.x - arena.position.x + index * 143.0, arena.size.x), arena.position.x + 12.0, arena.end.x - 12.0)
		drop(x, 0.6, KelvinState.ICE if index % 2 else KelvinState.FLOW, &"orb", 7.0)
		_sent.append({"is_root": false, "from": position + CROWN, "to": Vector2(x, arena.position.y + 14.0), "at": clock, "long": 0.45, "color": KelvinState.COLORS[KelvinState.ICE] if index % 2 else Color("ff5fae")})
	if t > 2.7:
		done()


func spiral(_player: Player) -> void:
	if warn(0.8):
		return
	var index := beat(0.8, 0.13, 20)
	if index >= 0:
		for i in 2:
			field.threats.throw(position + CROWN, Vector2.from_angle(index * 0.42 + i * PI) * 145.0, KelvinState.ICE if i == 0 else KelvinState.FIRE, &"star", 5.0)
	if t > 3.8:
		done()


## Her drawing for this moment: 0 rest, 1 wind-up, 2 strike, 3 heart bare, then 4 breath, 5 wing beat, 6 cast, 7 beaten.
func _frame() -> int:
	if is_gone:
		return 7
	if is_open():
		return 3
	match act:
		&"roots":
			# Every root that comes up is thrown up by her own.
			if warning <= 0.0 and t < 0.4 + 0.55 * (3 + phase):
				return 2 if fposmod(t - 0.4, 0.55) < 0.27 else 1
			return 1 if warning > 0.0 else 0
		&"petals", &"seeds", &"spiral":
			if warning > 0.0:
				return 1 if warning < 0.6 else 6
			return 6 if t < (3.4 if act == &"spiral" else 2.2) else 5 if t < (3.6 if act == &"spiral" else 2.4) else 4
		&"gust":
			if warning > 0.0:
				return 1
			return [5, 4, 5, 1][int(t * 11.0) % 4] if t < 2.5 else 4
	# At rest she breathes with her wings.
	return 0 if fposmod(clock, 1.9) < 1.0 else 4


func pictures() -> Array[StringName]:
	return [&"rootmother", &"rootmother_between"]


func look() -> Dictionary:
	var frame := _frame()
	var soft := frame == 0 or frame == 4
	var picture := posed(&"rootmother" if frame < 4 else &"rootmother_between", frame % 4, 0.015 if soft else 0.035 if act == &"gust" else 0.09)
	var breath := sin(clock * 3.3) * 0.010
	picture.size += Vector2(-breath, breath + 0.03 * warning)
	var shake := 1.6 * warning
	if is_open():
		# She heaves, and shivers as the bark is about to close.
		picture.size.y += sin(clock * 5.0) * 0.014
		shake = 1.8 * clampf(1.4 - _open_left, 0.0, 1.0)
	picture["at"] = Vector2(sin(clock * 60.0) * shake, 0)
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	draw_smear(canvas, Color(1.3, 0.8, 1.6))
	if is_open():
		# Light pours out of her.
		for i in 9:
			var way := Vector2.from_angle(TAU * i / 9.0 + clock * 0.35)
			var far := 74.0 + 22.0 * sin(clock * 2.6 + i * 1.9)
			var out := way.orthogonal() * 9.0
			canvas.draw_polygon(PackedVector2Array([position + CHEST, position + CHEST + way * far + out, position + CHEST + way * far - out]), PackedColorArray([Color(0.5, 0.95, 1.0, 0.55), Color(0.4, 0.8, 1.0, 0.0), Color(0.4, 0.8, 1.0, 0.0)]))


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	for one in _sent:
		if one.is_root:
			_draw_root(canvas, one)
		else:
			_draw_seed(canvas, one)
	var at := position + CHEST
	var frame := _frame()
	if is_open():
		_draw_heart(canvas, at)
	else:
		_draw_bark(canvas, at)
		if act == &"roots":
			draw_gather(canvas, position + Vector2(-58, -12), Color("ff8ad8"), 34.0, 8)
			draw_gather(canvas, position + Vector2(58, -12), Color("ff8ad8"), 34.0, 8)
		else:
			draw_gather(canvas, position + CROWN if frame == 6 else at, Color("8ff0ff"), 78.0, 16)
	if frame == 6:
		# Pollen streams up off her antlers.
		FlowBlast.light(canvas, position + CROWN, 58.0 + 8.0 * sin(clock * 17.0), Color(0.95, 0.45, 1.0, 0.55))
		for i in 14:
			var part := fposmod(clock * 1.2 + i * 0.381, 1.0)
			var spot := position + CROWN + Vector2(sin(i * 2.3) * 48.0 + sin(clock * 4.0 + i) * 5.0, 12.0 - 52.0 * part)
			canvas.draw_circle(spot, 1.9 * (1.0 - part) + 0.4, Color(Color("9ff4ff") if i % 2 else Color("ff9df0"), 1.0 - part))
	if act == &"roots" and frame == 2:
		_draw_dirt(canvas, fposmod(t - 0.4, 0.55) / 0.27)
	if act == &"gust" and warning <= 0.0 and _wind != 0.0:
		_draw_gust(canvas)


## The bark over her heart. Fire eats into it, so how burnt it is shows how much is left.
func _draw_bark(canvas: CanvasItem, at: Vector2) -> void:
	var burnt := 1.0 - clampf(bark / BARK, 0.0, 1.0)
	var hot := maxf(1.0 - (clock - _singed_at) * 2.5, 0.0) if clock >= _singed_at else 0.0
	if burnt > 0.0:
		FlowBlast.light(canvas, at, 26.0 + 26.0 * burnt + 16.0 * hot, Color(1.0, 0.45, 0.10, 0.35 + 0.35 * burnt + 0.3 * hot))
		# Glowing cracks run along the ribs.
		for i in int(ceilf(burnt * 7.0)):
			var way := -1.0 if i % 2 == 0 else 1.0
			var spot := at + Vector2(way * 2.0, -24.0 + i * 7.5)
			var line := PackedVector2Array([spot])
			for k in 4:
				spot += Vector2(way * 5.5, -2.0 + 3.0 * sin(i * 3.1 + k * 2.2))
				line.append(spot)
			canvas.draw_polyline(line, Color(0.10, 0.03, 0.05, 0.9), 3.6)
			canvas.draw_polyline(line, Color("ff7a1f").lerp(Color("fff0a8"), 0.5 + 0.5 * sin(clock * 9.0 + i * 2.0)), 1.6)
		for i in 3 + int(burnt * 9.0):
			var part := fposmod(clock * 1.7 + i * 0.381, 1.0)
			SteamVent.puff(canvas, i + int(clock * 13.0), at + Vector2(sin(i * 2.7) * 19.0, 20.0 - 14.0 * fposmod(i * 0.6, 3.0) - 26.0 * part), (6.0 + 12.0 * burnt) * (1.0 - 0.6 * part), sin(i * 5.0), Color(1.0, lerpf(0.82, 0.2, part), 0.12, (1.0 - part) * 0.85))
	var shut := clock - _shut_at
	if shut >= 0.0 and shut < 0.7:
		# It grows shut again: green light snaps in from all sides.
		var part := shut / 0.7
		canvas.draw_arc(at, 58.0 * pow(1.0 - part, 2.0) + 6.0, 0.0, TAU, 36, Color(0.65, 1.0, 0.55, 1.0 - part), 3.0)
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0 + part * 2.0)
			canvas.draw_line(at + way * 66.0 * (1.0 - part), at + way * (66.0 * (1.0 - part) + 9.0), Color(0.75, 1.0, 0.6, 1.0 - part), 2.0)


func _draw_heart(canvas: CanvasItem, at: Vector2) -> void:
	var beat := pow(maxf(sin(clock * 6.0), 0.0), 3.0)
	FlowBlast.light(canvas, at, 40.0 + 20.0 * beat, Color(0.45, 0.92, 1.0, 0.75))
	for i in 4:
		var way := Vector2.from_angle(PI * 0.5 * i)
		canvas.draw_line(at, at + way * (20.0 + 12.0 * beat), Color(1, 1, 1, 0.55 + 0.45 * beat), 1.6)
	var ring := fposmod(clock * 6.0 / TAU, 1.0)
	canvas.draw_arc(at, 16.0 + 34.0 * ring, 0.0, TAU, 36, Color(0.6, 0.97, 1.0, 0.7 * (1.0 - ring)), 1.8)
	# How long it stays open. It blinks when time is nearly up.
	var tint := Color.WHITE if _open_left > 1.4 or sin(clock * 30.0) > 0.0 else Color("ff9a3c")
	canvas.draw_arc(at, 34.0, 0.0, TAU, 40, Color(0.05, 0.03, 0.12, 0.45), 4.0)
	canvas.draw_arc(at, 34.0, -PI * 0.5, -PI * 0.5 + TAU * _open_left / OPEN_TIME, 40, tint, 2.5)
	# The torn ends still smoulder.
	for i in 8:
		var part := fposmod(clock * 1.1 + i * 0.381, 1.0)
		var root := at + Vector2.from_angle(TAU * i / 8.0 + 0.3) * 27.0
		SteamVent.puff(canvas, i + int(clock * 11.0), root + Vector2(sin(clock * 3.0 + i) * 3.0, -24.0 * part), 8.0 * (1.0 - 0.5 * part), i * 1.0, Color(1.0, lerpf(0.7, 0.2, part), 0.1, 0.8 * (1.0 - part)))
		canvas.draw_circle(root + Vector2(sin(i * 4.0) * 12.0 * part, 60.0 * part * part), 1.3, Color(1.0, 0.7, 0.3, 1.0 - part))


## Earth thrown up where her roots strike.
func _draw_dirt(canvas: CanvasItem, part: float) -> void:
	for i in 18:
		var way := -1.0 if i % 2 == 0 else 1.0
		var root := position + Vector2(way * (38.0 + 9.0 * (i % 5)), 0)
		var spot := root + Vector2(way * (14.0 + 5.0 * (i % 4)) * part, -(26.0 + 9.0 * (i % 6)) * 4.0 * part * (1.0 - part) * 0.8)
		canvas.draw_rect(Rect2(spot, Vector2.ONE * (3.6 - 2.0 * part)), Color(Color("8a5a48") if i % 3 else Color("ff8ad8"), 1.0 - part * part))
	for way: float in [-1.0, 1.0]:
		SteamVent.puff(canvas, 2, position + Vector2(way * (50.0 + 34.0 * part), -5.0), 20.0 + 16.0 * part, way, Color(0.72, 0.58, 0.78, 0.55 * (1.0 - part)))


## A root on its way under the floor: it heaves up a crest of earth, and glows behind where it has been.
func _draw_root(canvas: CanvasItem, one: Dictionary) -> void:
	var age: float = clock - one.at
	var run := clampf(age / (one.long * 0.7), 0.0, 1.0)
	var fade := 1.0 - clampf((age - one.long) / 0.35, 0.0, 1.0)
	var from: Vector2 = one.from
	var head := from.lerp(one.to, 1.0 - pow(1.0 - run, 2.0))
	var line := PackedVector2Array()
	for k in 25:
		var spot := from.lerp(head, k / 24.0)
		line.append(spot + Vector2(0, -3.0 + 2.4 * sin(spot.x * 0.16) + 1.4 * sin(spot.x * 0.37)))
	if from.distance_to(head) > 1.0:
		canvas.draw_polyline(line, Color(1.0, 0.30, 0.75, 0.35 * fade), 9.0)
		canvas.draw_polyline(line, Color(0.22, 0.12, 0.16, fade), 5.5)
		canvas.draw_polyline(line, Color(0.80, 0.56, 0.36, fade), 3.2)
		canvas.draw_polyline(line, Color(1.0, 0.72, 0.92, (0.55 + 0.45 * sin(clock * 30.0)) * fade), 1.1)
	FlowBlast.light(canvas, head, 26.0 + 5.0 * sin(clock * 34.0), Color(1.0, 0.45, 0.85, 0.75 * fade))
	if age < one.long:
		for i in 8:
			var part := fposmod(clock * 3.2 + i * 0.381, 1.0)
			var spot := head + Vector2(sin(i * 2.7) * 15.0 * part, -30.0 * part * (1.0 - part) * (1.0 + 0.4 * (i % 3)) - 2.0)
			canvas.draw_rect(Rect2(spot, Vector2.ONE * (3.4 - 2.2 * part)), Color(Color("8a5a48") if i % 3 else Color("ff8ad8"), 1.0 - part))


## A seed thrown from her antlers to where it will fall from.
func _draw_seed(canvas: CanvasItem, one: Dictionary) -> void:
	var age: float = clock - one.at
	var part := clampf(age / one.long, 0.0, 1.0)
	var fade := 1.0 - clampf((age - one.long) / 0.2, 0.0, 1.0)
	var bend: Vector2 = Vector2((one.from as Vector2).x * 0.6 + one.to.x * 0.4, one.to.y - 8.0)
	var last := Vector2.INF
	for k in 13:
		var along := maxf(part - (12 - k) * 0.035, 0.0)
		var spot: Vector2 = (one.from as Vector2).lerp(bend, along).lerp(bend.lerp(one.to, along), along)
		if last != Vector2.INF and spot != last:
			canvas.draw_line(last, spot, Color(one.color, k / 12.0 * fade), 0.6 + 3.4 * k / 12.0)
		last = spot
	FlowBlast.light(canvas, last, 17.0, Color(one.color, 0.9 * fade))
	canvas.draw_circle(last, 2.8, Color(1, 1, 1, fade))


## The wind off her wings: long curls that bend as they run, with leaves on them.
func _draw_gust(canvas: CanvasItem) -> void:
	for i in 11:
		var part := fposmod(clock * 1.5 + i * 0.381, 1.0)
		var high := -22.0 - 15.0 * (i * 5 % 11)
		var line := PackedVector2Array()
		for k in 9:
			var x := 40.0 + 300.0 * part + k * 9.0
			line.append(position + Vector2(_wind * x, high + sin(x * 0.045 + i * 2.0) * 7.0))
		canvas.draw_polyline(line, Color(0.85, 0.95, 1.0, 0.55 * sin(PI * part)), 1.6)
		if i % 2 == 0:
			var spin := Vector2.from_angle(clock * 14.0 + i)
			var leaf := line[8] + Vector2(0, sin(clock * 9.0 + i) * 6.0)
			canvas.draw_colored_polygon(PackedVector2Array([leaf + spin * 4.5, leaf + spin.orthogonal() * 2.0, leaf - spin * 4.5, leaf - spin.orthogonal() * 2.0]), Color(1.0, 0.45, 0.95, sin(PI * part)))


func bot_plan(player: Player) -> Dictionary:
	# A moth also seals his cracks.
	if (not is_open() or player.is_cracked) and player.temperature.state() != KelvinState.FIRE:
		for one: ReboundField.Target in field.player.rebound_field.targets:
			if not one.is_shot and one.element == KelvinState.FIRE and one.rest <= 0.0:
				return {"x": one.position.x, "touch": one.position, "grab": true, "attack": ""}
	var from := 1.0 if player.global_position.x > position.x else -1.0
	return {"x": position.x + from * 150.0, "attack": "tap", "keep": not is_open() and player.temperature.state() == KelvinState.FIRE}
