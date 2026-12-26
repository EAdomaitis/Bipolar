class_name KettleCrab
extends Enemy
## A crab with a boiling pot for a shell. Its claws push Kelvin back, but the steam from its lid lifts whoever is
## above it. Shots work, though a crab that is gone lifts nobody.

const SPEED := 34.0
const EVERY := 3.0
const STEAM := 1.1
const REACH := 230.0
const HALF := 24.0

var _clock := 0.0
var _way := -1


func _init() -> void:
	max_health = 6.0
	radius = 20.0
	perch = Vector2(56, 24)


func reset() -> void:
	super()
	_clock = 0.0
	_way = -1


## 0 to 1 while steam pours out.
func steam() -> float:
	var at := fmod(_clock, EVERY) - (EVERY - STEAM)
	return clampf(at * 6.0, 0.0, 1.0) if at > 0.0 else 0.0


func update(step: float, player: Player, _combat: CombatField) -> void:
	_clock += step
	var wait := EVERY - STEAM - fmod(_clock, EVERY)
	warning = clampf(1.0 - wait / 0.6, 0.0, 1.0) if wait > 0.0 else 0.0
	if steam() > 0.0:
		var feet := player.global_position
		if absf(feet.x - position.x) < HALF and feet.y < position.y - 10.0 and feet.y > position.y - REACH and not player.is_dashing:
			player.velocity.y = maxf(player.velocity.y - 5200.0 * step, -430.0)
		return
	if warning <= 0.0:
		position.x += _way * SPEED * step
		if absf(position.x - home.x) >= roam:
			position.x = home.x + roam * _way
			_way = -_way


func draw_over(canvas: CanvasItem, time: float) -> void:
	SteamVent.draw_steam(canvas, position + Vector2(0, -24), Vector2.UP, REACH - 20.0, HALF, steam(), time)


func pictures() -> Array[StringName]:
	return [&"crab"]


func look() -> Dictionary:
	var frame: int = [1, 0, 2, 0][int(_clock * 7.5) % 4]
	if steam() > 0.0:
		frame = 5
	elif warning > 0.0:
		# The lid rattles from side to side.
		frame = 3 + int(_clock * 14.0) % 2
	elif _clock > EVERY and fmod(_clock, EVERY) < 0.24:
		frame = 6
	if is_hurt():
		frame = 7
	return {"sheet": &"crab", "frame": frame, "at": Vector2(sin(_clock * 70.0) * 1.2 * warning, 20.0), "flips": false}
