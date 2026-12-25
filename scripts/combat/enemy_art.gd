class_name EnemyArt
extends Node2D
## Draws every enemy that says how it looks. A second layer adds light to the neon parts, brighter on the beat.
## Visual only.

class Glow:
	extends Node2D
	var art: EnemyArt

	func _draw() -> void:
		art.draw_glow(self)

const FALL_TIME := 0.85
## When a beaten enemy bursts, and into how many pieces.
const BREAK_AT := 0.07
const PIECES := Vector2i(5, 5)
const BOSS_FALL_TIME := 2.6

var _field: CombatField
var _glow := Glow.new()
var _time := 0.0
var _fallen: Array[Dictionary] = []


func setup(field: CombatField) -> void:
	_field = field
	_glow.art = self
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = light
	add_child(_glow)
	field.killed.connect(func(enemy: Enemy) -> void:
		var look := enemy.look()
		if not look.is_empty():
			_fallen.append({"look": look, "at": enemy.position, "side": enemy.side, "age": 0.0, "is_boss": enemy.is_boss}))
	field.player.respawned.connect(func() -> void: _fallen.clear())


func _process(delta: float) -> void:
	_time += delta * (ReboundField.AIM_SPEED if _field.player.is_aiming_rebound else 1.0)
	for one in _fallen:
		one.age += delta
	_fallen = _fallen.filter(func(f: Dictionary) -> bool: return f.age < (BOSS_FALL_TIME if f.is_boss else FALL_TIME))
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	for enemy in _field.enemies:
		if not enemy.is_gone:
			enemy.draw_smoothly(_draw_enemy.bind(enemy))
	for one in _fallen:
		if not one.is_boss:
			_draw_broken(one)
			continue
		var part: float = one.age / BOSS_FALL_TIME
		var at: Vector2 = one.at + Vector2(sin(_time * 60.0) * 3.0 * (1.0 - part), part * part * 26.0)
		_picture(self, one.look, at, one.side, Color(1 + 2.0 * part, 1 + 2.0 * part, 1 + 2.0 * part, 1.0 - part * part), false)
		_draw_passing(one, part)


## A beaten boss comes apart into light: beams split it, motes stream up, and a last ring leaves with it.
func _draw_passing(one: Dictionary, part: float) -> void:
	var sheet: Dictionary = EnemySheets.ALL[one.look.sheet]
	var cell: Vector2 = sheet.cell * 0.5
	var middle: Vector2 = one.at + Vector2(0, cell.y * 0.5 - sheet.foot.y * 0.5 + cell.y * 0.12)
	FlowBlast.light(self, middle, cell.x * (0.25 + 0.35 * part), Color(0.85, 0.75, 1.0, 0.65 * sin(PI * part)))
	for i in 7:
		var grown := clampf(part * 9.0 - i, 0.0, 1.0)
		if grown <= 0.0:
			continue
		var way := Vector2.from_angle(-PI * (0.08 + 0.84 * fposmod(i * 0.381, 1.0)) + sin(_time * 0.8 + i) * 0.08)
		var out := way.orthogonal() * (5.0 + 7.0 * part)
		var far := cell.x * 0.75 * grown
		var bright := Color(1.0, 0.95, 1.0, 0.6 * (1.0 - part))
		draw_polygon(PackedVector2Array([middle, middle + way * far + out, middle + way * far - out]), PackedColorArray([bright, Color(bright, 0.0), Color(bright, 0.0)]))
	for i in 46:
		var born := 0.75 * fposmod(i * 0.618, 1.0)
		var age := (part - born) / 0.35
		if age <= 0.0 or age >= 1.0:
			continue
		var root := middle + Vector2((fposmod(i * 0.381, 1.0) - 0.5) * cell.x * 0.8, (fposmod(i * 0.271, 1.0) - 0.35) * cell.y * 0.6)
		var spot := root + Vector2(sin(age * 5.0 + i) * 9.0, -95.0 * age * age - 12.0 * age)
		var color := Color("ff9df0") if i % 3 == 0 else Color("9ff4ff") if i % 3 == 1 else Color.WHITE
		FlowBlast.light(self, spot, 7.0 * (1.0 - age), Color(color, 0.8))
		draw_rect(Rect2(spot - Vector2.ONE * 1.5 * (1.0 - age), Vector2.ONE * 3.0 * (1.0 - age)), Color(color.lerp(Color.WHITE, 0.4), 1.0 - age))
	if part > 0.8:
		var last := (part - 0.8) / 0.2
		draw_arc(middle, cell.x * 0.7 * sqrt(last), 0.0, TAU, 60, Color(1, 1, 1, 1.0 - last), 4.0 * (1.0 - last) + 0.5)


func _draw_enemy(enemy: Enemy) -> void:
	enemy.draw_under(self, _time)
	var look := enemy.look()
	if not look.is_empty():
		var tint: Color = look.get("tint", Color.WHITE)
		if enemy.frozen > 0.0:
			tint = Color(0.55, 0.85, 1.35)
		_picture(self, look, enemy.position, enemy.side, tint.lerp(Color(4, 4, 4), enemy.flash * (0.35 if enemy.is_boss else 1.0)), false)
		if enemy.frozen > 0.0:
			_ice(enemy)
	enemy.draw_over(self, _time)


func draw_glow(canvas: CanvasItem) -> void:
	for enemy in _field.enemies:
		if enemy.is_gone or not enemy.is_awake and enemy.is_boss:
			continue
		var look := enemy.look()
		if look.is_empty() or enemy.frozen > 0.0:
			continue
		var light: float = _field.room.music.flow.light_at(enemy.position.x) if _field.room != null else 0.4
		# A warning always outshines the music.
		var strength := clampf((light - 0.3) * 1.25, 0.05, 0.8)
		if enemy.warning > 0.0:
			strength = 1.0 + 0.2 * sin(_time * 40.0)
		_picture(canvas, look, Smooth.between(enemy.was_at, enemy.position), enemy.side, Color(1, 1, 1, strength), true)


func _picture(canvas: CanvasItem, look: Dictionary, at: Vector2, side: int, tint: Color, is_glow: bool, extra_turn := 0.0) -> void:
	var sheet: Dictionary = EnemySheets.ALL[look.sheet]
	var art: Texture2D = sheet.glow if is_glow else sheet.art
	var cell: Vector2 = sheet.cell
	var foot: Vector2 = sheet.foot
	var size: Vector2 = look.get("size", Vector2.ONE)
	# The pictures face left unless the sheet says otherwise.
	var flip := side * int(sheet.faces) if look.get("flips", true) else 1
	canvas.draw_set_transform(at + look.get("at", Vector2.ZERO), look.get("turn", 0.0) + extra_turn, Vector2(flip, 1) * size)
	# How deep it stands in the floor, which hides that much of it.
	var sunk: float = look.get("sunk", 0.0)
	var seen := Vector2(cell.x, maxf(cell.y - sunk * 2.0, 1.0))
	canvas.draw_texture_rect_region(art, Rect2(-foot * 0.5 + Vector2(0, sunk), seen * 0.5), Rect2(Vector2(cell.x * look.get("frame", 0), 0), seen), tint)
	canvas.draw_set_transform(Vector2.ZERO)


## Crystal ice shut around an enemy. Its top is flat and bright, because he can stand on it. It grows shut, light
## slides over it, and before it lets go it shakes, cracks and drips.
func _ice(enemy: Enemy) -> void:
	var thaw := clampf(1.0 - enemy.frozen / CombatEffects.THAW_SIGN, 0.0, 1.0)
	var age := CombatField.FREEZE_TIME - enemy.frozen
	var shut := 1.0 - pow(1.0 - clampf(age / 0.22, 0.0, 1.0), 3.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = int(enemy.home.x) + 5
	var half := Vector2(enemy.perch.x * 0.5, enemy.perch.y)
	var at := enemy.position + Vector2(sin(_time * 70.0) * 1.6 * thaw, 0)
	FlowBlast.light(self, at, half.length() * 1.9, Color(0.45, 0.80, 1.0, 0.35 * shut))
	# Crystals leaning out from behind and below.
	for k in 9:
		var part := k / 8.0 * 2.0 - 1.0
		var root := at + Vector2(part * half.x * 0.86, half.y)
		var way := Vector2(part * 0.75 + dice.randf_range(-0.12, 0.12), -1.0).normalized()
		var long := half.y * dice.randf_range(0.65, 1.25) * (0.7 + 0.5 * absf(part)) * shut
		_crystal(root, way, long, dice.randf_range(4.0, 7.0), 0.75)
	# The block: straight on top, ragged down its sides.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 5:
		var y := lerpf(-half.y, half.y, k / 4.0)
		left.append(at + Vector2(-half.x - (dice.randf_range(-5.0, 4.0) if k > 0 else 0.0), y))
		right.append(at + Vector2(half.x + (dice.randf_range(-5.0, 4.0) if k > 0 else 0.0), y))
	for k in 5:
		left[k] = Vector2(lerpf(at.x, left[k].x, shut), lerpf(at.y + half.y, left[k].y, shut))
		right[k] = Vector2(lerpf(at.x, right[k].x, shut), lerpf(at.y + half.y, right[k].y, shut))
	if shut > 0.1:
		var heart := at + Vector2(dice.randf_range(-0.2, 0.2) * half.x, dice.randf_range(-0.1, 0.3) * half.y)
		var rim := right.duplicate()
		for k in 5:
			rim.append(left[4 - k])
		# Facets meet inside it, and each one catches the light in its own time.
		for k in rim.size():
			var a := rim[k]
			var b := rim[(k + 1) % rim.size()]
			var lit := 0.5 + 0.5 * sin(_time * 1.7 + k * 1.3)
			var color := Color(0.36, 0.70, 0.96, 0.34).lerp(Color(0.86, 0.97, 1.0, 0.58), lit * 0.5 + (0.35 if (a.y + b.y) * 0.5 < at.y else 0.0))
			draw_polygon(PackedVector2Array([a, b, heart]), PackedColorArray([color, color, Color(color, 0.16)]))
			draw_line(a, heart.lerp(a, 0.35), Color(1, 1, 1, 0.35), 1.0)
		for side: PackedVector2Array in [left, right]:
			draw_polyline(side, Color("2f6fae"), 2.0)
			draw_polyline(Transform2D(0.0, Vector2(1.0 if side == left else -1.0, 0)) * side, Color(1, 1, 1, 0.6), 1.0)
		# Snow on top, then points of ice hanging off its edges.
		draw_line(left[0], right[0], Color.WHITE, 3.0)
		for k in 7:
			var x := lerpf(left[0].x + 3.0, right[0].x - 3.0, k / 6.0)
			_crystal(Vector2(x, left[0].y), Vector2(0, 1), dice.randf_range(4.0, 11.0) * shut, 2.4, 0.95)
		# A band of light slides over it.
		var sweep := fposmod(_time * 0.55 + enemy.home.x * 0.01, 1.6)
		if sweep < 1.0:
			var x := lerpf(left[0].x, right[0].x - 12.0, sweep)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 5.0, left[0].y + 2.0), Vector2(x + 12.0, left[0].y + 2.0), Vector2(x + 6.0, at.y + half.y - 2.0), Vector2(x, at.y + half.y - 2.0)]), Color(1, 1, 1, 0.45 * sin(PI * sweep)))
	# Big crystals up its sides and small ones between, so it is a cluster and not a box.
	for side: float in [-1.0, 1.0]:
		for one: Array in [[0.98, 0.42, 1.55, 9.0], [0.80, 0.16, 1.15, 8.0], [1.08, 0.75, 0.9, 7.0], [0.56, -0.05, 0.7, 6.0]]:
			var long: float = half.y * one[2] * dice.randf_range(0.85, 1.12) * shut
			_crystal(at + Vector2(side * half.x * one[0], half.y + 1.0), Vector2(side * one[1], -1.0).normalized(), long, one[3], 1.0)
	for k in 5:
		_crystal(at + Vector2(lerpf(-half.x, half.x, k / 4.0) * 0.6, half.y + 1.0), Vector2((k - 2) * 0.25, -1.0).normalized(), dice.randf_range(5.0, 13.0) * shut, 5.0, 1.0)
	# Cold air creeps out along the ground.
	for k in 4:
		var part := fposmod(_time * 0.4 + k * 0.25, 1.0)
		FlowBlast.light(self, at + Vector2((-1.0 if k % 2 == 0 else 1.0) * half.x * (0.5 + part), half.y - 2.0), 9.0 + 8.0 * part, Color(0.85, 0.97, 1.0, 0.35 * sin(PI * part)))
	if age < 0.16:
		FlowBlast.light(self, at, half.length() * 1.5, Color(1, 1, 1, 1.0 - age / 0.16))
	if thaw > 0.0:
		# Everything splits from one point, thickest where it began.
		var weak := at + Vector2(dice.randf_range(-0.35, 0.35) * half.x, -half.y * 0.25)
		for k in 6:
			var way := Vector2.from_angle(TAU * (k + dice.randf_range(-0.3, 0.3)) / 6.0)
			var spot := weak
			var reach := half.length() * dice.randf_range(0.5, 0.95) * minf(thaw * 1.6, 1.0)
			for n in 5:
				var next := spot + (way.rotated(dice.randf_range(-0.7, 0.7)) * reach / 5.0)
				next = next.clamp(at - half + Vector2(2, 2), at + half - Vector2(2, 2))
				var thick := 1.0 - n * 0.17
				draw_line(spot, next, Color(0.16, 0.36, 0.66, 0.9), (0.8 + 1.6 * thaw) * thick)
				draw_line(spot + Vector2(0.7, 0.5), next + Vector2(0.7, 0.5), Color(1, 1, 1, 0.55 + 0.4 * sin(_time * 45.0)), 0.8 * thick)
				spot = next
		for k in 4:
			var part := fposmod(_time * 1.5 + k * 0.29, 1.0)
			var spot := at + Vector2(sin(k * 2.7) * half.x, lerpf(-half.y, half.y, part * part))
			draw_line(spot - Vector2(0, 4), spot, Color(0.9, 1.0, 1.0, thaw), 1.6)


## One long crystal, its two faces lit differently.
func _crystal(root: Vector2, way: Vector2, long: float, wide: float, strength: float) -> void:
	if long < 1.0:
		return
	var out := way.orthogonal() * wide * 0.5
	var tip := root + way * long
	var neck := root + way * long * 0.55
	draw_colored_polygon(PackedVector2Array([root - out, neck - out, tip, root]), Color(0.90, 0.98, 1.0, 0.92 * strength))
	draw_colored_polygon(PackedVector2Array([root, tip, neck + out, root + out]), Color(0.40, 0.72, 0.95, 0.88 * strength))


## A beaten enemy cracks with light for a moment, then flies apart in pieces of its own picture.
func _draw_broken(one: Dictionary) -> void:
	var age: float = one.age
	if age < BREAK_AT:
		var swell := age / BREAK_AT
		FlowBlast.light(self, one.at, 34.0 + 34.0 * swell, Color(1, 0.75, 1, 0.8 * swell))
		_picture(self, one.look, one.at + Vector2(sin(age * 190.0) * 2.0, 0), one.side, Color.WHITE.lerp(Color(5, 5, 5), swell), false)
		return
	age -= BREAK_AT
	var part := age / (FALL_TIME - BREAK_AT)
	var look: Dictionary = one.look
	var sheet: Dictionary = EnemySheets.ALL[look.sheet]
	var cell: Vector2 = sheet.cell
	var tile := cell / Vector2(PIECES)
	var flip: int = one.side * int(sheet.faces) if look.get("flips", true) else 1
	var size: Vector2 = look.get("size", Vector2.ONE)
	var dice := RandomNumberGenerator.new()
	dice.seed = int(one.at.x * 7.0 + one.at.y)
	var tint := Color(5, 5, 5).lerp(Color.WHITE, minf(part * 5.0, 1.0))
	tint.a = 1.0 - pow(part, 3.0)
	for y in PIECES.y:
		for x in PIECES.x:
			var from := Vector2(x, y) * tile
			var middle: Vector2 = (from + tile * 0.5 - sheet.foot) * 0.5 * size * Vector2(flip, 1)
			var push: Vector2 = (middle - Vector2(0, (cell.y * 0.5 - sheet.foot.y) * 0.5)) * dice.randf_range(4.0, 9.0) + Vector2(-one.side * 50.0, dice.randf_range(-190.0, -60.0))
			var spin := dice.randf_range(-11.0, 11.0)
			var slow := (1.0 - exp(-2.2 * age)) / 2.2
			var spot: Vector2 = one.at + look.get("at", Vector2.ZERO) + middle + push * slow + Vector2(0, 330.0 * age * age)
			draw_set_transform(spot, look.get("turn", 0.0) + spin * age, Vector2(flip, 1) * size * (1.0 - 0.35 * part))
			draw_texture_rect_region(sheet.art, Rect2(-tile * 0.25, tile * 0.5), Rect2(Vector2(cell.x * look.get("frame", 0), 0) + from, tile), tint)
	draw_set_transform(Vector2.ZERO)
