extends Piece
## {"path": [x, y, x, y, ...], "time": seconds, "starts": x, "link"}. Once Kelvin passes "starts", a flame runs along
## it. At the end, everything with the same link burns. Ice puts the flame out.

var _path := PackedVector2Array()
var _long := 0.0
var _far := -1.0
var is_out := false


func build() -> void:
	var flat: Variant = data.get("path")
	if flat is PackedFloat64Array:
		for i in range(0, flat.size() - 1, 2):
			_path.append(Vector2(flat[i], flat[i + 1]))
	for i in range(1, _path.size()):
		_long += _path[i - 1].distance_to(_path[i])


func start_over() -> void:
	_far = -1.0
	is_out = false


func place(far: float) -> Vector2:
	for i in range(1, _path.size()):
		var part := _path[i - 1].distance_to(_path[i])
		if far <= part:
			return _path[i - 1].lerp(_path[i], far / maxf(part, 0.01))
		far -= part
	return _path[-1] if not _path.is_empty() else Vector2.ZERO


func step(delta: float) -> void:
	if is_out or _path.size() < 2:
		return
	if _far < 0.0:
		var from := number("starts", 0.0)
		if player.global_position.x > from and player.global_position.x < from + 260.0 and absf(player.global_position.y - number("starts_y", player.global_position.y)) < 120.0:
			_far = 0.0
			field.lit.emit(_path[0])
		return
	_far += _long / maxf(number("time", 8.0), 0.5) * delta
	var at := place(_far)
	if is_iced(Rect2(at, Vector2.ZERO).grow(20.0)):
		is_out = true
		field.froze.emit(at)
		return
	if _far >= _long:
		is_out = true
		field.burn(link)
		return
	room.thermal.flames.add(at, Vector2(0, -60), 0.35, 20.0)
	room.thermal.flames.add(at + Vector2(randf_range(-5, 5), 0), Vector2(randf_range(-70, 70), -110), 0.3, randf_range(12.0, 26.0))


## The rope between two distances: thick, twisted, and shiny with oil until it has burned.
func _draw_rope(from: float, to: float, is_burnt: bool) -> void:
	if to - from < 1.0:
		return
	var points := PackedVector2Array()
	var far := from
	while far < to:
		points.append(_hang(far))
		far += 7.0
	points.append(_hang(to))
	draw_polyline(points, Color("0e0a1c"), 5.0 if is_burnt else 9.0)
	draw_polyline(points, Color("3a2a30") if is_burnt else Color("a8703c"), 2.6 if is_burnt else 6.0)
	if is_burnt:
		# Embers still glow where it burned, less the longer ago that was.
		for k in range(0, points.size(), 2):
			var ago := (_far - (from + k * 7.0)) / 240.0
			var heat := clampf(1.0 - ago, 0.0, 1.0) * (0.6 + 0.4 * sin(time * 9.0 + k * 2.1))
			if heat > 0.02:
				draw_circle(points[k], 1.9, Color(1.0, 0.45, 0.12, heat))
		return
	# Strands wind round it.
	for k in points.size() - 1:
		var way := (points[k + 1] - points[k]).normalized()
		var out := way.orthogonal() * 2.8
		draw_line(points[k] - out, points[k] + way * 5.0 + out, Color("5c3420"), 1.8)
		draw_line(points[k] - out * 0.9 + way * 2.2, points[k] + way * 7.0 + out * 0.8, Color("f0c27a"), 1.2)


func _hang(far: float) -> Vector2:
	return place(far) + Vector2(0, sin(far * 0.035) * 1.6 + sin(time * 2.0 + far * 0.02) * 0.7)


func _draw() -> void:
	if _path.size() < 2:
		return
	var burnt := clampf(_far, 0.0, _long)
	_draw_rope(0.0, burnt, true)
	_draw_rope(burnt, _long, false)
	# Brass rings hold it up.
	var far := 34.0
	while far < _long - 20.0:
		var at := _hang(far)
		draw_rect(Rect2(at - Vector2(3, 6), Vector2(6, 12)), Color("3a2214"))
		draw_rect(Rect2(at - Vector2(2, 5), Vector2(4, 10)), Color("6a4a30") if far < burnt else Color("d99a4a"))
		draw_rect(Rect2(at - Vector2(2, 5), Vector2(1.4, 10)), Color("8a6a4a") if far < burnt else Color("ffe9b0"))
		far += 96.0
	if _far < 0.0:
		_draw_waiting()
	elif not is_out:
		_draw_spark(_hang(_far))
	elif _far < _long:
		_draw_quenched(_hang(_far))
	if _far < _long and not is_out:
		# What it will set off glows at the far end, faster as the fire gets near.
		var near := clampf(_far / _long, 0.0, 1.0)
		var beat := 0.5 + 0.5 * sin(time * lerpf(3.0, 22.0, near * near))
		var end := _hang(_long)
		FlowBlast.light(self, end, 20.0 + 14.0 * near, Color(1.0, 0.45, 0.12, 0.35 + 0.45 * beat))
		draw_circle(end, 5.5, Color("3a1420"))
		draw_circle(end, 4.0, Color("ff7a2a").lerp(Color("fff0b0"), beat))


## Before it is lit: a pilot flame at the start, and light running down the rope to show where the fire will go.
func _draw_waiting() -> void:
	var at := _hang(0.0)
	var beat := sin(time * 7.0)
	FlowBlast.light(self, at, 30.0 + 4.0 * beat, Color(1.0, 0.55, 0.15, 0.6))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 9), at + Vector2(-5, -2), at + Vector2(5, -2), at + Vector2(8, 9)]), Color("3a2214"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 8), at + Vector2(-4, -1), at + Vector2(0, -1), at + Vector2(-1, 8)]), Color("d99a4a"))
	for i in 5:
		var part := fposmod(time * 1.9 + i * 0.2, 1.0)
		SteamVent.puff(self, i + int(time * 9.0), at + Vector2(sin(time * 9.0 + i) * 2.0 * part, -4.0 - 15.0 * part), 8.0 * (1.0 - part * 0.6), 0.0, Color(1.0, lerpf(0.95, 0.35, part), lerpf(0.6, 0.05, part), 0.95 * (1.0 - part)))
	for i in 3:
		var head := fposmod(time * 230.0 + i * 190.0, 570.0)
		if head > _long:
			continue
		var fade := 1.0 - smoothstep(320.0, 570.0, head)
		for k in 6:
			if head - k * 6.0 > 0.0:
				draw_line(_hang(head - k * 6.0), _hang(maxf(head - k * 6.0 - 6.0, 0.0)), Color(1.0, 0.85, 0.45, fade * (1.0 - k / 6.0)), 3.4 - k * 0.4)
		FlowBlast.light(self, _hang(head), 13.0, Color(1.0, 0.8, 0.4, 0.8 * fade))


## The fire itself, eating the rope and spitting sparks.
func _draw_spark(at: Vector2) -> void:
	FlowBlast.light(self, at, 62.0 + 8.0 * sin(time * 31.0), Color(1.0, 0.45, 0.1, 0.55))
	for i in 16:
		var clock := time * (2.6 + 0.3 * (i % 4)) + i * 0.173
		var part := fposmod(clock, 1.0)
		var way := Vector2.from_angle(-PI * 0.5 + sin(i * 4.1 + floorf(clock) * 2.7) * 1.9)
		var spot := at + way * 34.0 * part + Vector2(0, 30.0 * part * part)
		draw_line(spot, spot - way * 6.0 * (1.0 - part), Color(1.0, lerpf(1.0, 0.45, part), lerpf(0.75, 0.1, part), 1.0 - part * part), 1.6)
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6.0 + time * 13.0)
		draw_line(at, at + way * (9.0 + 5.0 * sin(time * 47.0 + i * 2.0)), Color("fff0b0"), 2.0)
	draw_circle(at, 5.0 + sin(time * 41.0), Color("ffd27a"))
	draw_circle(at, 3.0, Color.WHITE)


## Put out: the end is shut in ice, and a thread of smoke still climbs from it.
func _draw_quenched(at: Vector2) -> void:
	for i in 7:
		var part := fposmod(time * 0.5 + i / 7.0, 1.0)
		SteamVent.puff(self, i, at + Vector2(sin(time * 2.0 + part * 6.0) * 6.0 * part, -10.0 - 42.0 * part), 5.0 + 9.0 * part, part * 2.0, Color(0.8, 0.85, 0.95, 0.4 * sin(PI * part)))
	FlowBlast.light(self, at, 26.0, Color(0.5, 0.85, 1.0, 0.6))
	for i in 7:
		var way := Vector2.from_angle(TAU * i / 7.0 + 0.4)
		var long := 9.0 + 5.0 * absf(sin(i * 2.3))
		var out := way.orthogonal() * 3.2
		draw_colored_polygon(PackedVector2Array([at - out, at + way * long, at]), Color("eafaff"))
		draw_colored_polygon(PackedVector2Array([at, at + way * long, at + out]), Color("5fb4ec"))
