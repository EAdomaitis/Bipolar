class_name Enemy
extends RefCounted
## The part every enemy shares. To add one, extend this, override update() and
## list it in CombatField.kinds and LevelData.ENEMIES.

## Where it is, and how Kelvin can rebound off it.
var target: ReboundField.Target
var home := Vector2.ZERO
var max_health := 2.0
var health := 2.0
var radius := 12.0
## A calm enemy never attacks and does no harm.
var is_calm := false
var is_gone := false
## 0 to 1 while it warns that it is about to attack.
var warning := 0.0
var frozen_left := 0.0
var flash := 0.0
## Holds Kelvin up while the enemy is frozen.
var block: StaticBody2D


func reset() -> void:
	health = max_health
	is_gone = false
	warning = 0.0
	flash = 0.0
	target.wobble = Vector2.ZERO
	target.position = home


## One step of its behavior, while it is neither frozen nor gone.
func update(_step: float, _player: Player, _field: CombatField) -> void:
	pass
