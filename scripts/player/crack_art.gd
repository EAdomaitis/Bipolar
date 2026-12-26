class_name CrackArt
extends Node2D
## What shows that Kelvin is cracked: light splits him from where he was struck, pulses with the song, and slivers of
## him fall off when he lands or dashes. Changing state closes it from his boots up. Visual only.

const SHADER := preload("res://scripts/player/crack.gdshader")
const SHEETS := {
	KelvinSprites.RUN: preload("res://art/sprites/kelvin_cracks_run.png"),
	KelvinSprites.IDLE: preload("res://art/sprites/kelvin_cracks_idle.png"),
	KelvinSprites.REBOUND: preload("res://art/sprites/kelvin_cracks_rebound.png"),
	KelvinSprites.AIR: preload("res://art/sprites/kelvin_cracks_air.png"),
	KelvinSprites.DASH_WALL: preload("res://art/sprites/kelvin_cracks_dash_wall.png"),
	KelvinSprites.SHOOT: preload("res://art/sprites/kelvin_cracks_shoot.png"),
	KelvinSprites.RUN_SHOOT: preload("res://art/sprites/kelvin_cracks_run_shoot.png"),
	KelvinSprites.SLIDE: preload("res://art/sprites/kelvin_cracks_slide.png"),
}
## Colors of a splinter of him in each state, in the order IceShards uses.
const GLASS := {
	KelvinState.FLOW: [Color("e6b8ff"), Color("a044f4"), Color("4a1690"), Color("22093f"), Color("f8e8ff"), Color("ecd6ff"), Color("d58cff")],
	KelvinState.ICE: [Color("c4efff"), Color("58b4f4"), Color("1d54a8"), Color("10295c"), Color("f2fcff"), Color("eafaff"), Color("eafaff")],
	KelvinState.FIRE: [Color("ffd060"), Color("ff6a18"), Color("8c1a12"), Color("33100f"), Color("fff6cc"), Color("ffe07a"), Color("ff9a4a")],
}
const RIMS := {KelvinState.FLOW: Color("7a22d8"), KelvinState.ICE: Color("1450c8"), KelvinState.FIRE: Color("c02808")}
const OPEN_TIME := 0.16
const MEND_TIME := 0.42
const HINT_TIME := 5.0

## Shown over his head until the player has sealed him once.
var hint := false
var _player: Player
var _art: KelvinSprites
var _look := ShaderMaterial.new()
var _lines := Node2D.new()
var _chips := IceShards.new()
var _open := 0.0
var _mend := 1.0
var _time := 0.0
var _since := 9.0
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player: Player, art: KelvinSprites) -> void:
	_player = player
	_art = art
	_look.shader = SHADER
	_lines.material = _look
	_lines.draw.connect(_draw_lines)
	add_child(_lines)
	add_child(_chips)
	player.cracked.connect(func(_from: Vector2) -> void:
		_open = 0.0
		_mend = 0.0
		_since = 0.0
		_shed(12, 250.0, 4.4))
	player.sealed.connect(_on_sealed)
	player.shattered.connect(func(_from: Vector2) -> void: _mend = 1.0)
	player.temperature.died.connect(func(_step: int) -> void: _mend = 1.0)
	player.respawned.connect(func() -> void:
		_mend = 1.0
		_since = 9.0)
	player.landed.connect(func(air: float) -> void:
		if player.is_cracked and air > 0.15:
			_shed(5, 130.0, 3.2))
	player.dashed.connect(func(_way: int) -> void:
		if player.is_cracked:
			_shed(4, 150.0, 3.2))


func _on_sealed() -> void:
	_since = 9.0
	_open = 1.0
	_mend = 0.001


## Splinters of him, in his own colors.
func _shed(count: int, speed: float, size: float) -> void:
	_chips.palette = glass(_player.temperature.state())
	var feet := _player.shown_at()
	_chips.chips(_player.shown_chest(), count, speed, size, feet.y if _player.is_on_floor() else INF, Vector2(8, 16))


static func glass(state: StringName) -> Array[Color]:
	var colors: Array[Color] = []
	colors.assign(GLASS[state])
	return colors


func is_shown() -> bool:
	return _player != null and not _player.is_out and (_player.is_cracked or _mend < 1.0)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	if _player == null:
		return
	_open = move_toward(_open, 1.0, delta / OPEN_TIME)
	if not _player.is_cracked:
		_mend = move_toward(_mend, 1.0, delta / MEND_TIME)
	if is_shown():
		var state := _player.temperature.state()
		_look.set_shader_parameter("open", _open)
		_look.set_shader_parameter("mend", _mend if not _player.is_cracked else -0.2)
		_look.set_shader_parameter("glow", _beat() + maxf(1.0 - _since / 0.3, 0.0))
		_look.set_shader_parameter("core", KelvinState.BRIGHT[state].lerp(Color.WHITE, 0.4))
		_look.set_shader_parameter("rim", RIMS[state])
		_look.set_shader_parameter("fill", KelvinState.BRIGHT[state])
		if _player.is_cracked and absf(_player.velocity.x) > 60.0:
			# A sliver now and then as he runs.
			_owed += delta * 2.2
			if _owed > 1.0:
				_owed = 0.0
				_shed(1, 60.0, 2.8)
	_lines.queue_redraw()
	queue_redraw()


## Jumps up on the beat of the song, or slowly by itself.
func _beat() -> float:
	if _art.reactor != null and _art.reactor.is_playing():
		return _art.reactor.on_beat
	return pow(0.5 + 0.5 * sin(_time * 5.0), 3.0) * 0.7


func _draw_lines() -> void:
	if not is_shown() or _art.shown_picture.is_empty():
		return
	var picked: Array = _art.shown_picture
	_lines.draw_set_transform_matrix(_art.shown_place)
	_lines.draw_texture_rect_region(SHEETS[picked[0]], Rect2(-KelvinSprites.FOOT, KelvinSprites.CELL), Rect2(KelvinSprites.CELL.x * picked[1], 0, KelvinSprites.CELL.x, KelvinSprites.CELL.y))


func _draw() -> void:
	if not is_shown():
		return
	var chest := _player.shown_chest()
	var state := _player.temperature.state()
	var color: Color = KelvinState.COLORS[state]
	if _player.is_cracked:
		FlowBlast.light(self, chest, 17.0 + 7.0 * _beat(), Color(color, 0.32 + 0.3 * _beat()))
	else:
		# The light that closes him runs up his body.
		var part := _mend
		var at := _player.shown_at() + Vector2(0, -52.0 * minf(part * 1.25, 1.0))
		var fade := sin(PI * part)
		FlowBlast.light(self, at, 26.0, Color(color, 0.8 * fade))
		for i in 6:
			var way := i / 5.0 * 2.0 - 1.0
			draw_line(at + Vector2(way * 15.0, absf(way) * 4.0), at + Vector2(way * 12.0, 10.0 + 14.0 * fade * (1.0 - absf(way) * 0.5)), Color(KelvinState.BRIGHT[state], 0.8 * fade), 1.5)
	if hint and _player.is_cracked and _since > 0.35 and _since < HINT_TIME:
		_draw_hint()


func _draw_hint() -> void:
	var come := clampf((_since - 0.35) / 0.14, 0.0, 1.0)
	var pop := 1.0 + 0.4 * sin(come * PI)
	var at := _player.shown_at() + Vector2(0, -78)
	var wide := PixelLetters.width("CHANGE STATE TO SEAL IT", 1.2) * 0.5 + 6.0
	var view := get_viewport_transform().affine_inverse() * get_viewport_rect()
	at.x = clampf(at.x, view.position.x + wide, maxf(view.end.x - wide, view.position.x + wide))
	come *= clampf((HINT_TIME - _since) / 0.3, 0.0, 1.0)
	var state := _player.temperature.state()
	for line: Array in [["CRACKED!", 2.0 * pop, 0.0, KelvinState.BRIGHT[state]], ["CHANGE STATE TO SEAL IT", 1.2, 17.0, Color.WHITE]]:
		var place := at + Vector2(-PixelLetters.width(line[0], line[1]) * 0.5, line[2] - 7.0 * (pop - 1.0))
		for off: Vector2 in [Vector2(1, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			PixelLetters.draw(self, line[0], place + off, line[1], Color(0.05, 0.02, 0.12, come))
		PixelLetters.draw(self, line[0], place, line[1], Color(line[3], come))
