class_name MirrorKnight
extends Boss
## The ruins' mini-boss. His shield always faces Kelvin, so shoot the other way: the portals at both ends of the room
## bring the shot round behind him. He only drops the shield right after a swing.

var _is_bare := false
var _lunge := 0.0


func _init() -> void:
	super()
	title = "THE MIRROR KNIGHT"
	max_health = 54.0
	box = Rect2(-46, -120, 92, 120)
	pause = 0.7
	stages = [0.5]
	plans = [[&"slash", &"stars", &"lunge", &"stars"], [&"slash", &"lunge", &"stars", &"slash", &"storm"]]


func reset() -> void:
	super()
	_is_bare = false


func blocks(way: Vector2) -> bool:
	return not _is_bare and way.x * side < 0.0


func takes(_element: StringName, _kind: int) -> float:
	return 1.5 if _is_bare else 1.2


func rest_step(player: Player) -> void:
	face(player)
	position.x = move_toward(position.x, clampf(player.global_position.x - side * 170.0, arena.position.x + 90.0, arena.end.x - 90.0), 55.0 * _step)


func slash(player: Player) -> void:
	_is_bare = t > 0.75 and t < 1.7
	if t < 0.05:
		face(player)
	if warn(0.75):
		return
	if once(0.75) or (phase > 1 and once(1.05)):
		slam(Vector2(position.x + side * 60.0, ground()))
		field.threats.wave(Vector2(position.x + side * 60.0, ground()), side * 330.0, KelvinState.FLOW, 30.0)
	if t > 1.8:
		_is_bare = false
		done()


func stars(player: Player) -> void:
	if warn(0.7):
		face(player)
		return
	var index := beat(0.7, 0.4, 1 + phase)
	if index >= 0:
		aimed(player.chest(), position + Vector2(0, -102), 3 + index, 0.28, 190.0, KelvinState.ICE if index % 2 == 0 else KelvinState.FIRE, &"star", 6.0)
	if t > 1.9:
		done()


## A dash with the sword out. Jump over him.
func lunge(player: Player) -> void:
	if t < 0.9:
		warn(0.9)
		face(player)
		position.x -= side * 14.0 * _step
		return
	box = Rect2(-50, -64, 100, 64)
	position.x = clampf(position.x + side * 470.0 * _step, arena.position.x + 70.0, arena.end.x - 70.0)
	_lunge = 1.0
	if t > 1.5:
		box = Rect2(-46, -120, 92, 120)
		_lunge = 0.0
		_is_bare = true
		if t > 2.3:
			_is_bare = false
			done()


func storm(_player: Player) -> void:
	if warn(0.9):
		return
	var index := beat(0.9, 0.5, 3)
	if index >= 0:
		field.threats.ring(position + Vector2(0, -100), 12, 130.0, index * 0.13, KelvinState.FIRE if index % 2 == 0 else KelvinState.ICE)
	if t > 2.6:
		done()


func look() -> Dictionary:
	var lean := side * (0.22 if _lunge > 0.0 and t < 1.5 else -0.08 * warning if act == &"lunge" else 0.0)
	return {"sheet": &"mirror_knight", "at": Vector2(0, sin(clock * 2.4) * 2.0 - 2.0), "turn": lean, "size": Vector2(1.0, 0.8 if act == &"lunge" and t > 0.9 and t < 1.5 else 1.0),
			"tint": Color(1.0, 1.0, 1.0) if not _is_bare else Color(1.3, 1.15, 0.9)}


func draw_over(canvas: CanvasItem, time: float) -> void:
	if _is_bare or not is_awake:
		return
	var at := position + Vector2(side * 58.0, -60)
	canvas.draw_arc(at - Vector2(side * 30.0, 0), 62.0, (0.0 if side > 0 else PI) - 0.9, (0.0 if side > 0 else PI) + 0.9, 24, Color(1.0, 0.92, 0.6, 0.45 + 0.2 * sin(time * 5.0) + guard * 0.4), 3.0)


func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + from * 170.0
	var away := int(from)
	if x < arena.position.x + 50.0 or x > arena.end.x - 50.0:
		x = position.x - from * 170.0
	return {"x": x, "attack": "tap", "face": -away if _is_bare else away}
