class_name ImbalanceHalf
extends Enemy
## The fire half of the last boss. It does nothing by itself: Imbalance moves it, attacks through it, and takes over
## whatever harm it is done.

var is_joined := false
## While it is dragged to a new place, nothing hurts it.
var is_guarded := false
var owner_fell := false
var _clock := 0.0
## The drawing Imbalance wants: 0 rest, 1 wind-up, 2 strike, 3 beaten. The one before it hangs behind for a moment.
var _frame := 0
var _frame_was := 0
var _frame_at := -9.0
var _strain := 0.0


func _init() -> void:
	max_health = 1000.0
	box = Rect2(-28, -170, 56, 170)
	can_freeze = false
	is_boss = true
	touch = KelvinState.FIRE


func reset() -> void:
	super()
	is_joined = false
	is_guarded = false
	is_harmful = false
	owner_fell = false
	is_awake = false
	_frame = 0
	_frame_at = -9.0
	_strain = 0.0


## Called by Imbalance on every step. `strain` is how far it has wound up.
func show_pose(frame: int, strain: float) -> void:
	_strain = strain
	if frame != _frame:
		_frame_was = _frame
		_frame = frame
		_frame_at = _clock


func _is_out() -> bool:
	return not is_joined


func is_near(point: Vector2, reach: float) -> bool:
	return not is_joined and super(point, reach)


func meets(area: Rect2, share := 1.0) -> bool:
	return not is_joined and super(area, share)


func takes(element: StringName, _kind: int) -> float:
	return float(element == KelvinState.ICE and not is_guarded)


func update(step: float, player: Player, _combat: CombatField) -> void:
	_clock += step
	side = 1 if player.global_position.x > position.x else -1


func pictures() -> Array[StringName]:
	return [&"fire_half"]


func look() -> Dictionary:
	if is_joined:
		return {}
	if is_gone:
		return {"sheet": &"fire_half", "frame": 3}
	var age := maxf(_clock - _frame_at, 0.0)
	var spring := exp(-9.0 * age) * cos(age * 26.0) * (0.11 if _frame == 2 else 0.05)
	var breath := sin(_clock * 2.3)
	return {"sheet": &"fire_half", "frame": _frame, "at": Vector2(sin(_clock * 58.0) * 1.6 * _strain, 0),
			"size": Vector2(1.0 + spring * 0.7 - 0.006 * breath, 1.0 - spring + 0.012 * breath - 0.03 * _strain)}


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake or is_joined:
		return
	FlowBlast.light(canvas, position + Vector2(0, -100), 112.0 + 26.0 * _strain, Color(1.0, 0.4, 0.08, 0.34))
	var age := _clock - _frame_at
	if age >= 0.0 and age < 0.16 and canvas is EnemyArt:
		(canvas as EnemyArt)._picture(canvas, {"sheet": &"fire_half", "frame": _frame_was}, position, side, Color(1.8, 0.9, 0.5, 0.55 * (1.0 - age / 0.16)), false)


## Where his mane and his striking fist are, when he looks right.
const MANE := Vector2(-34, -192)
const FIST: Array[Vector2] = [Vector2(-40, -80), Vector2(-101, -131), Vector2(146, -144), Vector2(0, -20)]


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake or is_joined:
		return
	# His mane burns for real, and embers rise off his shoulders.
	for i in 12:
		var part := fposmod(_clock * 1.7 + i * 0.381, 1.0)
		var root := MANE + Vector2(sin(i * 2.4) * 30.0 - 26.0 * part, 8.0 * sin(i * 3.1) - 30.0 * part)
		SteamVent.puff(canvas, i + int(_clock * 13.0), position + Vector2(side * root.x, root.y), 11.0 * (1.0 - 0.6 * part), i + part, Color(1.0, lerpf(0.85, 0.25, part), 0.12, 0.75 * (1.0 - part)))
	for i in 14:
		var part := fposmod(_clock * 0.8 + i * 0.381, 1.0)
		var spot := position + Vector2(sin(i * 2.7) * 62.0 + sin(_clock * 3.0 + i) * 6.0, -20.0 - 190.0 * part)
		canvas.draw_rect(Rect2(spot, Vector2.ONE * (2.8 - 1.8 * part)), Color(1.0, lerpf(0.9, 0.3, part), 0.2, sin(PI * part)))
	var fist := position + Vector2(side * FIST[_frame].x, FIST[_frame].y)
	if _strain > 0.0:
		FlowBlast.light(canvas, fist, 22.0 + 34.0 * _strain, Color(1.0, 0.6, 0.15, 0.9 * _strain))
		for i in 14:
			var part := fposmod(_clock * 1.9 + i * 0.381, 1.0)
			var way := Vector2.from_angle(i * 2.4 + part * 1.3)
			var far := 70.0 * (1.0 - part * part)
			canvas.draw_line(fist + way * far, fist + way * (far + 5.0 + 8.0 * part), Color(1.0, lerpf(0.5, 0.95, part), lerpf(0.1, 0.6, part), part * minf(_strain * 3.0, 1.0)), 0.8 + part)
	if _frame == 2:
		var part := clampf((_clock - _frame_at) / 0.32, 0.0, 1.0)
		FlowBlast.light(canvas, fist, 70.0 * (1.0 - part) + 18.0, Color(1.0, 0.6, 0.2, 1.0 - 0.6 * part))
		canvas.draw_arc(fist, 10.0 + 44.0 * sqrt(part), 0.0, TAU, 40, Color(1.0, 0.88, 0.55, 1.0 - part), 4.0 * (1.0 - part) + 0.4)
		for i in 10:
			var way := Vector2(side, 0).rotated((i - 4.5) * 0.22)
			var spot := fist + way * (12.0 + 58.0 * part)
			SteamVent.puff(canvas, i + int(_clock * 14.0), spot, 17.0 * (1.0 - 0.6 * part), i * 1.7, Color(1.0, lerpf(0.85, 0.25, part), 0.12, 0.85 * (1.0 - part)))
		for i in 6:
			# The air tears along his arm.
			var y := fist.y - 14.0 + 6.0 * i
			canvas.draw_line(Vector2(fist.x - side * 20.0, y), Vector2(fist.x - side * (54.0 + 50.0 * (1.0 - part)), y), Color(1.0, 0.8, 0.5, 0.8 * (1.0 - part)), 1.8)
