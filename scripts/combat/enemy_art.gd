class_name EnemyArt
extends Node2D
## Draws every enemy that says how it looks. A second layer adds light to the neon parts, brighter on the beat.
## Visual only.

class Glow:
	extends Node2D
	var art: EnemyArt

	func _draw() -> void:
		art.draw_glow(self)

const FALL_TIME := 1.1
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
		var part: float = one.age / (BOSS_FALL_TIME if one.is_boss else FALL_TIME)
		var at: Vector2 = one.at
		if one.is_boss:
			at += Vector2(sin(_time * 60.0) * 3.0 * (1.0 - part), part * part * 26.0)
		else:
			at += Vector2(-one.side * 60.0 * one.age, -150.0 * one.age + 450.0 * one.age * one.age)
		_picture(self, one.look, at, one.side, Color(1 + 2.0 * part, 1 + 2.0 * part, 1 + 2.0 * part, 1.0 - part * part), false, 0.0 if one.is_boss else one.age * 5.0 * one.side)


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
	canvas.draw_texture_rect_region(art, Rect2(-foot * 0.5, cell * 0.5), Rect2(Vector2(cell.x * look.get("frame", 0), 0), cell), tint)
	canvas.draw_set_transform(Vector2.ZERO)


func _ice(enemy: Enemy) -> void:
	var thaw := clampf(1.0 - enemy.frozen / CombatEffects.THAW_SIGN, 0.0, 1.0)
	var box := Rect2(-enemy.perch.x * 0.5, -enemy.perch.y, enemy.perch.x, enemy.perch.y * 2.0)
	box.position += enemy.position + Vector2(sin(_time * 70.0) * 1.6 * thaw, 0)
	draw_rect(box, Color(0.5, 0.82, 1.0, 0.42))
	draw_rect(box, Color(0.9, 0.98, 1.0, 0.9), false, 1.5)
	draw_line(box.position + Vector2(6, 12), box.position + Vector2(14, 4), Color(1, 1, 1, 0.8), 2.0)
