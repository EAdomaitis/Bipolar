class_name MagmaWyrm
extends Boss
## The volcano's boss, and the minotaur's opposite: only ice hurts him. He dives into the floor and comes up
## somewhere else. The ice moth is high over the steam, and his own fire keeps pushing Kelvin the wrong way.

const PLACES: Array[float] = [0.18, 0.5, 0.82]

var _deep := 1.0
var _place := 2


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
	is_harmful = false


func is_up() -> bool:
	return _deep < 0.3


func takes(element: StringName, kind: int) -> float:
	if not is_up() or element != KelvinState.ICE:
		return 0.0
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


func look() -> Dictionary:
	if _deep >= 0.99:
		return {}
	var sway := sin(clock * 2.0) * 0.03
	return {"sheet": &"wyrm", "at": Vector2(sin(clock * 60.0) * 1.5 * warning, _deep * 60.0), "size": Vector2(1.0 - _deep * 0.5 + 0.03 * warning, 1.0 - _deep * 0.92 + sway * 0.5), "turn": sway,
			"flips": true, "tint": Color(1.4, 1.1, 0.9) if warning > 0.6 else Color.WHITE}


func draw_under(canvas: CanvasItem, time: float) -> void:
	if not is_awake or _deep < 0.05 and act != &"rise":
		return
	# The floor glows where he will come up.
	var heat := maxf(warning, 1.0 - _deep)
	for i in 4:
		canvas.draw_rect(Rect2(position.x - 60.0 + i * 8.0, ground() - 5.0 - i * 4.0, 120.0 - i * 16.0, 5.0 + i * 3.0), Color(1.0, 0.45 + i * 0.12, 0.1, 0.35 * heat * (0.8 + 0.2 * sin(time * 20.0))))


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
	return {"x": x, "attack": "tap"}
