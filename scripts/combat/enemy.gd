class_name Enemy
extends RefCounted
## The part every enemy shares. To add one, extend this, override update() and
## list it in CombatField.kinds and LevelData.ENEMIES.

var position := Vector2.ZERO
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
## Seconds left frozen. It hangs still, does no harm, and Kelvin can stand on it.
var frozen := 0.0
## The step it makes while frozen: how wide, and how far above its middle.
var perch := Vector2(46, 22)
## 1 right after its armor stopped something, falling to 0.
var guard := 0.0


func reset() -> void:
	health = max_health
	is_gone = false
	rest = 0.0
	warning = 0.0
	cooling = 0.0
	flash = 0.0
	frozen = 0.0
	guard = 0.0
	flame = Rect2()
	position = home


## True when it is armored against something coming this way.
func blocks(_way: Vector2) -> bool:
	return false


## Called when it thaws.
func wake() -> void:
	pass


## One step of its behavior while it is not gone or frozen.
func update(_step: float, _player: Player, _field: CombatField) -> void:
	pass
