class_name Lockjaw
extends Boss
## The jungle's mini-boss: a plant with three mouths. Purple opens first, then blue, then orange. Each only feels
## shots of its own state, so Kelvin has to change state between them. Moths in the room do that.

const HEADS: Array[StringName] = [KelvinState.FLOW, KelvinState.ICE, KelvinState.FIRE]
## Where each mouth is.
const MOUTHS: Array[Vector2] = [Vector2(-70, -86), Vector2(2, -122), Vector2(68, -84)]

var _snap := 0.0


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
		_snap = 1.0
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


func look() -> Dictionary:
	_snap = maxf(_snap - 0.05, 0.0)
	var breath := sin(clock * 2.6) * 0.018
	return {"sheet": &"lockjaw", "flips": false, "size": Vector2(1.0 - breath + 0.04 * _snap, 1.0 + breath - 0.06 * _snap + 0.05 * warning),
			"at": Vector2(sin(clock * 60.0) * 1.5 * warning, 0)}


func draw_over(canvas: CanvasItem, time: float) -> void:
	if not is_awake:
		return
	var color: Color = KelvinState.COLORS[element()]
	var at := position + MOUTHS[mini(phase, 3) - 1]
	canvas.draw_arc(at, 27.0 + 2.0 * sin(time * 5.0), 0, TAU, 32, Color(color, 0.9), 2.5)
	canvas.draw_circle(at, 30.0 + 10.0 * warning, Color(color, 0.14 + 0.25 * warning))
	# The mouths that are finished hang dark.
	for i in mini(phase, 3) - 1:
		canvas.draw_circle(position + MOUTHS[i], 26.0, Color(0.03, 0.05, 0.10, 0.62))


func bot_plan(player: Player) -> Dictionary:
	if player.temperature.state() != element():
		var moths: Array = field.player.rebound_field.targets.filter(func(m: ReboundField.Target) -> bool: return not m.is_shot)
		# From the wrong side of Flow it takes the other moth first.
		var wanted := element()
		for one: ReboundField.Target in moths:
			if wanted == KelvinState.FLOW:
				wanted = KelvinState.FIRE if player.temperature.state() == KelvinState.ICE else KelvinState.ICE
			if one.element == wanted and one.rest <= 0.0:
				return {"x": one.position.x, "touch": one.position, "grab": true, "attack": ""}
	var from := 1.0 if player.global_position.x > position.x else -1.0
	return {"x": position.x + from * 170.0, "attack": "tap"}
