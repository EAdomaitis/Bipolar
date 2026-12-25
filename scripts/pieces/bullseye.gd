extends Piece
## {"at": middle}. A target to aim at. Every shot ends in its middle, so an Ice charge bursts there, and dotted lines show
## which way its four pieces fly. He can walk through it.
## "breaks": it shatters instead, and has to be broken before the level can end. Flow charges fly on through it, and so do
## the pieces of an ice charge. "needs": "flow", "ice" or "fire", the only kind of attack it breaks from.
## "across" and "rise": how far it swings each way, once "every" so many seconds.

const HALF := 13.0
const GUIDE := 200.0
const RED := Color("ff4f6d")
const FALL_TIME := 0.6

var is_broken := false
var _home := Vector2.ZERO
var _at := Vector2.ZERO
var _clock := 0.0
var _flash := 0.0
var _since_broken := 9.0
## How far each slant is open, in the order of CombatField.SLANTS.
var _open: Array[float] = [60.0, 60.0, 60.0, 60.0]


func build() -> void:
	_home = point("at")
	_at = _home


func breaks() -> bool:
	return data.get("breaks", false) == true


func place() -> Vector2:
	return _at


## Puts it back together. A fall does not do that, only starting the level again.
func mend() -> void:
	is_broken = false
	_clock = 0.0
	_at = _home
	_since_broken = 9.0


func step(delta: float) -> void:
	_clock += delta
	var swing := Vector2(number("across", 0.0), number("rise", 0.0))
	if swing != Vector2.ZERO:
		_at = _home + swing * sin(TAU * _clock / maxf(number("every", 3.0), 0.5))
	if is_broken:
		return
	for shot: CombatField.Shot in room.combat.shots.duplicate():
		if not shot.is_over and shot.position.distance_to(_at) < HALF + CombatField.RADIUS[shot.kind]:
			_take(shot)
			if is_broken:
				return
	if breaks() and _breaks_from(KelvinState.FIRE) and room.combat.flame.size.x > 0.0 and room.combat.flame.grow(HALF * 0.6).has_point(_at):
		shatter()


func _take(shot: CombatField.Shot) -> void:
	if not breaks():
		if shot.kind != CombatField.Kind.CHIP:
			_flash = 1.0
			room.combat.end_shot(shot, _at)
		return
	if not _breaks_from(shot.element):
		_flash = 1.0
		shot.is_over = true
		room.combat.blocked.emit(_at)
		return
	shatter()
	if shot.kind == CombatField.Kind.SHARD:
		room.combat.end_shot(shot, _at)
	elif shot.kind == CombatField.Kind.PELLET:
		shot.is_over = true


func _breaks_from(element: StringName) -> bool:
	return data.get("needs", "") in ["", String(element)]


func shatter() -> void:
	if is_broken:
		return
	is_broken = true
	_since_broken = 0.0
	field.target_broken.emit(self)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	_since_broken += delta
	if _shows_guides():
		# Here and not in step(), so the lines are right before the clock starts too.
		for i in _open.size():
			var way := CombatField.SLANTS[i].normalized()
			_open[i] = room.combat.open_distance(_at + way * (HALF * 1.6), way, GUIDE)
	super(delta)


func _is_ready() -> bool:
	return player.temperature.state() == KelvinState.ICE and player.attack.charge > 0.0


## One that breaks only shows its lines while he is charging ice.
func _shows_guides() -> bool:
	return not breaks() or (not is_broken and _is_ready() and _breaks_from(KelvinState.ICE))


func color() -> Color:
	var needs: String = data.get("needs", "")
	return RED if needs == "" else KelvinState.COLORS.get(StringName(needs), RED)


func _draw() -> void:
	if is_broken:
		_draw_pieces()
		return
	if _shows_guides():
		var ice: Color = KelvinState.BRIGHT[KelvinState.ICE]
		var strong := 0.45 if breaks() else 1.0 if _is_ready() else 0.8
		for i in _open.size():
			var way := CombatField.SLANTS[i].normalized()
			var far := fmod(time * 26.0, 12.0)
			while far < _open[i]:
				draw_circle(_at + way * (HALF * 1.6 + far), 2.2, Color(ice, strong * (1.0 - far / GUIDE * 0.6)))
				far += 12.0
	draw_face(self, _at, HALF, color(), 0.5 + 0.5 * sin(time * 4.0), _flash, breaks())


## The rings, for anything that shows a target. One that breaks is white outside, with a chip out of its edge.
static func draw_face(canvas: CanvasItem, at: Vector2, half: float, shade: Color, pulse: float, flash := 0.0, is_clay := false) -> void:
	canvas.draw_circle(at, half * (1.7 + 0.2 * pulse), Color(shade, 0.16 + 0.14 * pulse + 0.4 * flash))
	canvas.draw_circle(at, half * 1.15, Color("17122b"))
	var rings := [[1.0, Color.WHITE], [0.8, shade], [0.45, Color.WHITE], [0.25, shade]] if is_clay else [[1.0, shade], [0.72, Color.WHITE], [0.46, shade], [0.2, Color.WHITE]]
	for ring: Array in rings:
		canvas.draw_circle(at, half * ring[0], (ring[1] as Color).lerp(Color.WHITE, flash))
	if is_clay:
		for crack: Array in [[-0.9, -0.35, 0.42], [2.1, 1.75, 0.5]]:
			var rim := at + Vector2.from_angle(crack[0]) * half
			var bend := at + Vector2.from_angle(crack[1]) * half * 0.72
			canvas.draw_polyline(PackedVector2Array([rim, bend, at + Vector2.from_angle(crack[0]) * half * crack[2]]), Color("17122b"), 1.2)


func _draw_pieces() -> void:
	if _since_broken > FALL_TIME:
		return
	var part := _since_broken / FALL_TIME
	draw_arc(_at, HALF + 34.0 * part, 0.0, TAU, 32, Color(1, 1, 1, 0.8 * (1.0 - part)), 2.5)
	for i in 10:
		var way := Vector2.from_angle(TAU * i / 10.0 + 0.3)
		var spot := _at + way * (HALF * 0.5 + (70.0 + i % 3 * 26.0) * part) + Vector2(0, 150.0 * part * part)
		var size := (6.0 + i % 3 * 2.0) * (1.0 - part * 0.6)
		var turn := part * (7.0 if i % 2 else -6.0) + i
		var corners := PackedVector2Array()
		for k in 3:
			corners.append(spot + Vector2.from_angle(turn + TAU * k / 3.0) * size)
		draw_colored_polygon(corners, Color(color() if i % 2 else Color.WHITE, 1.0 - part * part))
