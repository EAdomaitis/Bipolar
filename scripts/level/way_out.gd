class_name WayOut
extends GoalGate
## The gate of a free-play room. Nothing is timed: walking into it marks the room as done on the map and goes back there.

signal reached

## Long enough to see and hear the gate take him.
const TIME := 1.1

var _room: MovementRoom
var _left := 0.0


func setup(room: MovementRoom) -> void:
	_room = room
	position = room.level.goal


func start_over() -> void:
	is_reached = false


func _physics_process(delta: float) -> void:
	if is_reached:
		_left -= delta
		if _left <= 0.0:
			set_physics_process(false)
			Game.leave_level(get_tree())
		return
	var offset := _room.player.global_position - position
	if not _room.player.is_out and absf(offset.x) < TimeTrial.GOAL_REACH.x and absf(offset.y) < TimeTrial.GOAL_REACH.y:
		is_reached = true
		_left = TIME
		_room.player.stop()
		Progress.finish(Game.level)
		reached.emit()
