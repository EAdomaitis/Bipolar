extends PlayerControls
## Plays a scripted run: always right, with jumps and dashes at set places.

var room: MovementRoom
## Each: [x to jump at, steps to hold].
var jumps: Array = []
## Each: [x to start, x to stop].
var dashes: Array = []
var _hold := 0
var _dashed := false


func poll() -> void:
	var x := room.player.global_position.x
	move = 1.0
	jump_pressed = false
	for jump: Array in jumps:
		if x >= jump[0] and x < jump[0] + 12.0 and room.player.is_on_floor():
			jump_pressed = true
			_hold = jump[1]
	_hold -= 1
	jump_held = _hold > 0
	dash_held = dashes.any(func(d: Array) -> bool: return x >= d[0] and x < d[1])
	dash_pressed = dash_held and not _dashed
	_dashed = dash_held
