extends "res://tools/share_picture.gd"
## Films the big fire and ice picture coming to life, for wide trailers. MODE=open: both Kelvins fly in, clash, and the name lands.
## MODE=end: the finished picture, with where to play. BEAT is the song's beat in seconds, so everything lands on it. FRAMES is how long.
## Kelvin's pixels are 8 by 8 on a 1920x1080 film.

const HERO := 16.0 / 3.0
var _beat := float(OS.get_environment("BEAT"))
var _is_end := OS.get_environment("MODE") == "end"
var _t := 0.0
var _top: Array[Node2D] = []


## 0 before `from` beats, 1 after `long` more beats.
func _part(from: float, long: float) -> float:
	return clampf((_t / _beat - from) / long, 0.0, 1.0)


func _make() -> void:
	_rng.seed = 7
	root.content_scale_size = Vector2i(SIZE)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_rift.make_violet()
	for file: String in ["ember_sky", "ember_middle", "frost_sky", "frost_middle", "kelvin_rebound_ice", "kelvin_rebound_fire"]:
		_art[file] = load("res://art/sprites/%s.png" % file)
	for i in 46:
		_shards.append({"at": Vector2(_rng.randf_range(20, 560), _rng.randf_range(250, 690)), "size": _rng.randf_range(6, 22), "turn": _rng.randf_range(-0.95, -0.55), "speed": _rng.randf_range(90, 260)})
	_layer(root, _draw_worlds)
	_top.append(_layer(root, _draw_glow))
	root.add_child(_rift); root.add_child(_hero_fire); root.add_child(_trail_snow)
	_top.append(_layer(root, _draw_shards))
	var heroes := _layer(root, _draw_heroes); heroes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_top.append(heroes)
	_top.append(_layer(root, _draw_clash))
	root.add_child(_back_fire)
	_top.append(_layer(root, _draw_name))
	root.add_child(_snow); root.add_child(_fire)
	_top.append(_layer(root, _draw_end))
	for i in int(OS.get_environment("FRAMES")):
		_t = i / 60.0
		for shard in _shards:
			shard.at += Vector2.from_angle(shard.turn) * shard.speed / 60.0
			if shard.at.y < 200.0 or shard.at.x > 590.0: shard.at = Vector2(_rng.randf_range(-60, 420), _rng.randf_range(560, 800))
		_burn()
		for node in _top: node.queue_redraw()
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw.call_deferred(false) # Even when other windows cover it.
		await process_frame
	quit()


## How far each Kelvin still is from the clash. He flies in on his beat, hangs back, then both strike on beat 2.
func _away(side: String) -> float:
	var bob := sin(_t * 3.1 + (0.0 if side == "ice" else 1.6)) * 5.0
	if _is_end: return maxf(bob, 0.0) * 0.4
	var start := -0.45 if side == "ice" else 0.55
	var come := 1.0 - pow(1.0 - _part(start, 0.8), 3.0)
	var strike := pow(_part(1.62, 0.38), 2.0)
	var wind := sin(_part(1.25, 0.45) * PI * 0.5) * 46.0
	return lerpf(lerpf(900.0, 200.0, come) + wind, 0.0, strike) + (absf(bob) * 0.4 if strike >= 1.0 else 0.0)


func _place(side: String) -> Vector2:
	var way := 1.0 if side == "ice" else -1.0
	return MEET + Vector2(-way * 0.72, 0.70) * _away(side)


func _struck() -> float:
	return 1.0 if _is_end else _part(2.0, 0.001)


func _draw_glow(on: Node2D) -> void:
	for side in ["ice", "fire"]:
		var way := -1.0 if side == "ice" else 1.0
		_soft(on, _place(side) + Vector2(way * 240, 190), 330, Color(0.25, 0.70, 1.0, 0.55) if side == "ice" else Color(1.0, 0.42, 0.08, 0.60))
	# Before they meet, only a thin seam. The strike tears it open, from the hands outward.
	var line := _split()
	var wide_open := 1.0 if _is_end else 0.16 + 0.84 * _part(2.0, 0.5)
	var hum := 0.85 + 0.15 * sin(_t * 23.0) * sin(_t * 9.0)
	for wide: Array in [[34.0, 0.10], [20.0, 0.18], [10.0, 0.45]]:
		on.draw_polyline(line, Color(0.66, 0.30, 1.0, wide[1] * wide_open * hum), wide[0] * (0.4 + 0.6 * wide_open))
	on.draw_polyline(line, Color(0.96, 0.88, 1.0, 0.35 + 0.65 * wide_open), 1.5 + 2.5 * wide_open)


func _draw_heroes(on: Node2D) -> void:
	for side: Array in [["ice", 1.0, Color(0.55, 0.88, 1.0)], ["fire", -1.0, Color(1.0, 0.72, 0.25)]]:
		var art: Texture2D = _art["kelvin_rebound_" + side[0]]
		var at := _place(side[0]) + Vector2(-side[1] * 10.0, 0)
		var speed := clampf((_place(side[0]) - _was(side[0])).length() / 8.0, 0.0, 3.0)
		for ghost: Array in [[88.0, 0.16], [46.0, 0.30], [0.0, 1.0]]:
			var back := Vector2(-side[1] * ghost[0] * 0.75, ghost[0]) * (1.0 + speed)
			on.draw_set_transform(at + back, 0.0, Vector2(side[1], 1.0) * HERO)
			on.draw_texture_rect_region(art, Rect2(-HAND, POSE.size), POSE, Color(side[2], ghost[1]) if ghost[1] < 1.0 else Color.WHITE)
	on.draw_set_transform(Vector2.ZERO)


func _was(side: String) -> Vector2:
	_t -= 1.0 / 60.0
	var at := _place(side)
	_t += 1.0 / 60.0
	return at


func _draw_clash(on: Node2D) -> void:
	if _struck() < 1.0: return
	var since := 9.0 if _is_end else _t - _beat * 2.0
	# A hard burst that settles into the star of the picture and keeps sparking.
	var big := 1.0 + 2.6 * exp(-since * 7.0)
	_soft(on, MEET, 120 * big, Color(0.75, 0.45, 1.0, 0.9))
	for i in 14:
		var way := Vector2.from_angle(TAU * i / 14.0 + 0.2 + 0.05 * sin(_t * 2.0))
		var long := (150.0 if i % 2 == 0 else 84.0) * big * (0.88 + 0.12 * sin(_t * 19.0 + i * 2.3))
		var color := Color(0.80, 0.95, 1.0) if way.x < -0.1 else Color(1.0, 0.86, 0.55) if way.x > 0.1 else Color(0.95, 0.85, 1.0)
		on.draw_colored_polygon(PackedVector2Array([MEET + way.orthogonal() * 6.0, MEET + way * long, MEET - way.orthogonal() * 6.0]), Color(color, 0.85))
	if since < 0.7:
		on.draw_arc(MEET, 60.0 + 1500.0 * (1.0 - pow(1.0 - since / 0.7, 2.0)), 0.0, TAU, 96, Color(0.95, 0.88, 1.0, 0.8 * (1.0 - since / 0.7)), 10.0 * (1.0 - since / 0.7) + 1.0)
	for i in 26: # Sparks thrown off the hands: cold ones left, hot ones right.
		var life := fmod(_t * (1.3 + (i % 5) * 0.22) + i * 0.37, 1.0)
		var way := Vector2.from_angle(i * 2.399)
		var at := MEET + way * (30.0 + 210.0 * life) + Vector2(0, 150.0 * life * life)
		var side := 7.0 * (1.0 - life)
		on.draw_rect(Rect2((at / 4.0).round() * 4.0, Vector2(side, side)), Color("bfefff") if way.x < 0.0 else Color("ffc46a"))
	_soft(on, MEET, 46 * minf(big, 2.0), Color(1, 1, 1, 3.0))


## Each letter drops onto its own quarter beat and squashes as it lands.
func _letter_at(i: int) -> float:
	return 1.0 if _is_end else _part(3.0 + i * 0.25 - 0.22, 0.22)


func _draw_name(on: Node2D) -> void:
	for pass_number in 2:
		for i in NAME.length():
			var here := _letter_at(i)
			if here <= 0.0: continue
			var since := 9.0 if _is_end else maxf(_t / _beat - (3.0 + i * 0.25), 0.0)
			var squash := 0.22 * exp(-since * 7.0) * cos(since * 16.0) if here >= 1.0 else -0.18
			var tall := 1.0 - squash
			var foot := Vector2(_name_left() + (i * 6.0 + 2.5) * LETTER, NAME_Y + 7.0 * LETTER - 420.0 * (1.0 - here * here))
			var along := i / float(NAME.length() - 1)
			var color: Color = KelvinState.COLORS[KelvinState.ICE].lerp(KelvinState.COLORS[KelvinState.FLOW], minf(along * 2.0, 1.0)) if along < 0.5 \
					else KelvinState.COLORS[KelvinState.FLOW].lerp(KelvinState.COLORS[KelvinState.FIRE], along * 2.0 - 1.0)
			var hot := 0.8 * exp(-since * 6.0) if here >= 1.0 else 0.8
			var rows: Array = PixelLetters.GLYPHS[NAME[i]]
			for row in rows.size():
				for column in 5:
					if rows[row] & (16 >> column):
						var cell := Rect2(foot + Vector2((column - 2.5) * (1.0 + squash), (row - 7.0) * tall) * LETTER, Vector2(1.0 + squash, tall) * LETTER)
						if pass_number == 0:
							on.draw_rect(cell.grow(9.0), Color(0.03, 0.01, 0.08))
							on.draw_rect(Rect2(cell.position + Vector2(0, 8), cell.size).grow(9.0), Color(0.03, 0.01, 0.08))
						else:
							on.draw_rect(cell, color.lightened(0.55 - 0.09 * row).lerp(Color.WHITE, hot))


func _draw_end(on: Node2D) -> void:
	if not _is_end: return
	_line(on, "PLAY FREE IN YOUR BROWSER", 502.0, 4.0, false, 0.0)
	_line(on, "SPANKYLABS.COM/PLAY", 554.0, 20.0 / 3.0, true, 1.0)
	_line(on, "A GAME BY SPANKYMCCRACKEN", 637.0, 3.0, false, 2.0)
	_line(on, "MUSIC BY MINKYBOODLE", 671.0, 3.0, false, 3.0)


## White letters with a dark edge, or black on a white box. It rises into place on its beat.
func _line(on: Node2D, text: String, y: float, size: float, is_boxed: bool, beat: float) -> void:
	var up := 1.0 - pow(1.0 - _part(beat, 0.4), 3.0)
	if up <= 0.0: return
	var at := Vector2(SIZE.x * 0.5 - PixelLetters.width(text, size) * 0.5, y + 30.0 * (1.0 - up))
	if is_boxed:
		var box := Rect2(at, Vector2(PixelLetters.width(text, size), size * 7.0)).grow(size * 2.2)
		on.draw_rect(box.grow(size), Color(0.03, 0.01, 0.08, up))
		on.draw_rect(box, Color(1, 1, 1, up))
		PixelLetters.draw(on, text, at, size, Color(0, 0, 0, up))
		return
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			PixelLetters.draw(on, text, at + Vector2(x, z) * size, size, Color(0.03, 0.01, 0.08, up))
	PixelLetters.draw(on, text, at, size, Color(1, 1, 1, up))


## As in the picture, but the trails follow the Kelvins, and the name only burns once it is there.
func _burn() -> void:
	var left := _name_left()
	var word := (NAME.length() * 6.0 - 1.0) * LETTER
	if _letter_at(2) >= 1.0 and _rng.randf() < 0.13:
		_snow.add(Vector2(left - 30 + _rng.randf() * word * 0.42, NAME_Y + _rng.randf_range(-14, 170)), Vector2(_rng.randf_range(-40, 6), 24), 2.6, _rng.randf_range(20, 46), 0.6, 30.0)
	var ice := _place("ice")
	var fire := _place("fire")
	for i in (3 if _away("ice") > 30.0 else 1):
		if _rng.randf() < 0.7:
			_trail_snow.add(ice + Vector2(-_rng.randf_range(150, 560), _rng.randf_range(120, 420)), Vector2(-60, 30), 1.6, _rng.randf_range(16, 48))
	for i in (4 if _away("fire") > 30.0 and _t > _beat * 0.5 else 2):
		var down := _rng.randf()
		_hero_fire.add(fire + Vector2(70 + down * 400, 100 + down * 330) + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-70, 70)), Vector2(90, 60), _rng.randf_range(0.4, 0.9), _rng.randf_range(60, 130))
	if _letter_at(6) >= 1.0:
		for i in 2:
			_back_fire.add(Vector2(left + word * _rng.randf_range(0.66, 1.02), NAME_Y + _rng.randf_range(-6, 70)), Vector2(_rng.randf_range(-40, 40), -40), _rng.randf_range(0.4, 0.8), _rng.randf_range(50, 95))
		if _rng.randf() < 0.25:
			_fire.add(Vector2(left + word * _rng.randf_range(0.70, 1.0), NAME_Y + _rng.randf_range(20, 140)), Vector2(_rng.randf_range(-20, 20), -10), _rng.randf_range(0.3, 0.6), _rng.randf_range(24, 46))
	if _struck() >= 1.0:
		if not _is_end and _t - _beat * 2.0 < 1.0 / 60.0:
			_trail_snow.burst(MEET + Vector2(-60, 0), 34, 620.0, 40.0)
			_hero_fire.burst(MEET + Vector2(60, 0), 30, 700.0, 110.0)
		for i in 3:
			var y := _rng.randf_range(330, 760)
			_rift.add(Vector2(_split_x(y), y), Vector2(_rng.randf_range(-16, 16), -20), 0.5, _rng.randf_range(22, 46))
