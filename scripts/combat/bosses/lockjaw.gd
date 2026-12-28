class_name Lockjaw
extends Boss
## The jungle's mini-boss: a plant with three mouths. Purple opens first, then blue, then orange. Each only feels
## shots of its own state, so Kelvin has to change state between them. Moths in the room do that.

const HEADS: Array[StringName] = [KelvinState.FLOW, KelvinState.ICE, KelvinState.FIRE]
## Where each mouth is.
const MOUTHS: Array[Vector2] = [Vector2(-70, -86), Vector2(2, -122), Vector2(68, -84)]

const SHEETS: Array[StringName] = [&"lockjaw", &"lockjaw_blue", &"lockjaw_orange"]
## Where the living mouth is in each drawing of its phase: rest, wind-up, strike, roots up.
const JAWS := [
	[Vector2(-76, -87), Vector2(-92, -119), Vector2(-106, -95), Vector2(-62, -110)],
	[Vector2(-3, -104), Vector2(-1, -97), Vector2(9, -118), Vector2(-3, -125)],
	[Vector2(64, -89), Vector2(72, -99), Vector2(88, -99), Vector2(72, -99)]]

var _wilt_at := -9.0


func _init() -> void:
	super()
	title = "THE LOCKJAW"
	max_health = 48.0
	box = Rect2(-60, -140, 120, 140)
	pause = 0.8
	stages = [0.667, 0.334]
	plans = [[&"spit", &"roots", &"spit", &"rain"], [&"spit", &"roots", &"rain"], [&"roots", &"spit", &"rain", &"spit"]]


func element() -> StringName:
	return HEADS[mini(phase, 3) - 1]


## Each mouth swallows one state and spits out its opposite, so a hit costs Kelvin the state he needs.
func spat() -> StringName:
	return [KelvinState.FLOW, KelvinState.FIRE, KelvinState.ICE][mini(phase, 3) - 1]


func mouth() -> Vector2:
	var at := MOUTHS[mini(phase, 3) - 1]
	return position + Vector2(at.x * -side, at.y)


func reset() -> void:
	super()
	side = -1
	_wilt_at = -9.0


## The mouth that is finished withers.
func new_phase() -> void:
	_wilt_at = clock


func rest_step(_player: Player) -> void:
	pass


func takes(shot_element: StringName, _kind: int) -> float:
	return 1.0 if shot_element == element() else 0.0


func spit(player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 0.4, 2 + int(phase == 3))
	if index >= 0:
		aimed(player.chest(), mouth(), 3, 0.3, 200.0, spat(), &"orb", 7.0)
	if t > 1.9:
		done()


## Roots burst up in a row that walks toward him.
func roots(player: Player) -> void:
	if warn(0.6):
		face_none()
		return
	if once(0.6):
		var way := 1.0 if player.global_position.x > position.x else -1.0
		slam(Vector2(position.x + way * 60.0, ground()))
		for i in 6:
			spout(position.x + way * (85.0 + i * 62.0), 0.35 + i * 0.16, KelvinState.FLOW, 84.0)
	if t > 2.2:
		done()


func face_none() -> void:
	pass


func rain(player: Player) -> void:
	if warn(0.6):
		return
	var index := beat(0.6, 0.38, 4)
	if index >= 0:
		drop(player.global_position.x + [0, 70, -60, 20, -20][index], 0.6, spat(), &"orb", 8.0)
	if t > 2.4:
		done()


## 0 rest, 1 wind-up, 2 strike, 3 roots up. The last phase has no roots drawing: its fourth is the beaten plant.
func _frame() -> int:
	match act:
		&"spit":
			if warning > 0.0:
				return 1
			return _bites(0.7, 0.4, 2 + int(phase == 3))
		&"rain":
			if warning > 0.0:
				return 1
			return _bites(0.6, 0.38, 4)
		&"roots":
			if warning > 0.0:
				return 3 if phase < 3 else 1
			return 2 if phase == 3 and t < 0.85 else 0
	return 0


## Jaws open on each shot, and coil again before the next one.
func _bites(start: float, gap: float, count: int) -> int:
	var now := (t - start) / gap
	if now >= count:
		return 0
	return 2 if fposmod(now, 1.0) < 0.62 or int(now) == count - 1 else 1


func pictures() -> Array[StringName]:
	return SHEETS


func look() -> Dictionary:
	var row := mini(phase, 3) - 1
	if is_gone:
		return posed(&"lockjaw_orange", 3)
	var frame := _frame()
	var landed := act == &"roots" and frame == 0
	var picture := posed(SHEETS[row], frame, 0.16 if landed else 0.10 if frame == 2 else 0.05)
	var breath := sin(clock * 2.6) * 0.016
	picture.size += Vector2(-breath, breath + 0.04 * warning)
	picture["at"] = Vector2(sin(clock * 60.0) * 1.6 * warning, 0)
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if is_awake:
		draw_smear(canvas, Color(KelvinState.BRIGHT[element()], 1.0))


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var row := mini(phase, 3) - 1
	var color: Color = KelvinState.COLORS[element()]
	var bright: Color = KelvinState.BRIGHT[element()]
	var frame := _frame()
	var at: Vector2 = position + JAWS[row][frame]
	# The mouth that can be hurt breathes light, and two marks circle it.
	FlowBlast.light(canvas, at, 38.0 + 5.0 * sin(clock * 5.0), Color(color, 0.45))
	for i in 2:
		var turn := clock * 1.6 + PI * i
		canvas.draw_arc(at, 31.0 + 2.0 * sin(clock * 5.0), turn, turn + 1.9, 18, Color(bright, 0.85), 2.0)
	for i in 6:
		var part := fposmod(clock * 0.8 + i / 6.0, 1.0)
		canvas.draw_circle(at + Vector2(sin(i * 2.6 + clock) * 24.0, 14.0 - 46.0 * part), 1.7 * (1.0 - part) + 0.3, Color(bright, 1.0 - part))
	if act == &"roots":
		_draw_roots(canvas)
	else:
		draw_gather(canvas, at, bright, 58.0, 14)
	if frame == 2 and act != &"roots":
		_draw_spit(canvas, at, row)
	_draw_wilt(canvas)


## Sap flies off the jaws as they snap open. It is the color of what they spit, not of the mouth.
func _draw_spit(canvas: CanvasItem, at: Vector2, row: int) -> void:
	var age := clock - _pose_at
	var part := clampf(age / 0.26, 0.0, 1.0)
	var way: Vector2 = [Vector2(-1, -0.1), Vector2(0, -0.6), Vector2(1, -0.25)][row]
	var sap: Color = KelvinState.BRIGHT[spat()]
	FlowBlast.light(canvas, at, 52.0 * (1.0 - part) + 18.0, Color(sap, 0.9 * (1.0 - part)))
	canvas.draw_arc(at, 10.0 + 38.0 * part, 0.0, TAU, 32, Color(sap, 1.0 - part), 3.0 * (1.0 - part) + 0.4)
	for i in 12:
		var out := way.rotated((i - 5.5) * 0.17) * (30.0 + 13.0 * (i * 7 % 5)) * sqrt(part)
		var drop_ := at + out + Vector2(0, 26.0 * part * part)
		canvas.draw_line(drop_, drop_ - out * 0.14 * (1.0 - part), Color(sap, 1.0 - part), 2.6 * (1.0 - part) + 0.5)


func _draw_roots(canvas: CanvasItem) -> void:
	if warning > 0.0:
		for way: float in [-1.0, 1.0]:
			draw_gather(canvas, position + Vector2(way * 82.0, -46.0), Color("ff8ad8"), 34.0, 8)
		return
	var part := (t - 0.6) / 0.45
	if part >= 1.0:
		return
	# They come down hard: earth flies and dust rolls away.
	for i in 22:
		var way := -1.0 if i % 2 == 0 else 1.0
		var spot := position + Vector2(way * (66.0 + 7.0 * (i % 5) + 30.0 * part), -(22.0 + 8.0 * (i % 7)) * 4.0 * part * (1.0 - part))
		canvas.draw_rect(Rect2(spot, Vector2.ONE * (4.0 - 2.4 * part)), Color(Color("5c7a80") if i % 3 else Color("ff8ad8"), 1.0 - part * part))
	for i in 6:
		var way := -1.0 if i % 2 == 0 else 1.0
		SteamVent.puff(canvas, i, position + Vector2(way * (62.0 + (20.0 + 18.0 * (i / 2)) * part), -5.0 - 5.0 * (i / 2) * part), 18.0 + 18.0 * part, i * 1.3, Color(0.62, 0.64, 0.85, 0.5 * (1.0 - part)))


## What is left of a mouth that just died: a flash of its color, then dry petals and dust.
func _draw_wilt(canvas: CanvasItem) -> void:
	var age := clock - _wilt_at
	if age < 0.0 or age > 1.7 or phase < 2:
		return
	var dead := phase - 2
	var at: Vector2 = position + JAWS[dead][0]
	var color: Color = KelvinState.BRIGHT[HEADS[dead]]
	if age < 0.4:
		FlowBlast.light(canvas, at, 80.0 * (1.0 - age), Color(color, 1.0 - age / 0.4))
		canvas.draw_arc(at, 14.0 + 130.0 * age, 0.0, TAU, 40, Color(color, 1.0 - age / 0.4), 4.0 * (1.0 - age / 0.4) + 0.4)
	var part := age / 1.7
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0 + 0.2) * (34.0 + 11.0 * (i % 4))
		var spot := at + way * (1.0 - exp(-4.0 * age)) + Vector2(sin(age * 5.0 + i) * 7.0, 62.0 * age * age * (0.35 + 0.1 * (i % 4)))
		spot.y = minf(spot.y, position.y - 2.0)
		var spin := Vector2.from_angle(age * (3.0 + i % 3) + i)
		var tint := color.lerp(Color("6b5a6e"), minf(age * 1.6, 1.0))
		canvas.draw_colored_polygon(PackedVector2Array([spot + spin * 6.0, spot + spin.orthogonal() * 2.6, spot - spin * 6.0, spot - spin.orthogonal() * 2.6]), Color(tint, 1.0 - part * part))
	for i in 5:
		SteamVent.puff(canvas, i, at + Vector2(sin(i * 2.4) * 22.0, 10.0 - 30.0 * part), 16.0 + 22.0 * part, i + age * 0.5, Color(0.5, 0.45, 0.58, 0.5 * (1.0 - part)))


func bot_plan(player: Player) -> Dictionary:
	if player.temperature.state() != element():
		var moths: Array = field.player.rebound_field.targets.filter(func(m: ReboundField.Target) -> bool: return not m.is_shot)
		# From the wrong side of Flow it takes the other moth first.
		var wanted := element()
		moths.sort_custom(func(a: ReboundField.Target, b: ReboundField.Target) -> bool: return absf(a.position.x - player.global_position.x) < absf(b.position.x - player.global_position.x))
		for one: ReboundField.Target in moths:
			if wanted == KelvinState.FLOW:
				wanted = KelvinState.FIRE if player.temperature.state() == KelvinState.ICE else KelvinState.ICE
			if one.element == wanted and one.rest <= 0.0:
				return {"x": one.position.x, "touch": one.position, "grab": true, "attack": ""}
	var from := 1.0 if player.global_position.x > position.x else -1.0
	return {"x": position.x + from * 170.0, "attack": "tap", "keep": player.temperature.state() == element()}
