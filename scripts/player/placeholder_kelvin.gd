class_name PlaceholderKelvin
extends Node2D
## Temporary Kelvin drawn with code: figure, scarf, dash ghosts and dust.
## Reads the player's state and never changes it. Real sprites will replace this.

const HAIR := Color("c9a8ff")
const HAIR_LIGHT := Color("f1e6ff")
const SKIN := Color("f0c6b4")
const SUIT := Color("584b8a")
const SUIT_LIGHT := Color("7869b0")
const CRYSTAL := Color("a45cff")
const SCARF := Color("dccbff")
const GHOST_LIFE := 0.24
## How far behind him the trail starts to show, and where it is at its strongest.
const TRAIL_GAP := Vector2(16, 46)
const TRAIL_MOST := 0.6
const SCARF_LINKS := 9

var player: Player
var reactor: MusicReactor
var trail_color := Color(0.64, 0.36, 1.0)

var _squash := Vector2.ONE
var _run_phase := 0.0
var _ghost_wait := 0.0
var _ghosts: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _scarf := PackedVector2Array()
var _time := 0.0


func setup(target: Player) -> void:
	player = target
	player.jumped.connect(func() -> void: _hop(Vector2(0.78, 1.22), 6))
	player.wall_jumped.connect(func(_side: int) -> void: _hop(Vector2(0.8, 1.2), 6))
	player.dashed.connect(func(_direction: int) -> void: _hop(Vector2(1.3, 0.76), 8))
	player.landed.connect(func(air_time: float) -> void:
		if air_time > 0.12:
			_hop(Vector2(1.22, 0.8), 7))
	player.rebounded.connect(func(_direction: Vector2) -> void: _hop(Vector2(0.72, 1.3), 10))
	player.respawned.connect(_reset_trails)
	_reset_trails()


func _reset_trails() -> void:
	_ghosts.clear()
	_dust.clear()
	_scarf.resize(SCARF_LINKS)
	_scarf.fill(player.shown_at() + Vector2(0, -28))


func _hop(squash: Vector2, dust_count: int) -> void:
	_squash = squash
	for i in dust_count:
		_dust.append({"at": player.shown_at() + Vector2(randf_range(-6, 6), -1),
				"velocity": Vector2(randf_range(-45, 45), randf_range(-38, -6)), "age": 0.0})


func _process(delta: float) -> void:
	if player == null:
		return
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	if player.is_on_floor() or player.ride != null:
		_run_phase += stride(player.velocity.x) * delta
	_update_ghosts(delta)
	_update_dust(delta)
	_update_scarf(delta)
	queue_redraw()


## How far through his stride a second takes him. At high speed his steps get longer, not only quicker,
## so his legs never blur.
static func stride(speed: float) -> float:
	speed = absf(speed)
	return minf(speed * 0.075, 7.0 + speed * 0.0285)


func _update_ghosts(delta: float) -> void:
	for ghost in _ghosts:
		ghost.age += delta
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.age < GHOST_LIFE)
	_ghost_wait -= delta
	var is_fast := player.is_dashing or player.is_sprinting or (player.is_sliding() and player.ride_speed > 350.0) or (not player.is_on_floor() and player.velocity.length() > 400.0)
	if is_fast and not player.is_aiming_rebound and _ghost_wait <= 0.0:
		_ghost_wait = 0.028 if player.is_dashing else 0.06
		_ghosts.append({"at": player.shown_at(), "facing": player.facing,
				"phase": _run_phase, "pose": _pose(), "age": 0.0})


func _update_dust(delta: float) -> void:
	for bit in _dust:
		bit.age += delta
		bit.at += bit.velocity * delta
	_dust = _dust.filter(func(d: Dictionary) -> bool: return d.age < 0.35)


func _update_scarf(delta: float) -> void:
	_scarf[0] = player.shown_at() + Vector2(-3 * player.facing, -28 * _squash.y)
	for i in range(1, SCARF_LINKS):
		var flutter := sin(_time * 9.0 - i * 0.8) * (0.6 + absf(player.velocity.x) * 0.004)
		var rest := _scarf[i - 1] + Vector2(-player.facing * 3.2, 0.9 + flutter)
		_scarf[i] = _scarf[i].lerp(rest, 1.0 - exp(-26.0 * delta))
		var link := _scarf[i] - _scarf[i - 1]
		_scarf[i] = _scarf[i - 1] + link.limit_length(5.0)


func _pose() -> StringName:
	if player.is_aiming_rebound:
		return &"rise"
	if player.is_dashing:
		return &"dash"
	if player.is_wall_sliding:
		return &"wall"
	if player.is_sliding():
		return &"slide"
	if player.ride != null:
		return &"run" if absf(player.ride_speed) > 40.0 else &"idle"
	if player.is_flying() and player.velocity.y < 260.0:
		return &"soar"
	if not player.is_on_floor():
		return &"rise" if player.velocity.y < 0.0 else &"fall"
	return &"run" if absf(player.velocity.x) > 12.0 else &"idle"


func _draw() -> void:
	if player == null:
		return
	for bit in _dust:
		draw_rect(Rect2(bit.at, Vector2(2, 2)), Color(0.8, 0.7, 1.0, 0.7 * (1.0 - bit.age / 0.35)))
	var trail := 0.42
	if reactor != null:
		trail = minf(0.42 + reactor.flow.pulse_at(reactor.flow.center.x) * 0.4, TRAIL_MOST)
	var here := player.shown_at()
	for ghost in _ghosts:
		# Clear of him before it shows, or he looks doubled.
		var alpha: float = trail * (1.0 - ghost.age / GHOST_LIFE) * smoothstep(TRAIL_GAP.x, TRAIL_GAP.y, here.distance_to(ghost.at))
		if alpha > 0.01: # With none at all it would be drawn solid.
			_draw_figure(ghost.at, ghost.facing, ghost.phase, ghost.pose, Vector2.ONE, Color(trail_color, alpha))
	_draw_scarf()
	_draw_figure(player.shown_at(), player.facing, _run_phase, _pose(), _squash, Color.TRANSPARENT)
	draw_set_transform(Vector2.ZERO)


func _draw_scarf() -> void:
	for i in range(1, SCARF_LINKS):
		draw_line(_scarf[i - 1], _scarf[i], SCARF, 4.5 - i * 0.35)


## Draws Kelvin with his feet at `at`. A visible `tint` draws a flat silhouette instead.
func _draw_figure(at: Vector2, side: int, phase: float, pose: StringName, squash: Vector2, tint: Color) -> void:
	var lean := 0.0
	var front := Vector2(3, 0)
	var back := Vector2(-3, 0)
	var hand := Vector2(5, -17)
	match pose:
		&"idle":
			hand.y += sin(_time * 3.0) * 0.6
		&"run":
			lean = 0.16
			front = Vector2(sin(phase) * 8.0, -maxf(cos(phase), 0.0) * 5.0)
			back = Vector2(-sin(phase) * 8.0, -maxf(-cos(phase), 0.0) * 5.0)
			hand = Vector2(3.0 - sin(phase) * 7.0, -18)
		&"rise":
			front = Vector2(5, -7)
			back = Vector2(-4, 0)
			hand = Vector2(7, -26)
		&"fall":
			front = Vector2(5, -2)
			back = Vector2(-5, -5)
			hand = Vector2(9, -25)
		&"dash":
			lean = 0.5
			front = Vector2(-7, -5)
			back = Vector2(-13, -2)
			hand = Vector2(12, -18)
		&"wall":
			lean = -0.12
			front = Vector2(6, -8)
			back = Vector2(4, 0)
			hand = Vector2(8, -28)
	draw_set_transform(at, lean * side, Vector2(squash.x * side, squash.y))
	var flat := tint.a > 0.0
	var suit := tint if flat else SUIT
	var suit_light := tint if flat else SUIT_LIGHT
	var crystal := tint if flat else CRYSTAL
	var hair := tint if flat else HAIR
	var hip := Vector2(0, -15)
	draw_line(hip, back + Vector2(0, -3), suit, 4.0)
	draw_rect(Rect2(back + Vector2(-3, -6), Vector2(7, 6)), crystal)
	draw_line(hip, front + Vector2(0, -3), suit_light, 4.0)
	draw_rect(Rect2(front + Vector2(-3, -6), Vector2(7, 6)), crystal)
	draw_rect(Rect2(-5, -28, 10, 14), suit)
	if not flat:
		draw_rect(Rect2(1, -25, 3, 3), HAIR_LIGHT)
	draw_line(Vector2(1, -25), hand, suit_light, 3.0)
	draw_rect(Rect2(hand - Vector2(2.5, 2.5), Vector2(5, 5)), crystal)
	draw_rect(Rect2(-5, -38, 11, 10), tint if flat else SKIN)
	draw_colored_polygon(PackedVector2Array([
		Vector2(7, -36), Vector2(-3, -34), Vector2(-5, -29), Vector2(-9, -31), Vector2(-7, -34),
		Vector2(-13, -36), Vector2(-8, -39), Vector2(-12, -44), Vector2(-5, -43), Vector2(-4, -49),
		Vector2(1, -44), Vector2(6, -48), Vector2(6, -43), Vector2(11, -42), Vector2(8, -39)]), hair)
	if not flat:
		draw_line(Vector2(-5, -41), Vector2(5, -42), HAIR_LIGHT, 1.5)
		draw_rect(Rect2(3, -34, 2, 3), CRYSTAL)
		draw_rect(Rect2(-6, -29, 12, 4), SCARF)
