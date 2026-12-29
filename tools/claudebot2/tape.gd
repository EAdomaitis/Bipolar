class_name Tape
extends PlayerControls
## The exact buttons held on every step of a run. The same tape always makes the same run.

const L := 1
const R := 2
const U := 4
const D := 8
const JUMP := 16
const DASH := 32
const REBOUND := 64
const ATTACK := 128
const TURBO := 256

var keys := PackedInt32Array()
## The step that comes next. Below 0 he is still waiting to start.
var at := -1
## Asked for keys instead of `keys` when set, and what it answers is kept there.
var source: PlayerControls


func poll() -> void:
	if at < 0:
		_hold(0, 0)
		return
	if source != null:
		source.poll()
		if at >= keys.size():
			keys.resize(at + 1)
		keys[at] = _read(source)
	var now := keys[at] if at < keys.size() else 0
	_hold(now, keys[at - 1] if at > 0 and at - 1 < keys.size() else 0)
	at += 1


func _hold(now: int, before: int) -> void:
	var fresh := now & ~before
	move = float(now & R != 0) - float(now & L != 0)
	up = now & U != 0
	down = now & D != 0
	jump_held = now & JUMP != 0
	jump_pressed = fresh & JUMP != 0
	dash_held = now & DASH != 0
	dash_pressed = fresh & DASH != 0
	rebound_held = now & REBOUND != 0
	rebound_pressed = fresh & REBOUND != 0
	attack_held = now & ATTACK != 0
	attack_pressed = fresh & ATTACK != 0
	turbo_held = now & TURBO != 0


static func _read(from: PlayerControls) -> int:
	return (R if from.move > 0.0 else L if from.move < 0.0 else 0) | U * int(from.up) | D * int(from.down) | JUMP * int(from.jump_held) \
			| DASH * int(from.dash_held) | REBOUND * int(from.rebound_held) | ATTACK * int(from.attack_held) | TURBO * int(from.turbo_held)


## Short text: "35x12,3x4" is keys 35 for 12 steps, then 3 for 4.
static func pack(from: PackedInt32Array) -> String:
	var out: PackedStringArray = []
	var i := 0
	while i < from.size():
		var j := i
		while j < from.size() and from[j] == from[i]:
			j += 1
		out.append("%dx%d" % [from[i], j - i])
		i = j
	return ",".join(out)


static func unpack(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for part in text.split(",", false):
		var two := part.split("x")
		for i in int(two[1]):
			out.append(int(two[0]))
	return out
