class_name Gatekeeper
extends Boss
## The ice world's mini-boss: a castle gate that came alive. Its two plates cover its sides, then its top and bottom.
## Level shots get in when its sides are open. Slanted ice gets in when they are not.

const HOVER := 62.0
const STUCK_TIME := 2.2
const CHARGE_SPEED := 560.0

var are_sides_shut := true
var is_open := false
var _from := Vector2.ZERO


func _init() -> void:
	super()
	title = "THE GATEKEEPER"
	max_health = 90.0
	box = Rect2(-44, -40, 88, 80)
	chip_damage = 3.0
	touch = KelvinState.ICE
	pause = 0.55
	stages = [0.5]
	plans = [[&"turn", &"fan", &"turn", &"sweep", &"charge"], [&"turn", &"icicles", &"fan", &"turn", &"sweep", &"icicles", &"charge"]]


func reset() -> void:
	super()
	are_sides_shut = true
	is_open = false


func blocks(way: Vector2) -> bool:
	if is_open:
		return false
	return absf(way.y) < 0.5 if are_sides_shut else absf(way.y) >= 0.5


func takes(_element: StringName, _kind: int) -> float:
	return 1.6 if is_open else 1.0


func _hover(player: Player, speed := 70.0) -> void:
	var wanted := Vector2(clampf(player.global_position.x + (130.0 if position.x > player.global_position.x else -130.0), arena.position.x + 70.0, arena.end.x - 70.0), ground() - HOVER + sin(clock * 2.0) * 5.0)
	position = position.move_toward(wanted, speed * _step)


func rest_step(player: Player) -> void:
	face(player)
	_hover(player)


func turn(player: Player) -> void:
	_hover(player, 40.0)
	if once(0.45):
		are_sides_shut = not are_sides_shut
		guard = 1.0
	if t > 0.8:
		done()


## Icicles in a fan with one wide gap in it.
func fan(player: Player) -> void:
	_hover(player, 20.0)
	if warn(0.75):
		_from = player.chest() - position
		return
	if once(0.75):
		for i: int in [-3, -2, -1, 1, 2, 3]:
			field.threats.throw(position, _from.normalized().rotated(i * 0.2) * 250.0, KelvinState.ICE, &"icicle", 6.0)
	if phase > 1 and once(1.15):
		for i: int in [-2, -1, 0, 1, 2]:
			field.threats.throw(position, _from.normalized().rotated(i * 0.24) * 230.0, KelvinState.FLOW, &"orb", 5.0)
	if t > 1.7:
		done()


## Drops low and sends a wave each way along the floor.
func sweep(_player: Player) -> void:
	if warn(0.7):
		position.y = lerpf(position.y, ground() - 46.0, 0.12)
		return
	if once(0.7):
		field.slammed.emit(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			field.threats.wave(Vector2(position.x + way * 30.0, ground()), way * 300.0, KelvinState.ICE)
	if t > 1.5:
		done()


## Down from the ceiling, one after another, always starting above Kelvin.
func icicles(player: Player) -> void:
	_hover(player, 40.0)
	warn(0.5)
	var index := beat(0.5, 0.28, 5)
	if index >= 0:
		var x := clampf(player.global_position.x, arena.position.x + 12.0, arena.end.x - 12.0)
		var icicle := field.threats.throw(Vector2(x, arena.position.y + 14.0), Vector2.ZERO, KelvinState.ICE, &"icicle", 7.0)
		icicle.delay = 0.45
		icicle.pull = 900.0
		icicle.velocity = Vector2(0, 60)
	if t > 2.6:
		done()


func charge(player: Player) -> void:
	if t < 0.9:
		warn(0.9)
		face(player)
		position.y = lerpf(position.y, ground() - 44.0, 0.1)
		position.x -= side * 26.0 * _step
		return
	if not is_open:
		position.x += side * CHARGE_SPEED * _step
		var edge := arena.end.x - 46.0 if side > 0 else arena.position.x + 46.0
		if (position.x - edge) * side >= 0.0:
			position.x = edge
			is_open = true
			t = 1.0
			field.slammed.emit(position + Vector2(side * 40.0, 0))
		elif t > 3.0:
			done()
		return
	if t > 1.0 + STUCK_TIME:
		is_open = false
		done()


func pictures() -> Array[StringName]:
	return [&"gatekeeper"]


func look() -> Dictionary:
	var frame := 0 if are_sides_shut else 1
	if is_open:
		frame = 11 if t < 1.35 else 4
	elif act == &"charge" and t >= 0.9:
		frame = 3
	elif act == &"turn" and absf(t - 0.45) < 0.14:
		frame = 6
	elif act == &"sweep":
		frame = 7 if warning > 0.0 else 8 if t < 1.1 else frame
	elif act == &"fan":
		frame = 9 if warning > 0.0 else 10 if t < 1.4 else frame
	elif warning > 0.0 and are_sides_shut:
		frame = 2
	return {"sheet": &"gatekeeper", "frame": frame, "at": Vector2(sin(clock * 80.0) * 2.0 * warning, 0), "flips": act in [&"charge", &"sweep"],
			"tint": Color.WHITE.lerp(Color(1.5, 1.6, 1.8), guard * 0.5)}


## For the bot: shoot when the sides are open, and keep a jump's distance otherwise.
func bot_plan(player: Player) -> Dictionary:
	var side_ := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + side_ * (170.0 if are_sides_shut and not is_open else 120.0)
	if x < arena.position.x + 30.0 or x > arena.end.x - 30.0:
		x = position.x - side_ * 170.0
	return {"x": x, "attack": "tap"}
