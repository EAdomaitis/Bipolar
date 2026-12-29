class_name HitboxView
extends Node2D
## Shows what the rules really use, over the art: Settings, "Show hitboxes". It only looks, and changes nothing.
## White is Kelvin, red hurts, gold can be rebounded off, green is his own attacks, and pale lines are ground and walls.

const HIM := Color(1, 1, 1, 0.95)
const HARM := Color(1.0, 0.25, 0.3, 0.95)
const GRAB := Color(1.0, 0.82, 0.25, 0.95)
const MINE := Color(0.35, 1.0, 0.6, 0.95)
const STONE := Color(0.75, 0.85, 1.0, 0.55)
const WET := Color(0.35, 0.7, 1.0, 0.6)
const SOFT := 0.16

var _room: MovementRoom


func setup(room: MovementRoom) -> void:
	_room = room
	z_index = 60


func _process(_delta: float) -> void:
	visible = Options.switches.show_hitboxes
	if visible:
		queue_redraw()


func _box(area: Rect2, color: Color) -> void:
	draw_rect(area, Color(color, color.a * SOFT))
	draw_rect(area, color, false, 1.0)


func _round(at: Vector2, size: float, color: Color) -> void:
	draw_circle(at, size, Color(color, color.a * SOFT))
	draw_arc(at, size, 0, TAU, 32, color, 1.0)


func _draw() -> void:
	var view := get_viewport_rect().size / _room.get_viewport().get_camera_2d().zoom
	var seen := Rect2(_room.get_viewport().get_camera_2d().get_screen_center_position() - view * 0.5, view).grow(40.0)
	var level := _room.level
	for solid in level.solids:
		if solid.intersects(seen):
			draw_rect(solid, STONE, false, 1.0)
	for platform in level.platforms:
		if platform.intersects(seen):
			draw_line(platform.position, platform.position + Vector2(platform.size.x, 0), STONE, 2.0)
	for pool in level.water:
		if pool.intersects(seen):
			_box(pool, WET)
	if _room.slides != null:
		for slope in _room.slides.slopes:
			draw_polyline(slope.points, WET, 2.0)
	for piece in _room.pieces.pieces:
		var area := piece.area("box")
		if area.size.x > 0.0 and area.intersects(seen):
			_box(area, HARM if piece.data.get("kind") in ["lava", "void"] else STONE)
	_draw_fight(seen)
	_draw_him()


func _draw_fight(seen: Rect2) -> void:
	var combat := _room.combat
	for enemy in combat.enemies:
		if enemy.is_gone or not seen.has_point(enemy.position):
			continue
		var color := HARM if enemy.is_harmful and enemy.is_awake and enemy.frozen <= 0.0 else STONE
		var at := Smooth.between(enemy.was_at, enemy.position)
		if enemy.box.size.x > 0.0:
			_box(Rect2(at + enemy.box.position, enemy.box.size), color)
		else:
			_round(at, enemy.radius, color)
		if enemy.flame.size.x > 0.0:
			_box(enemy.flame, HARM)
	for threat in combat.threats.all:
		if threat.delay <= 0.0 and not threat.is_over:
			_box(Rect2(threat.position - threat.half, threat.half * 2.0), MINE if threat.is_friendly else HARM)
	for shot in combat.shots:
		if not shot.is_over:
			_round(shot.shown_at(), CombatField.RADIUS[shot.kind], MINE)
	if combat.flame.size.x > 0.0:
		_box(combat.flame, MINE)


func _draw_him() -> void:
	var player := _room.player
	if player.is_out:
		return
	var at := player.shown_at()
	_box(Rect2(at - Vector2(Piece.BODY.x * 0.5, Piece.BODY.y), Piece.BODY), HIM)
	var field := player.rebound_field
	if field == null:
		return
	# How near he has to be. The ring lights up when something is close enough to grab.
	var chest := player.shown_chest()
	var target := field.nearest(player.chest(), player.tuning.rebound_reach)
	draw_arc(chest, player.tuning.rebound_reach, 0, TAU, 48, GRAB if target != null else Color(GRAB, 0.28), 1.0)
	for one in field.targets:
		if one.position.distance_to(chest) < 500.0 and one.rest <= 0.0:
			_round(one.position, 6.0, GRAB)
	if target != null:
		draw_line(chest, target.position, GRAB, 1.0)
