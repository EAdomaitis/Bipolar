class_name GateArt
extends RefCounted
## How doors and what opens them look. Yellow belongs to switches, red to enemies.
## A door carries one slot for each thing that still keeps it shut. Visual only.

const DARK := Color("17122b")
const METAL := Color("4d4769")
const METAL_LIGHT := Color("a39bc9")
const YELLOW := Color("ffd27a")
const RED := Color("ff5fae")

## The part of each enemy picture that is not empty: picture to {"art", "part"}.
static var _pictures := {}


## The crystal of a switch, and the slot it fills on its door. `lit` runs from 0, dark, to 1.
static func gem(canvas: CanvasItem, at: Vector2, size: float, shade: Color, lit: float) -> void:
	var tip := Vector2(0, size)
	var out := Vector2(size * 0.68, size * 0.28)
	var shape := PackedVector2Array([at - tip, at + Vector2(out.x, -out.y), at + Vector2(out.x, out.y), at + tip, at + Vector2(-out.x, out.y), at - out])
	var body := DARK.lerp(shade, 0.28 + 0.72 * lit)
	canvas.draw_colored_polygon(shape, body)
	canvas.draw_colored_polygon(PackedVector2Array([at - tip, at - out, at + Vector2(-out.x, out.y), at + tip, at + Vector2(-size * 0.1, 0)]), body.lerp(Color.WHITE, 0.12 + 0.5 * lit))
	canvas.draw_colored_polygon(PackedVector2Array([at - tip, at - out, at + Vector2(-size * 0.1, -out.y * 0.4), at + Vector2(out.x, -out.y)]), body.lerp(Color.WHITE, 0.25 + 0.65 * lit))
	shape.append(shape[0])
	canvas.draw_polyline(shape, shade.lerp(Color.WHITE, 0.6 * lit), maxf(size * 0.12, 1.0))


## A small picture of an enemy that fits in a square of `size`.
static func portrait(canvas: CanvasItem, enemy: Enemy, at: Vector2, size: float, tint: Color) -> void:
	var picture := _picture_of(enemy)
	if picture.is_empty():
		canvas.draw_circle(at, size * 0.3, tint * RED)
		return
	var part: Rect2 = picture.part
	var scale := size / maxf(part.size.x, part.size.y)
	canvas.draw_texture_rect_region(picture.art, Rect2(at - part.size * scale * 0.5, part.size * scale), part, tint)


static func _picture_of(enemy: Enemy) -> Dictionary:
	var name: StringName = &"warden" if enemy is Warden else &"drone"
	var art: Texture2D = CombatEffects.WARDEN if enemy is Warden else CombatEffects.DRONE
	var cell := Vector2(CombatEffects.WARDEN_CELL if enemy is Warden else CombatEffects.DRONE_CELL)
	var look := enemy.look()
	if not look.is_empty():
		name = look.sheet
		art = EnemySheets.ALL[name].art
		cell = EnemySheets.ALL[name].cell
	if not _pictures.has(name):
		var whole := art.get_image()
		var part := Rect2(Vector2.ZERO, cell)
		if whole != null and not whole.is_empty():
			if whole.is_compressed():
				whole.decompress()
			part = Rect2(whole.get_region(Rect2i(Vector2i.ZERO, Vector2i(cell))).get_used_rect())
		_pictures[name] = {"art": art, "part": part} if part.has_area() else {}
	return _pictures[name]


## The door itself: metal ends that stay, and bars of light that pull back into them. `shut` runs from 0 to 1.
static func door(canvas: CanvasItem, box: Rect2, shade: Color, shut: float, time: float) -> void:
	var is_tall := box.size.y >= box.size.x
	var long := maxf(box.size.x, box.size.y)
	var wide := minf(box.size.x, box.size.y)
	# Drawn standing up, then laid down for a door in the floor.
	canvas.draw_set_transform(box.get_center(), 0.0 if is_tall else PI * 0.5)
	var half := long * 0.5
	var reach := half * shut
	if shut > 0.0:
		for side: int in [-1, 1]:
			# Each half slides back toward its own end.
			var top := side * half
			var end := side * (half - reach)
			canvas.draw_rect(Rect2(-wide * 0.5, minf(top, end), wide, absf(top - end)), Color(DARK, 0.86))
			canvas.draw_rect(Rect2(-wide * 0.5 - 4.0, minf(top, end), wide + 8.0, absf(top - end)), Color(shade, 0.07 + 0.03 * sin(time * 4.0)))
			for x: float in [-wide * 0.5, 0.0, wide * 0.5]:
				var beam := 1.0 if x != 0.0 else 0.55 + 0.35 * sin(time * 7.0)
				canvas.draw_line(Vector2(x, top), Vector2(x, end), Color(shade, 0.35 * beam), 5.0)
				canvas.draw_line(Vector2(x, top), Vector2(x, end), Color(shade.lerp(Color.WHITE, 0.45), beam), 1.6)
			# Pulses of light run toward the middle.
			for i in 3:
				var far := fposmod(time * 0.55 + i / 3.0, 1.0)
				if absf(top - end) > 12.0:
					canvas.draw_circle(Vector2(0, lerpf(top, end, far)), 2.2, Color(1, 1, 1, sin(far * PI) * 0.9))
	for side: int in [-1, 1]:
		var cap := Rect2(-wide * 0.5 - 5.0, side * half - (10.0 if side > 0 else 0.0), wide + 10.0, 10.0)
		canvas.draw_rect(cap.grow(1.5), DARK)
		canvas.draw_rect(cap, METAL)
		canvas.draw_rect(Rect2(cap.position, Vector2(cap.size.x, 2.0)), METAL_LIGHT)
		canvas.draw_circle(cap.get_center() + Vector2(0, 0.5), 2.6, shade.lerp(Color.WHITE, 0.3) if shut > 0.0 else Color(shade, 0.35))
	canvas.draw_set_transform(Vector2.ZERO)


## The metal plate around the slots at `spots`.
static func plate(canvas: CanvasItem, spots: Array[Vector2], radius: float, shade: Color, fade: float) -> void:
	var frame := Rect2(spots[0], Vector2.ZERO).expand(spots[-1]).grow(radius + 3.0)
	canvas.draw_rect(frame.grow(2.0), Color(DARK, fade))
	canvas.draw_rect(frame, Color(METAL, fade))
	canvas.draw_rect(Rect2(frame.position, Vector2(frame.size.x, 1.5)), Color(METAL_LIGHT, fade))
	canvas.draw_rect(frame, Color(shade, 0.8 * fade), false, 1.0)
	for spot in spots:
		canvas.draw_circle(spot, radius, Color(DARK, fade))
