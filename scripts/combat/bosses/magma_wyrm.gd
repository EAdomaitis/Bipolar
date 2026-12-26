class_name MagmaWyrm
extends Boss
## The volcano's boss, and the minotaur's opposite: only ice hurts him. He dives into the floor and comes up
## somewhere else. The ice moth is high over the steam, and his own fire keeps pushing Kelvin the wrong way.

const PLACES: Array[float] = [0.18, 0.5, 0.82]

var _deep := 1.0
var _place := 2
var _hurt_at := -9.0


func _init() -> void:
	super()
	title = "THE MAGMA WYRM"
	max_health = 42.0
	box = Rect2(-44, -160, 88, 160)
	pause = 0.8
	touch = KelvinState.FIRE
	stages = [0.66, 0.33]
	plans = [[&"rise", &"breath", &"rocks", &"dive"], [&"rise", &"fan", &"breath", &"rocks", &"dive"], [&"rise", &"rocks", &"fan", &"breath", &"fan", &"dive"]]


func reset() -> void:
	super()
	_deep = 1.0
	_place = 2
	_hurt_at = -9.0
	is_harmful = false


func is_up() -> bool:
	return _deep < 0.3


func takes(element: StringName, kind: int) -> float:
	if not is_up() or element != KelvinState.ICE:
		return 0.0
	_hurt_at = clock
	return 1.0 if kind != CombatField.Kind.SHARD else 3.0


func update(step: float, player: Player, combat: CombatField) -> void:
	super(step, player, combat)
	is_harmful = _deep < 0.6


func new_phase() -> void:
	pause = [0.8, 0.6, 0.45][phase - 1]
	field.room.thermal.shake = 1.0
	if phase == 2:
		field.room.climate.add_zone(arena, "hot", 8.0)


func rise(player: Player) -> void:
	if _deep >= 1.0 and t < 0.1:
		_place = (_place + 1 + int(player.global_position.x > middle())) % 3
		position.x = arena.position.x + arena.size.x * PLACES[_place]
	if t < 0.95:
		warning = clampf(t / 0.95, 0.05, 1.0)
		return
	if once(0.95):
		slam(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			for i in 2:
				var rock := field.threats.throw(Vector2(position.x, ground() - 20.0), Vector2(way * (120.0 + i * 90.0), -330.0), KelvinState.FIRE, &"orb", 7.0)
				rock.pull = 700.0
	_deep = maxf(_deep - _step * 4.0, 0.0)
	face(player)
	if t > 1.5:
		done()


func dive(_player: Player) -> void:
	if warn(0.4):
		return
	_deep = minf(_deep + _step * 3.0, 1.0)
	if _deep >= 1.0 and t > 1.1:
		begin(&"rise")


## Waves of fire at two heights, one after the other: jump the low one, stay under the high one.
func breath(player: Player) -> void:
	if warn(0.8):
		face(player)
		return
	for shot in 2:
		if once(0.8 + shot * 0.75):
			var is_low := (shot + _turn) % 2 == 0
			for i in 3:
				var y := ground() - (12.0 + i * 13.0 if is_low else 66.0 + i * 16.0)
				field.threats.throw(Vector2(position.x + side * 50.0, y), Vector2(side * 310.0, 0), KelvinState.FIRE, &"orb", 8.0)
	if t > 2.3:
		done()


func rocks(player: Player) -> void:
	if warn(0.5):
		return
	var index := beat(0.5, 0.26, 4 + phase)
	if index >= 0:
		drop(player.global_position.x + [0, 80, -80, 30, -40, 120, -120][index], 0.65, KelvinState.FLOW if index % 2 else KelvinState.FIRE, &"orb", 9.0)
	if t > 2.3:
		done()


func fan(player: Player) -> void:
	if warn(0.8):
		face(player)
		return
	if once(0.8):
		aimed(player.chest(), position + Vector2(side * 24.0, -130), 5, 0.26, 235.0, KelvinState.FIRE, &"orb", 7.0)
	if phase == 3 and once(1.3):
		aimed(player.chest(), position + Vector2(side * 24.0, -130), 4, 0.26, 235.0, KelvinState.FLOW, &"orb", 6.0)
	if t > 1.9:
		done()


## His drawing for this moment: 0 rest, 1 wind-up, 2 strike, 3 roar, 4 rearing up, 5 diving, 6 hurt by ice, 7 beaten.
func _frame() -> int:
	if is_gone:
		return 7
	match act:
		&"rise":
			return 4 if t < 1.25 else 0
		&"dive":
			return 4 if warning > 0.0 else 5
		&"breath":
			if warning > 0.0:
				return 1
			return 2 if fposmod(t - 0.8, 0.75) < 0.5 and t < 2.1 else 1 if t < 1.55 else 0
		&"fan":
			if warning > 0.0:
				return 1
			return 2 if t < 1.12 or phase == 3 and t >= 1.3 and t < 1.65 else 1 if phase == 3 and t < 1.3 else 0
		&"rocks":
			return 1 if warning > 0.0 else 3 if t < 0.5 + 0.26 * (4 + phase) else 0
	return 6 if clock - _hurt_at < 0.3 else 0


## His mouth and the stone on his chest in each drawing.
const MOUTHS: Array[Vector2] = [Vector2(-32, -128), Vector2(-40, -118), Vector2(-86, -113), Vector2(0, -136), Vector2(-24, -206), Vector2(-170, -14), Vector2(74, -166), Vector2(-60, -20)]
const STONES: Array[Vector2] = [Vector2(9, -88), Vector2(12, -104), Vector2(-8, -88), Vector2(2, -107), Vector2(-3, -124), Vector2(-84, -121), Vector2(8, -115), Vector2(0, -50)]


func pictures() -> Array[StringName]:
	return [&"wyrm", &"wyrm_more"]


func look() -> Dictionary:
	if _deep >= 0.99:
		return {}
	var frame := _frame()
	var picture := posed(&"wyrm" if frame < 4 else &"wyrm_more", frame % 4, 0.13 if frame == 2 or frame == 6 else 0.07, true)
	var sway := sin(clock * 2.0)
	picture.size += Vector2(-0.012, 0.016) * sway + Vector2(0.03, -0.04) * warning
	picture["turn"] = 0.02 * sway if frame == 0 else -side * 0.05 * warning if frame == 1 else 0.0
	picture["at"] = Vector2(sin(clock * 60.0) * (1.7 * warning + (1.4 if frame == 3 else 0.0)), 0)
	picture["sunk"] = 0.0 if is_gone else _deep * (215.0 if frame == 4 else 175.0)
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var heat := maxf(warning if act == &"rise" else 0.0, 1.0 - _deep)
	if heat > 0.0:
		_draw_pool(canvas, heat)
	if _deep < 0.01:
		draw_smear(canvas, Color(1.6, 0.8, 0.4))


## Liquid rock around him. Before he comes up the floor splits and boils there.
func _draw_pool(canvas: CanvasItem, heat: float) -> void:
	var at := Vector2(position.x, ground())
	var wide := 104.0 * (0.35 + 0.65 * heat)
	FlowBlast.light(canvas, at, wide * 1.15, Color(1.0, 0.42, 0.08, 0.55 * heat))
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.085))
	canvas.draw_circle(Vector2.ZERO, wide, Color(0.75, 0.13, 0.04, heat))
	canvas.draw_circle(Vector2.ZERO, wide * 0.86, Color(1.0, 0.42, 0.06, heat))
	canvas.draw_circle(Vector2(sin(clock * 2.0) * 8.0, 0), wide * 0.62, Color(1.0, 0.80, 0.30, heat))
	for i in 2:
		var part := fposmod(clock * 0.7 + i * 0.5, 1.0)
		canvas.draw_arc(Vector2.ZERO, wide * (0.5 + 0.7 * part), 0.0, TAU, 48, Color(1.0, 0.85, 0.45, heat * (1.0 - part)), 6.0)
	canvas.draw_set_transform(Vector2.ZERO)
	MagmaArt.draw_sparks(canvas, Rect2(at.x - wide * 0.8, at.y - 2.0, wide * 1.6, 4), clock, 15.0, 22.0 + 26.0 * warning)
	if act == &"rise" and warning > 0.0:
		for i in 9:
			# Cracks run out from the middle, and light stands up out of them.
			var way := (i - 4) / 4.0
			var x := way * 78.0 * minf(warning * 1.8, 1.0)
			canvas.draw_line(at + Vector2(x * 0.5, -1), at + Vector2(x, -1.0 + 2.0 * sin(i * 3.0)), Color(1.0, 0.75, 0.3, warning), 2.4)
			var high := (24.0 + 40.0 * absf(sin(i * 2.1 + clock * 9.0))) * warning * (1.0 - 0.5 * absf(way))
			canvas.draw_polygon(PackedVector2Array([at + Vector2(x - 5.0, 0), at + Vector2(x + 5.0, 0), at + Vector2(x + way * 9.0, -high)]), PackedColorArray([Color(1.0, 0.6, 0.15, 0.7), Color(1.0, 0.6, 0.15, 0.7), Color(1.0, 0.85, 0.4, 0.0)]))


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake or _deep >= 0.99:
		return
	var frame := _frame()
	var floor_ := Vector2(position.x, ground())
	if act == &"rise":
		draw_impact(canvas, floor_, since(0.95, 0.75), 175.0, 120.0, Color("5b3036"), Color(1.0, 0.55, 0.1), 44)
		_draw_splash(canvas, floor_, since(0.95, 0.7), 84.0)
	elif act == &"dive":
		draw_impact(canvas, floor_, since(0.62, 0.6), 170.0, 84.0, Color("5b3036"), Color(1.0, 0.55, 0.1), 24)
		_draw_splash(canvas, floor_, since(0.6, 0.6), 60.0)
	if _deep > 0.05:
		return
	var mouth := mark(MOUTHS[frame])
	var stone := mark(STONES[frame])
	# The stone on his chest beats faster the more he is hurt.
	var beat := pow(maxf(sin(clock * (4.0 + 5.0 * (1.0 - health / max_health))), 0.0), 3.0)
	FlowBlast.light(canvas, stone, 17.0 + 11.0 * beat, Color(0.55, 0.92, 1.0, 0.8) if frame == 6 else Color(1.0, 0.85, 0.35, 0.55 + 0.4 * beat))
	if frame == 1:
		draw_gather(canvas, mark(Vector2(13, -108)), Color(1.0, 0.7, 0.2), 74.0, 16)
	elif frame == 2:
		var age := clock - _pose_at
		var part := clampf(age / 0.35, 0.0, 1.0)
		FlowBlast.light(canvas, mouth, 62.0 * (1.0 - part) + 24.0, Color(1.0, 0.7, 0.25, 0.95 * (1.0 - 0.6 * part)))
		draw_tongue(canvas, mouth, mouth + Vector2(side * (46.0 + 34.0 * sin(PI * part)), 12.0), 24.0, 12, 1.0 - 0.5 * part)
		canvas.draw_arc(mouth, 10.0 + 44.0 * part, -1.1 if side > 0 else PI - 1.1, 1.1 if side > 0 else PI + 1.1, 26, Color(1.0, 0.9, 0.6, 1.0 - part), 4.0 * (1.0 - part) + 0.4)
	elif frame == 3:
		_draw_roar(canvas, mouth)
	var cold := clock - _hurt_at
	if cold >= 0.0 and cold < 0.55:
		_draw_frost(canvas, stone, cold / 0.55)


## Molten drops leave the floor in a crown and stretch as they fly.
func _draw_splash(canvas: CanvasItem, at: Vector2, part: float, high: float) -> void:
	if part < 0.0 or part >= 1.0:
		return
	for i in 18:
		var lean := (i - 8.5) / 8.5
		var speed := Vector2(lean * 120.0, -high * (4.2 - 1.6 * absf(lean)) * (0.75 + 0.25 * sin(i * 4.0)))
		var spot := at + speed * part + Vector2(0, high * 4.4 * part * part)
		if spot.y > at.y:
			continue
		var tail := (speed + Vector2(0, high * 8.8 * part)) * 0.05
		canvas.draw_line(spot, spot - tail, Color(1.0, 0.45, 0.08, 1.0 - part), 6.0 * (1.0 - part) + 1.0)
		canvas.draw_line(spot, spot - tail * 0.6, Color(1.0, 0.92, 0.55, 1.0 - part), 2.6 * (1.0 - part) + 0.5)


## Rings of sound go up out of his throat and shake the roof loose.
func _draw_roar(canvas: CanvasItem, mouth: Vector2) -> void:
	FlowBlast.light(canvas, mouth, 40.0 + 9.0 * sin(clock * 37.0), Color(1.0, 0.7, 0.25, 0.9))
	draw_tongue(canvas, mouth, mouth + Vector2(sin(clock * 5.0) * 12.0, -74), 24.0, 13)
	for i in 4:
		var part := fposmod(clock * 1.9 + i * 0.25, 1.0)
		var wide := 0.75 + 0.1 * sin(clock * 40.0 + i)
		canvas.draw_arc(mouth, 16.0 + 116.0 * part, -PI * 0.5 - wide, -PI * 0.5 + wide, 32, Color(1.0, 0.85, 0.55, 0.75 * (1.0 - part)), 3.4 * (1.0 - part) + 0.6)
	for i in 12:
		var part := fposmod(clock * 1.1 + i * 0.381, 1.0)
		canvas.draw_rect(Rect2(position.x + sin(i * 2.7) * 130.0, arena.position.y + 20.0 + 110.0 * part * part, 2.0, 3.0 + 4.0 * part), Color(0.75, 0.55, 0.5, 0.8 * (1.0 - part)))


## Ice bites: a white star, splinters, and cold steam off the hot rock.
func _draw_frost(canvas: CanvasItem, at: Vector2, part: float) -> void:
	FlowBlast.light(canvas, at, 58.0 * (1.0 - part) + 10.0, Color(0.55, 0.9, 1.0, 0.9 * (1.0 - part)))
	canvas.draw_arc(at, 8.0 + 46.0 * sqrt(part), 0.0, TAU, 36, Color(0.8, 0.97, 1.0, 1.0 - part), 3.0 * (1.0 - part) + 0.4)
	for i in 11:
		var way := Vector2.from_angle(TAU * i / 11.0 + 0.3)
		var spot := at + way * (12.0 + (36.0 + 10.0 * (i % 3)) * sqrt(part)) + Vector2(0, 26.0 * part * part)
		var long := way * 8.0 * (1.0 - part)
		var thin := way.orthogonal() * 2.2 * (1.0 - part)
		if long.length() > 1.0:
			canvas.draw_colored_polygon(PackedVector2Array([spot + long, spot + thin, spot - long, spot - thin]), Color(0.75, 0.95, 1.0, 1.0 - part))
	for i in 6:
		SteamVent.puff(canvas, i, at + Vector2(sin(i * 2.4) * 26.0, -10.0 - 46.0 * part), 11.0 + 18.0 * part, i + part, Color(0.92, 0.97, 1.0, 0.6 * (1.0 - part)))


func bot_plan(player: Player) -> Dictionary:
	if act == &"rise" and _deep > 0.0:
		return {"x": position.x + (-190.0 if position.x > middle() else 190.0), "attack": ""}
	if player.temperature.state() != KelvinState.ICE:
		for one: ReboundField.Target in field.player.rebound_field.targets:
			if not one.is_shot and one.element == KelvinState.ICE and one.rest <= 0.0:
				return {"x": one.position.x, "touch": one.position, "grab": true, "attack": ""}
	var from := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + from * 170.0
	if x < arena.position.x + 24.0 or x > arena.end.x - 24.0:
		x = position.x - from * 170.0
	return {"x": x, "attack": "tap", "keep": player.temperature.state() == KelvinState.ICE}
