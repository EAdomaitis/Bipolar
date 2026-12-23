class_name WakeField
extends Node
## Living things sleep until Kelvin passes. He wakes what he runs by, it glows and sways, and the
## glow is handed on to its neighbors before it slowly fades. Visual only.

signal woke(index: int)

const REACH := Vector2(30, 58)
const NEIGHBOR := 150.0
const SPREAD_SPEED := 210.0
## How much of the glow a neighbor gets.
const SHARE := 0.5
const RISE := 0.22
const STAY := 0.7
const FADE := 1.9
const STEP := 14.0
const TRAIL_LIFE := 2.6
## The wind he makes: how hard it pushes, and how the stems spring back.
const PUSH := 0.018
const STIFF := 46.0
const DAMP := 5.0

var points: Array[Vector2] = []
## For each point: 0 asleep to 1 fully awake, and how far it leans.
var glow := PackedFloat32Array()
var lean := PackedFloat32Array()
## Light left on the ground behind him: {"at", "age", "color"}.
var trail: Array[Dictionary] = []
var _push := PackedFloat32Array()
var _stay := PackedFloat32Array()
var _goal := PackedFloat32Array()
var _near := PackedByteArray()
var _waiting: Array[Dictionary] = []
var _player: Player


func setup(places: Array[Vector2], player: Player) -> void:
	points = places
	_player = player
	glow.resize(points.size())
	lean.resize(points.size())
	_push.resize(points.size())
	_stay.resize(points.size())
	_goal.resize(points.size())
	_near.resize(points.size())


func _process(delta: float) -> void:
	if _player != null and not _player.is_out:
		pass_by(_player.global_position, _player.velocity)
		if _player.is_on_floor():
			_leave_light()
	advance(delta)


## Kelvin is at `feet`, moving at `velocity`.
func pass_by(feet: Vector2, velocity: Vector2) -> void:
	for i in points.size():
		var off := points[i] - feet
		var is_near := absf(off.x) < REACH.x + absf(velocity.x) * 0.02 and off.y < 24.0 and off.y > -REACH.y - 24.0
		if is_near and _near[i] == 0:
			_push[i] += clampf(velocity.x, -500.0, 500.0) * PUSH
			_wake(i, 1.0)
			woke.emit(i)
			for j in points.size():
				var gap := points[j].distance_to(points[i])
				if j != i and gap < NEIGHBOR:
					_waiting.append({"index": j, "wait": gap / SPREAD_SPEED, "power": SHARE * (1.0 - gap / NEIGHBOR * 0.6)})
		elif is_near:
			_stay[i] = STAY
		_near[i] = int(is_near)


func _wake(i: int, power: float) -> void:
	_goal[i] = maxf(_goal[i], power)
	_stay[i] = STAY


func _leave_light() -> void:
	var feet := _player.global_position
	if trail.is_empty() or trail[-1].at.distance_to(feet) > STEP:
		trail.append({"at": feet, "age": 0.0, "color": KelvinState.COLORS[_player.temperature.state()]})


func advance(delta: float) -> void:
	for note in _waiting:
		note.wait -= delta
		if note.wait <= 0.0:
			_wake(note.index, note.power)
	_waiting = _waiting.filter(func(n: Dictionary) -> bool: return n.wait > 0.0)
	for i in points.size():
		_stay[i] -= delta
		if _stay[i] <= 0.0:
			_goal[i] *= exp(-delta / FADE)
		glow[i] = lerpf(glow[i], _goal[i], 1.0 - exp(-delta / RISE))
		_push[i] += (-lean[i] * STIFF - _push[i] * DAMP) * delta
		lean[i] += _push[i] * delta
	for spot in trail:
		spot.age += delta
	trail = trail.filter(func(s: Dictionary) -> bool: return s.age < TRAIL_LIFE)
