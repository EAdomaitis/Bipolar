class_name Fragments
extends Node2D
## Painted pieces of something that broke. They tumble, bounce on the ground, and fade out. Visual only.

const PULL := 1000.0

var _bits: Array[Dictionary] = []


## `from` is the piece's place in `sheet`. `mirror` is -1 for someone who faces left.
func throw(sheet: Texture2D, from: Rect2, at: Vector2, velocity: Vector2, spin: float, size: float, mirror: float, ground: float, life: float, light := Color.TRANSPARENT) -> void:
	_bits.append({"sheet": sheet, "from": from, "at": at, "velocity": velocity, "turn": 0.0, "spin": spin, "size": size,
			"mirror": mirror, "ground": ground, "age": 0.0, "life": life, "light": light})


## What is still flying goes quickly.
func hurry() -> void:
	for bit in _bits:
		bit.life = minf(bit.life, bit.age + 0.35)


func is_empty() -> bool:
	return _bits.is_empty()


func _process(delta: float) -> void:
	if _bits.is_empty():
		return
	for bit in _bits:
		bit.age += delta
		bit.velocity.y += PULL * delta
		bit.at += bit.velocity * delta
		bit.turn += bit.spin * delta
		var foot: float = bit.ground - bit.from.size.y * bit.size * 0.16
		if bit.at.y > foot and bit.velocity.y > 0.0:
			bit.at.y = foot
			bit.velocity *= Vector2(0.6, -0.36)
			bit.spin *= 0.45
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


func _draw() -> void:
	for bit in _bits:
		var fade := minf((bit.life - bit.age) / 0.3, 1.0)
		if bit.light.a > 0.0:
			FlowBlast.light(self, bit.at, bit.from.size.x * bit.size * 0.55, Color(bit.light, bit.light.a * fade * maxf(1.0 - bit.age * 1.6, 0.0)))
		draw_set_transform(bit.at, bit.turn, Vector2(bit.mirror, 1) * bit.size * (0.6 + 0.4 * fade))
		# It flashes as it turns to the light.
		var glint := pow(maxf(sin(bit.turn * 1.7 + bit.spin), 0.0), 12.0) * 0.8
		var hot := 1.0 + glint + 1.5 * maxf(1.0 - bit.age / 0.12, 0.0)
		draw_texture_rect_region(bit.sheet, Rect2(-bit.from.size * 0.5, bit.from.size), bit.from, Color(hot, hot, hot, fade))
	draw_set_transform(Vector2.ZERO)
