class_name Enemy
extends RefCounted
## The part every enemy shares. To add one, extend this, override update() and
## list it in CombatField.kinds and LevelData.ENEMIES.

var position := Vector2.ZERO
## Where it was a step ago, kept by the room. Only for drawing.
var was_at := Vector2.INF
var home := Vector2.ZERO
## How far it wanders to each side of home.
var roam := 50.0
var max_health := 4.0
var health := 4.0
var radius := 17.0
## Which way it faces: -1 left, 1 right.
var side := -1
var is_gone := false
## Seconds until another one arrives. INF means not until Kelvin starts again.
var return_time := INF
var rest := 0.0
## 0 to 1 while it warns that it is about to attack.
var warning := 0.0
## 1 right after an attack, falling to 0 when it can attack again.
var cooling := 0.0
## The heat it is breathing out right now, or an empty area.
var flame := Rect2()
var flash := 0.0
## 1 right after a hit, falling to 0 more slowly than the flash. It holds while frozen. Only for drawing.
var sore := 0.0
## Seconds left frozen. It hangs still, does no harm, and Kelvin can stand on it.
var frozen := 0.0
## How long that was at first.
var froze_for := CombatField.FREEZE_TIME
## The step it makes while frozen: how wide, and how far above its middle.
var perch := Vector2(46, 22)
## 1 right after its armor stopped something, falling to 0.
var guard := 0.0

## Its body around `position`. Empty means it is round, with `radius`.
var box := Rect2()
var is_boss := false
var is_awake := true
## False for things that only help or stand in the way: touching one does nothing.
var is_harmful := true
## Ice hurts what it cannot freeze.
var can_freeze := true
var chip_damage := 0.0
## Where the attack it is judging now came in, and how it got there.
var hit_at := Vector2.ZERO
## Where it fights, from the level file, and a name shared with things it belongs to.
var arena := Rect2()
var link := ""
## What a bump does. Flow only knocks him back.
var touch := KelvinState.FLOW
## Set while Kelvin can rebound off it, which uses it up.
var grab: ReboundField.Target
## Set by CombatField.
var field: CombatField


## Runs `draw` with the enemy where it should be seen right now, so its own art needs no changes.
func draw_smoothly(draw: Callable) -> void:
	var real := position
	position = Smooth.between(was_at, position)
	draw.call()
	position = real


func reset() -> void:
	health = max_health
	is_gone = false
	rest = 0.0
	warning = 0.0
	cooling = 0.0
	flash = 0.0
	sore = 0.0
	frozen = 0.0
	guard = 0.0
	flame = Rect2()
	position = home
	drop_grab()


## True when it is armored against something coming this way.
func blocks(_way: Vector2) -> bool:
	return false


## How much an attack hurts it: 1 is normal, and 0 bounces off.
func takes(_element: StringName, _kind: int) -> float:
	return 1.0


## True while Kelvin can stand on it.
func is_perch() -> bool:
	return frozen > 0.0


## The area it covers now. Round ones are measured by distance instead.
func body() -> Rect2:
	return Rect2(position + box.position, box.size) if box.size.x > 0.0 else Rect2(position, Vector2.ZERO).grow(radius)


func is_near(point: Vector2, reach: float) -> bool:
	if box.size.x > 0.0:
		var area := body()
		return point.distance_to(point.clamp(area.position, area.end)) <= reach
	return point.distance_to(position) <= reach + radius


func meets(area: Rect2, share := 1.0) -> bool:
	if box.size.x > 0.0:
		return body().intersects(area)
	return position.distance_to(position.clamp(area.position, area.end)) < radius * share


## How to draw it: {"sheet", "frame"} and maybe "at", "flip", "size", "turn", "tint". Empty for those with art of their own.
func look() -> Dictionary:
	return {}


## Every sheet it can show, so they are loaded before the level starts.
func pictures() -> Array[StringName]:
	return []


## True while its hurt drawing should show: just hit, held in ice, or beaten.
func is_hurt() -> bool:
	return is_gone or sore > 0.0 or frozen > 0.0


## Anything extra, like a line that shows where it aims. Drawn under it.
func draw_under(_canvas: CanvasItem, _time: float) -> void:
	pass


func draw_over(_canvas: CanvasItem, _time: float) -> void:
	pass


## Lets Kelvin launch off it.
func offer_grab(element: StringName) -> void:
	if grab != null or field == null or field.player.rebound_field == null:
		return
	grab = ReboundField.Target.new()
	grab.element = element
	grab.is_shot = true
	grab.life = INF
	grab.return_time = 9.0
	grab.position = position
	field.player.rebound_field.targets.append(grab)


func drop_grab() -> void:
	if grab != null:
		field.player.rebound_field.targets.erase(grab)
		grab = null


## Keeps the launch point on it. Returns true once Kelvin has used it.
func follow_grab() -> bool:
	if grab == null:
		return false
	if grab.was_redirected:
		return true
	if field.player.rebound_target != grab:
		grab.position = position + grab_spot()
	return false


func grab_spot() -> Vector2:
	return Vector2.ZERO


## Called when it is beaten.
func fall() -> void:
	pass


## Called when it thaws.
func wake() -> void:
	pass


## One step of its behavior while it is not gone or frozen.
func update(_step: float, _player: Player, _field: CombatField) -> void:
	pass
