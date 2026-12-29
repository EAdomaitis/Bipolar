class_name MirrorKnight
extends Boss
## The ruins' mini-boss. His shield always faces Kelvin, so shoot the other way: the portals at both ends of the room
## bring the shot round behind him. He only drops the shield right after a swing.

## How far off a careful player keeps.
const BOT_FAR := 200.0
## The bot stays this far from the ends of the room. Closer, it backs into a portal and comes out beside him.
const BOT_EDGE := 80.0

var _is_bare := false
var _lunge := 0.0


func _init() -> void:
	super()
	title = "THE MIRROR KNIGHT"
	max_health = 54.0
	box = Rect2(-46, -120, 92, 120)
	pause = 0.7
	stages = [0.5]
	plans = [[&"slash", &"stars", &"lunge", &"stars"], [&"slash", &"lunge", &"stars", &"slash", &"storm"]]


func reset() -> void:
	super()
	_is_bare = false


func blocks(way: Vector2) -> bool:
	return not _is_bare and way.x * side < 0.0


func takes(_element: StringName, _kind: int) -> float:
	return 1.5 if _is_bare else 1.2


func rest_step(player: Player) -> void:
	face(player)
	position.x = move_toward(position.x, clampf(player.global_position.x - side * 170.0, arena.position.x + 90.0, arena.end.x - 90.0), 55.0 * _step)


func slash(player: Player) -> void:
	_is_bare = t > 0.75 and t < 1.7
	if t < 0.05:
		face(player)
	if warn(0.75):
		return
	if once(0.75) or (phase > 1 and once(1.05)):
		slam(Vector2(position.x + side * 60.0, ground()))
		field.threats.wave(Vector2(position.x + side * 60.0, ground()), side * 330.0, KelvinState.FLOW, 30.0)
	if t > 1.8:
		_is_bare = false
		done()


func stars(player: Player) -> void:
	if warn(0.7):
		face(player)
		return
	var index := beat(0.7, 0.4, 1 + phase)
	if index >= 0:
		aimed(player.chest(), position + Vector2(0, -102), 3 + index, 0.28, 190.0, KelvinState.ICE if index % 2 == 0 else KelvinState.FIRE, &"star", 6.0)
	if t > 1.9:
		done()


## A dash with the sword out. Jump over him.
func lunge(player: Player) -> void:
	if t < 0.9:
		warn(0.9)
		face(player)
		position.x -= side * 14.0 * _step
		return
	box = Rect2(-50, -64, 100, 64)
	position.x = clampf(position.x + side * 470.0 * _step, arena.position.x + 70.0, arena.end.x - 70.0)
	_lunge = 1.0
	if t > 1.5:
		box = Rect2(-46, -120, 92, 120)
		_lunge = 0.0
		_is_bare = true
		if t > 2.3:
			_is_bare = false
			done()


func storm(_player: Player) -> void:
	if warn(0.9):
		return
	var index := beat(0.9, 0.5, 3)
	if index >= 0:
		field.threats.ring(position + Vector2(0, -100), 12, 130.0, index * 0.13, KelvinState.FIRE if index % 2 == 0 else KelvinState.ICE)
	if t > 2.6:
		done()


## His drawing for this moment: 0 guard, 1 sword back, 2 sword down, 3 winded, 4 aiming a lunge, 5 lunging,
## 6 calling stars, 7 beaten.
func _frame() -> int:
	if is_gone:
		return 7
	match act:
		&"slash":
			if warning > 0.0 or phase > 1 and t > 0.95 and t < 1.05:
				return 1
			return 2 if t < (1.35 if phase > 1 else 1.12) else 3 if t < 1.7 else 0
		&"stars", &"storm":
			return 6 if warning > 0.25 or warning <= 0.0 and t < (2.2 if act == &"storm" else 1.7) else 0
		&"lunge":
			return 4 if t < 0.9 else 5 if t < 1.5 else 3 if t < 2.2 else 0
	return 0


## His mirror face in each drawing.
const FACES: Array[Vector2] = [Vector2(-6, -94), Vector2(-20, -91), Vector2(-22, -89), Vector2(-17, -79), Vector2(-25, -72), Vector2(-37, -70), Vector2(-1, -102), Vector2(-10, -58)]
const SWORD_UP := Vector2(-41, -148)


func pictures() -> Array[StringName]:
	return [&"mirror_knight", &"mirror_knight_more"]


func look() -> Dictionary:
	var frame := _frame()
	var picture := posed(&"mirror_knight" if frame < 4 else &"mirror_knight_more", frame % 4, 0.13 if frame == 2 or frame == 5 else 0.06, true)
	var breath := sin(clock * (6.0 if frame == 3 else 2.4))
	picture.size += Vector2(-0.006, 0.012) * breath + Vector2(0.03, -0.04) * warning
	var shift := Vector2(sin(clock * 60.0) * 1.3 * warning, 0)
	if frame == 0 and act == &"rest":
		# He stalks him with heavy steps.
		shift.y = -absf(sin(clock * 5.0)) * 2.2
		picture["turn"] = sin(clock * 5.0) * 0.012
	elif frame == 1 or frame == 4:
		shift.x -= side * 7.0 * warning
	picture["at"] = shift
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	if _frame() == 5:
		_draw_echoes(canvas)
	else:
		draw_smear(canvas, Color(1.2, 0.8, 1.7))
	if _frame() == 6:
		_draw_wheel(canvas, mark(FACES[6]))


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var frame := _frame()
	var face_at := mark(FACES[frame])
	if _is_bare:
		_draw_opening(canvas, mark(Vector2(0, -58)) if frame == 3 else face_at)
	else:
		_draw_guard(canvas)
	# The mirror always shows a light passing through it.
	var glint := fposmod(clock * 0.45, 1.0)
	if frame != 3 and glint < 0.3:
		var over := (glint / 0.3 - 0.5) * 20.0
		canvas.draw_line(face_at + Vector2(over - 4.0, 6), face_at + Vector2(over + 4.0, -6), Color(1, 1, 1, sin(PI * glint / 0.3)), 2.0)
	match act:
		&"slash":
			if warning > 0.0:
				var blade := mark(Vector2(62, -108))
				draw_gather(canvas, blade, KelvinState.BRIGHT[KelvinState.FLOW], 52.0, 12)
				if warning > 0.75:
					_draw_star(canvas, mark(Vector2(96, -96)), 20.0 * sin(PI * (warning - 0.75) * 4.0))
			_draw_slash(canvas, since(0.75, 0.3))
			if phase > 1:
				_draw_slash(canvas, since(1.05, 0.3))
		&"lunge":
			if warning > 0.0:
				draw_gather(canvas, mark(Vector2(66, -58)), KelvinState.BRIGHT[KelvinState.FLOW], 56.0, 14)
				# A thin line shows the way he will go.
				var end := clampf(position.x + side * 300.0, arena.position.x + 20.0, arena.end.x - 20.0)
				canvas.draw_line(Vector2(position.x - side * 0.0, ground() - 3.0), Vector2(end, ground() - 3.0), Color(0.95, 0.75, 1.0, 0.7 * warning), 1.0 + 2.0 * warning)
				if warning > 0.75:
					_draw_star(canvas, mark(Vector2(106, -58)), 22.0 * sin(PI * (warning - 0.75) * 4.0))
			elif frame == 5:
				_draw_rush(canvas)
			draw_impact(canvas, Vector2(position.x + side * 34.0, ground()), since(1.5, 0.5), 70.0, 34.0, Color("6a5a9a"), Color(0.95, 0.75, 1.0), 14)
		&"stars", &"storm":
			if frame == 6:
				_draw_call(canvas)


## The shield's light: a curved plate of it stands in front of him, and rings when it stops a shot.
func _draw_guard(canvas: CanvasItem) -> void:
	var middle_ := position + Vector2(side * 26.0, -58)
	var facing := 0.0 if side > 0 else PI
	var strength := 0.42 + 0.14 * sin(clock * 5.0) + guard * 0.5
	for i in 3:
		canvas.draw_arc(middle_, 60.0 + i * 4.0 + guard * 6.0, facing - 0.95 + i * 0.13, facing + 0.95 - i * 0.13, 26, Color(1.0, 0.92, 0.6, strength / (1.0 + i * 0.9)), 3.0 - i * 0.7)
	var run := fposmod(clock * 0.7, 1.0)
	var turn := facing + lerpf(-0.9, 0.9, run)
	canvas.draw_arc(middle_, 60.0, turn - 0.12, turn + 0.12, 8, Color(1, 1, 1, sin(PI * run)), 3.6)
	if guard > 0.0:
		var hit := middle_ + Vector2(side * 60.0, 0)
		FlowBlast.light(canvas, hit, 44.0 * guard, Color(1.0, 0.9, 0.6, guard))
		canvas.draw_arc(hit, 6.0 + 26.0 * (1.0 - guard), 0.0, TAU, 30, Color(1.0, 0.95, 0.75, guard), 2.6 * guard)
		for i in 7:
			var way := Vector2(side, 0).rotated((i - 3) * 0.42) * (10.0 + 26.0 * (1.0 - guard))
			canvas.draw_line(hit + way, hit + way * 1.4, Color(1.0, 0.95, 0.7, guard), 1.6)


## Now he can be hurt from anywhere: the cracked plate over his heart blazes, and two marks circle it.
func _draw_opening(canvas: CanvasItem, at: Vector2) -> void:
	FlowBlast.light(canvas, at, 40.0 + 7.0 * sin(clock * 11.0), Color(0.9, 0.5, 1.0, 0.75))
	for i in 2:
		var turn := clock * 3.4 + PI * i
		canvas.draw_arc(at, 27.0 + 2.0 * sin(clock * 11.0), turn, turn + 1.9, 18, Color(1.0, 0.9, 1.0, 0.95), 2.2)
	for i in 8:
		var part := fposmod(clock * 1.5 + i * 0.381, 1.0)
		var spot := at + Vector2.from_angle(i * 2.4) * (8.0 + 30.0 * part) + Vector2(0, 16.0 * part * part)
		canvas.draw_rect(Rect2(spot, Vector2.ONE * 2.6 * (1.0 - part)), Color(Color("ffe27a") if i % 2 else Color("e08aff"), 1.0 - part))


## The sweep of the blade: a wide crescent from behind his head down to the floor in front, torn at its end.
func _draw_slash(canvas: CanvasItem, part: float) -> void:
	if part < 0.0 or part >= 1.0:
		return
	var heart := mark(Vector2(-6, -52))
	var run := 1.0 - pow(1.0 - minf(part * 2.2, 1.0), 3.0)
	var tail := clampf(part * 1.5 - 0.35, 0.0, 1.0)
	for layer in 3:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var tint: Color = [Color(0.55, 0.15, 0.95, 0.75), Color(0.92, 0.55, 1.0, 0.85), Color(1, 1, 1, 0.95)][layer]
		for k in 19:
			var along := lerpf(tail, run, k / 18.0)
			# From up behind him, over the top, to the ground ahead.
			var turn := lerpf(-2.5, 0.62, along)
			var way := Vector2(cos(turn) * side, sin(turn))
			var thick: float = [30.0, 19.0, 8.0][layer] * sin(PI * clampf(k / 18.0, 0.02, 0.98)) * (1.0 - part * 0.7)
			outer.append(heart + way * 94.0)
			inner.append(heart + way * (94.0 - thick))
		for k in 18:
			var tone := Color(tint, tint.a * (1.0 - part) * (0.35 + 0.65 * k / 18.0))
			canvas.draw_line((outer[k] + inner[k]) * 0.5, (outer[k + 1] + inner[k + 1]) * 0.5, tone, maxf(outer[k].distance_to(inner[k]), 0.6))
	var hit := Vector2(position.x + side * 78.0, ground())
	draw_impact(canvas, hit, part, 62.0, 42.0, Color("6a5a9a"), Color(0.92, 0.6, 1.0), 16)


## Two swords' worth of him hang behind as he dashes.
func _draw_echoes(canvas: CanvasItem) -> void:
	var picture := {"sheet": &"mirror_knight_more", "frame": 1, "flips": true}
	for i in 4:
		var back := (i + 1) * 21.0 * minf(since(0.9, 0.2), 1.0)
		(canvas as EnemyArt)._picture(canvas, picture, position - Vector2(side * back, 0), side, Color(0.9, 0.5 + 0.1 * i, 1.8, 0.42 - 0.09 * i), false)


func _draw_rush(canvas: CanvasItem) -> void:
	var tip := mark(Vector2(-120, -58))
	FlowBlast.light(canvas, tip, 34.0, Color(0.95, 0.7, 1.0, 0.95))
	# Air splits around the point of the sword.
	for way: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		for k in 9:
			line.append(tip + Vector2(-side * k * 17.0, way * (3.0 + 5.2 * sqrt(k) * 2.6 + sin(clock * 40.0 + k) * 1.4)))
		canvas.draw_polyline(line, Color(1.0, 0.85, 1.0, 0.85), 2.2)
	for i in 12:
		var part := fposmod(clock * 4.0 + i * 0.381, 1.0)
		var y := -10.0 - 9.0 * (i * 5 % 12)
		var x := 60.0 - 210.0 * part
		canvas.draw_line(position + Vector2(side * x, y), position + Vector2(side * (x - 34.0), y), Color(0.95, 0.8, 1.0, 0.6 * sin(PI * part)), 1.4)
	for i in 14:
		# Sparks where his feet scrape the stone.
		var part := fposmod(clock * 3.6 + i * 0.29, 1.0)
		var spot := Vector2(position.x - side * (18.0 + 80.0 * part), ground() - 30.0 * fposmod(i * 0.47, 1.0) * 4.0 * part * (1.0 - part))
		canvas.draw_line(spot, spot + Vector2(side * 7.0 * (1.0 - part), 1.5), Color(1.0, 0.85, 0.45, 1.0 - part), 1.8)


## A wheel of signs turns behind him while he calls the stars down.
func _draw_wheel(canvas: CanvasItem, at: Vector2) -> void:
	var grown := clampf((clock - _pose_at) / 0.3, 0.0, 1.0)
	var size := 74.0 * (1.0 - pow(1.0 - grown, 3.0))
	FlowBlast.light(canvas, at, size * 1.35, Color(0.6, 0.25, 1.0, 0.55 * grown))
	for i in 2:
		canvas.draw_arc(at, size * (1.0 - 0.22 * i), 0.0, TAU, 60, Color(0.85, 0.6, 1.0, 0.8 * grown), 1.8)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0 + clock * (1.1 if act == &"stars" else 2.2))
		canvas.draw_line(at + way * size * 0.78, at + way * size * (1.12 if i % 3 == 0 else 1.0), Color(1.0, 0.85, 0.5, grown), 1.8)
		if i % 3 == 0:
			_draw_star(canvas, at + way * size * 1.2, 7.0 * grown)


func _draw_call(canvas: CanvasItem) -> void:
	var tip := mark(SWORD_UP)
	FlowBlast.light(canvas, tip, 30.0 + 8.0 * sin(clock * 23.0), Color(0.9, 0.6, 1.0, 0.9))
	draw_gather(canvas, tip, Color(1.0, 0.85, 1.0), 74.0, 16)
	_draw_star(canvas, tip, 17.0 + 5.0 * sin(clock * 19.0))
	var start := 0.9 if act == &"storm" else 0.7
	var gap := 0.5 if act == &"storm" else 0.4
	var count := 3 if act == &"storm" else 1 + phase
	if t >= start and t < start + gap * count:
		# Every volley leaves his mirror as a flash.
		var part := fposmod(t - start, gap) / gap
		var face_at := mark(FACES[6])
		FlowBlast.light(canvas, face_at, 60.0 * (1.0 - part) + 12.0, Color(1.0, 0.85, 1.0, 1.0 - part))
		canvas.draw_arc(face_at, 12.0 + 62.0 * sqrt(part), 0.0, TAU, 44, Color(1.0, 0.8, 1.0, 1.0 - part), 3.4 * (1.0 - part) + 0.4)
		_draw_star(canvas, face_at, 44.0 * (1.0 - part))


## A four-pointed glint.
func _draw_star(canvas: CanvasItem, at: Vector2, size: float) -> void:
	if size < 1.0:
		return
	for i in 4:
		var way := Vector2.from_angle(PI * 0.5 * i)
		var out := way.orthogonal() * size * 0.13
		canvas.draw_colored_polygon(PackedVector2Array([at + out, at + way * size, at - out]), Color(1, 1, 1, 0.95))


## Where he will be after `seconds`: a lunge can be seen coming.
func bot_ahead(seconds: float) -> Rect2:
	if act != &"lunge":
		return body()
	var then := t + seconds
	var run := maxf(minf(then, 1.5) - maxf(t, 0.9), 0.0)
	var x := clampf(position.x + side * 470.0 * run, arena.position.x + 70.0, arena.end.x - 70.0)
	var is_low := then >= 0.9 and then <= 1.5
	return Rect2(x - 50.0, position.y - 64.0, 100, 64) if is_low else Rect2(x - 46.0, position.y - 120.0, 92, 120)


func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + from * BOT_FAR
	var away := int(from)
	if x < arena.position.x + BOT_EDGE or x > arena.end.x - BOT_EDGE:
		# He is too tall to jump, except when he lunges.
		x = position.x - from * 170.0 if _lunge > 0.0 else clampf(x, arena.position.x + BOT_EDGE, arena.end.x - BOT_EDGE)
	return {"x": x, "attack": "tap", "face": -away if _is_bare else away}
