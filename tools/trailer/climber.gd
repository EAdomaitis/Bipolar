extends PlayerControls
## Wall-jumps up the movement room's shaft, then runs off along the ledge.

var room: MovementRoom
var side := 1.0
var _hold := 0
var _on_wall := 0


func poll() -> void:
	var p := room.player
	jump_pressed = false
	if p.global_position.y < 62.0 or p.global_position.x > 1200.0:
		move = 1.0
	else:
		move = side
		_on_wall = _on_wall + 1 if p.is_on_wall() and not p.is_on_floor() else 0
		if p.is_on_floor() and _hold <= 0:
			jump_pressed = true
			_hold = 26
		elif _on_wall >= 3:
			side = -side
			move = side
			jump_pressed = true
			_hold = 26
			_on_wall = 0
	_hold -= 1
	jump_held = _hold > 0
