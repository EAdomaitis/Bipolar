extends Piece
## {"at": middle}. A target to aim at. Every shot ends in its middle, so an Ice charge bursts there, and dotted lines show
## which way its four pieces fly. He can walk through it.

const HALF := 13.0
const GUIDE := 200.0
const RED := Color("ff4f6d")

var _at := Vector2.ZERO
var _flash := 0.0
## How far each slant is open, in the order of CombatField.SLANTS.
var _open: Array[float] = [60.0, 60.0, 60.0, 60.0]


func build() -> void:
	_at = point("at")


func step(_delta: float) -> void:
	for shot in shots_in(Rect2(_at, Vector2.ZERO).grow(HALF)):
		if shot.kind != CombatField.Kind.CHIP:
			_flash = 1.0
			room.combat.end_shot(shot, _at)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	# Here and not in step(), so the lines are right before the clock starts too.
	for i in _open.size():
		var way := CombatField.SLANTS[i].normalized()
		_open[i] = room.combat.open_distance(_at + way * (HALF * 1.6), way, GUIDE)
	super(delta)


func _draw() -> void:
	var is_ready: bool = player.temperature.state() == KelvinState.ICE and player.attack.charge > 0.0
	var ice: Color = KelvinState.BRIGHT[KelvinState.ICE]
	for i in _open.size():
		var way := CombatField.SLANTS[i].normalized()
		var far := fmod(time * 26.0, 12.0)
		while far < _open[i]:
			draw_circle(_at + way * (HALF * 1.6 + far), 2.2, Color(ice, (1.0 if is_ready else 0.8) * (1.0 - far / GUIDE * 0.6)))
			far += 12.0
	var pulse := 0.5 + 0.5 * sin(time * 4.0)
	draw_circle(_at, HALF * (1.7 + 0.2 * pulse), Color(RED, 0.16 + 0.14 * pulse + 0.4 * _flash))
	draw_circle(_at, HALF + 2.0, Color("17122b"))
	for ring: Array in [[1.0, RED], [0.72, Color.WHITE], [0.46, RED], [0.2, Color.WHITE]]:
		draw_circle(_at, HALF * ring[0], (ring[1] as Color).lerp(Color.WHITE, _flash))
