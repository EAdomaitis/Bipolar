class_name ThornArt
extends Node2D
## Draws dry thorns as tangled vines. Redrawn only when some of them burn.

const DARK := Color("1d1018")
const VINE := Color("6b4032")
const LIGHT := Color("a8694a")
const SPIKE := Color("e0a878")

var thorns: Array[ThermalField.Thorn] = []


func _draw() -> void:
	for pass_index in 2:
		for thorn in thorns:
			if not thorn.is_gone:
				_draw_thorn(thorn, pass_index == 0)


## Outlines go down first, so neighbors join into one tangle.
func _draw_thorn(thorn: ThermalField.Thorn, is_outline: bool) -> void:
	var box := thorn.box
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(box.position)
	var heat := thorn.age / ThermalField.THORN_LIFE if thorn.is_lit else 0.0
	for i in 3:
		var from := box.position + Vector2(rng.randf_range(-3, 5), rng.randf()* box.size.y)
		var to := box.position + Vector2(box.size.x + rng.randf_range(-5, 3), rng.randf() * box.size.y)
		if i == 2:
			from = box.position + Vector2(rng.randf() * box.size.x, -3)
			to = box.position + Vector2(rng.randf() * box.size.x, box.size.y + 3)
		var bend := (from + to) * 0.5 + Vector2(rng.randf_range(-5, 5), rng.randf_range(-6, 6))
		var line := PackedVector2Array()
		for step in 7:
			var t := step / 6.0
			line.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
		var spike := line[3]
		var way := (line[4] - line[2]).normalized().orthogonal() * (6.5 if rng.randi() % 2 else -6.5)
		if is_outline:
			draw_polyline(line, DARK, 6.0)
			draw_line(spike, spike + way * 1.2, DARK, 3.5)
		else:
			draw_line(spike, spike + way, SPIKE.lerp(Color("ffcf60"), heat), 1.5)
			draw_polyline(line, VINE.lerp(Color("ff8a2a"), heat), 3.5)
			draw_polyline(line, LIGHT.lerp(Color("ffe08a"), heat), 1.0)
