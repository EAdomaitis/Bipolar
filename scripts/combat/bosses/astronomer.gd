class_name Astronomer
extends Boss
## The ruins' boss. Six hands move the sky for him, each with a pattern of its own. He floats, so he is only level with
## a shot at times. What he throws goes through the portals too, and comes back to him.

const HANDS := 6

var _hover := 0.0
var _slam_x := 0.0
## How wide the hands circle. Only for drawing.
var _reach := 1.0
## Where the hand that landed last came down.
var _struck_x := 0.0


func _init() -> void:
	super()
	title = "THE ASTRONOMER"
	max_health = 120.0
	box = Rect2(-44, -150, 88, 150)
	pause = 0.55
	stages = [0.7, 0.38]
	plans = [[&"rings", &"hands", &"stream", &"hands"], [&"spiral", &"hands", &"cross", &"stream", &"rings"], [&"hands", &"spiral", &"stream", &"cross", &"hands", &"rings"]]


func new_phase() -> void:
	pause = [0.55, 0.45, 0.3][phase - 1]


func _star(index: int) -> StringName:
	return KelvinState.ICE if index % 2 == 0 else KelvinState.FIRE


func eye() -> Vector2:
	return position + Vector2(0, -126)


func update(step: float, player: Player, combat: CombatField) -> void:
	super(step, player, combat)
	if not is_awake:
		return
	_hover = 14.0 + 26.0 * (0.5 + 0.5 * sin(clock * 0.9))
	position.y = ground() - _hover
	var frame := _frame()
	_reach = lerpf(_reach, 0.55 if frame == 1 else 1.3 if frame == 2 or frame == 6 else 1.0, minf(step * 9.0, 1.0))
	var wanted := middle() + sin(clock * 0.35) * arena.size.x * 0.27
	position.x = move_toward(position.x, wanted, 70.0 * step)


func rest_step(_player: Player) -> void:
	pass


## Whole rings, each turned a little so there is a new way through.
func rings(_player: Player) -> void:
	if warn(0.6):
		return
	var index := beat(0.6, 0.55, 2 + phase)
	if index >= 0:
		field.threats.ring(eye(), 10 + phase * 2, 125.0, index * 0.2, _star(index))
	if t > 0.9 + 0.55 * (2 + phase):
		done()


## Hands come down where he stands, one after another.
func hands(player: Player) -> void:
	var count := 2 + phase
	var index := beat(0.0, 0.75, count)
	if index >= 0:
		_slam_x = clampf(player.global_position.x + player.velocity.x * 0.2, arena.position.x + 24.0, arena.end.x - 24.0)
		field.warned.emit(Vector2(_slam_x, ground()))
		var fist := field.threats.throw(Vector2(_slam_x, arena.position.y + 30.0), Vector2(0, 640), KelvinState.FLOW, &"hand", 16.0)
		fist.delay = 0.55
		fist.life = 1.6
	for i in count:
		if once(0.75 * i + 0.98):
			slam(Vector2(_slam_x, ground()))
			_struck_x = _slam_x
	if t > 0.75 * count + 0.5:
		done()


func stream(player: Player) -> void:
	if warn(0.5):
		return
	var index := beat(0.5, 0.16, 8 + phase * 2)
	face(player)
	if index >= 0:
		aimed(player.chest(), eye(), 1, 0.0, 230.0, _star(index / 3), &"star", 6.0)
	if t > 2.9:
		done()


func spiral(_player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 0.11, 26)
	if index >= 0:
		for i in 1 + phase:
			field.threats.throw(eye(), Vector2.from_angle(index * 0.31 * (1 if _turn % 2 else -1) + TAU * i / (1 + phase)) * 135.0, _star(i), &"star", 5.0)
	if t > 3.9:
		done()


## Walls of stars from both sides with one gap.
func cross(_player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 1.0, 1 + int(phase > 2))
	if index >= 0:
		var gap := 1 + int(_rng.randi_range(0, 2))
		for way: int in [-1, 1]:
			for i in 6:
				if absi(i - gap) > 0 and not (i == gap + 1):
					field.threats.throw(Vector2(arena.get_center().x - way * (arena.size.x * 0.5 - 26.0), ground() - 14.0 - i * 26.0), Vector2(way * 170.0, 0), _star(int(way > 0)), &"star", 6.0)
	if t > 2.6:
		done()


## The drawing for this moment: 0 rest, 1 star drawn in, 2 sky open, 3 leaning into an order, then 4 a breath,
## 5 looking down, 6 spinning, 7 beaten.
func _frame() -> int:
	if is_gone:
		return 7
	match act:
		&"rings":
			return 1 if warning > 0.0 else 2 if t < 0.75 + 0.55 * (1 + phase) else 4
		&"hands":
			return 5 if t < 0.75 * (2 + phase) + 0.25 else 4
		&"stream":
			return 1 if warning > 0.0 and warning < 0.6 else 3 if t < 0.6 + 0.16 * (8 + phase * 2) else 4
		&"spiral":
			return 1 if warning > 0.0 else 6 if t < 3.6 else 4
		&"cross":
			return 1 if warning > 0.0 else 2 if fposmod(t - 0.7, 1.0) < 0.62 and t < 2.4 else 0
	return 0 if fposmod(clock, 2.0) < 1.0 else 4


## The star inside the globe in each drawing.
const STARS: Array[Vector2] = [Vector2(0, -129), Vector2(0, -111), Vector2(0, -135), Vector2(9, -137), Vector2(0, -130), Vector2(0, -88), Vector2(0, -138), Vector2(5, -86)]


func pictures() -> Array[StringName]:
	return [&"astronomer", &"astronomer_more", &"hand"]


func look() -> Dictionary:
	var frame := _frame()
	var picture := posed(&"astronomer" if frame < 4 else &"astronomer_more", frame % 4, 0.02 if frame == 0 or frame == 4 else 0.09, frame == 3)
	var sway := sin(clock * 1.7)
	picture.size += Vector2(-0.008, 0.014) * sway + Vector2(-0.05, 0.03) * warning
	picture["turn"] = sin(clock * 0.8) * 0.03
	if frame == 6:
		# The robe whips round: he flattens and swells as he turns.
		picture.size.x *= 0.90 + 0.12 * absf(cos(clock * 9.0))
		picture["turn"] = sin(clock * 9.0) * 0.035
	elif frame == 2:
		picture.size += Vector2(0.03, 0.0) * sin(clock * 11.0)
	return picture


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	_draw_sky(canvas)
	draw_smear(canvas, Color(1.2, 0.8, 1.7))
	# A soft shadow on the floor shows how high he floats.
	canvas.draw_set_transform(Vector2(position.x, ground() - 1.0), 0.0, Vector2(1.0, 0.09))
	canvas.draw_circle(Vector2.ZERO, 74.0 - _hover * 0.5, Color(0.04, 0.0, 0.12, 0.5))
	canvas.draw_set_transform(Vector2.ZERO)
	_draw_hands(canvas, false)


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var frame := _frame()
	var star: Vector2 = STARS[frame]
	var at := position + Vector2(star.x * (side if frame == 3 else 1), star.y)
	var beat := pow(maxf(sin(clock * 3.4), 0.0), 3.0)
	FlowBlast.light(canvas, at, 30.0 + 9.0 * beat + 22.0 * float(frame == 2 or frame == 6), Color(1.0, 0.88, 0.6, 0.65))
	# Stardust falls out of the hem of his robe.
	for i in 14:
		var part := fposmod(clock * 0.55 + i * 0.381, 1.0)
		var spot := position + Vector2(sin(i * 2.4) * 78.0 + sin(clock * 2.0 + i) * 7.0, -6.0 + 34.0 * part)
		canvas.draw_rect(Rect2(spot, Vector2.ONE * (2.4 - 1.6 * part)), Color(Color("ffe9a0") if i % 2 else Color("d79bff"), sin(PI * part)))
	if frame == 1:
		draw_gather(canvas, at, Color(1.0, 0.92, 0.7), 104.0, 22)
	match act:
		&"rings":
			_draw_pulse(canvas, at, 0.6, 0.55, 2 + phase)
		&"cross":
			_draw_pulse(canvas, at, 0.7, 1.0, 1 + int(phase > 2))
		&"stream":
			if warning <= 0.0 and frame == 3:
				_draw_beam(canvas, at)
		&"spiral":
			if frame == 6:
				_draw_whirl(canvas, at)
		&"hands":
			if frame == 5:
				# He watches through the floor: a cold light falls where he looks.
				canvas.draw_polygon(PackedVector2Array([at, Vector2(_slam_x - 20.0, ground()), Vector2(_slam_x + 20.0, ground())]), PackedColorArray([Color(1.0, 0.9, 0.6, 0.42), Color(1.0, 0.9, 0.6, 0.05), Color(1.0, 0.9, 0.6, 0.05)]))
				_draw_mark(canvas)
	_draw_hands(canvas, true)


## A chart of the sky turns behind him, and lights up when he uses it.
func _draw_sky(canvas: CanvasItem) -> void:
	var at := position + Vector2(0, -112)
	var strong := 0.30 + 0.5 * maxf(warning, float(_frame() in [2, 3, 5, 6]) * 0.8)
	for i in 3:
		var size := 74.0 + i * 24.0
		var turn: float = clock * [0.5, -0.32, 0.2][i]
		canvas.draw_arc(at, size, turn, turn + TAU * [0.72, 0.8, 0.62][i], 64, Color(1.0, 0.85, 0.5, strong * (1.0 - i * 0.2)), 1.5)
		var planet := at + Vector2.from_angle(turn) * size
		FlowBlast.light(canvas, planet, 12.0, Color(KelvinState.BRIGHT[_star(i)], strong + 0.2))
		canvas.draw_circle(planet, 3.6 - i * 0.6, KelvinState.BRIGHT[_star(i)])
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0 + clock * 0.2)
		canvas.draw_line(at + way * 122.0, at + way * (130.0 if i % 6 else 138.0), Color(1.0, 0.85, 0.5, strong * 0.8), 1.4)


func _draw_pulse(canvas: CanvasItem, at: Vector2, start: float, gap: float, count: int) -> void:
	if t < start or t >= start + gap * count:
		return
	var part := minf(fposmod(t - start, gap) / 0.5, 1.0)
	var tint: Color = KelvinState.BRIGHT[_star(int((t - start) / gap))]
	FlowBlast.light(canvas, at, 92.0 * (1.0 - part) + 10.0, Color(tint, 1.0 - part))
	for i in 2:
		canvas.draw_arc(at, 14.0 + (96.0 + 40.0 * i) * sqrt(part), 0.0, TAU, 60, Color(tint, (1.0 - part) * (1.0 - 0.4 * i)), 4.0 * (1.0 - part) + 0.5)
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0 + 0.1)
		var far := 24.0 + 90.0 * sqrt(part)
		canvas.draw_line(at + way * far, at + way * (far + 18.0 * (1.0 - part)), Color(1.0, 0.95, 0.85, 1.0 - part), 1.8)


func _draw_beam(canvas: CanvasItem, at: Vector2) -> void:
	var tint: Color = KelvinState.BRIGHT[_star(maxi(int((t - 0.5) / 0.16), 0) / 3)]
	var pop := fposmod(t - 0.5, 0.16) / 0.16
	FlowBlast.light(canvas, at, 50.0 - 18.0 * pop, Color(tint, 0.95))
	canvas.draw_arc(at, 10.0 + 24.0 * pop, 0.0, TAU, 30, Color(tint, 1.0 - pop), 2.6)
	var way := (field.player.chest() - at).normalized()
	for i in 5:
		var part := fposmod(clock * 3.0 + i * 0.2, 1.0)
		var spot := at + way * (18.0 + 74.0 * part)
		var out := way.orthogonal() * (12.0 - 7.0 * part)
		canvas.draw_polyline(PackedVector2Array([spot + out - way * 6.0, spot, spot - out - way * 6.0]), Color(tint, 1.0 - part), 1.8)


## Two arms of stars wind out of him.
func _draw_whirl(canvas: CanvasItem, at: Vector2) -> void:
	for arm in 3:
		var line := PackedVector2Array()
		var tints := PackedColorArray()
		for k in 16:
			var part := k / 15.0
			var turn := clock * 7.0 + TAU * arm / 3.0 - part * 3.4
			line.append(at + Vector2(cos(turn), sin(turn) * 0.8) * (14.0 + 98.0 * part))
			tints.append(Color(KelvinState.BRIGHT[_star(arm)], 0.85 * (1.0 - part)))
		canvas.draw_polyline_colors(line, tints, 3.0)
	for i in 18:
		var part := fposmod(clock * 1.3 + i * 0.381, 1.0)
		var way := Vector2.from_angle(i * 2.4 + part * 4.0)
		canvas.draw_rect(Rect2(at + way * (20.0 + 96.0 * part), Vector2.ONE * 3.0 * (1.0 - part)), Color(1.0, 0.92, 0.7, 1.0 - part))


## Where the next hand comes down, and what it does to the floor.
func _draw_mark(canvas: CanvasItem) -> void:
	var now := fposmod(t, 0.75)
	var at := Vector2(_slam_x, ground())
	if now < 0.55 and t < 0.75 * (2 + phase):
		var part := now / 0.55
		canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.16))
		canvas.draw_arc(Vector2.ZERO, 58.0 - 32.0 * part, 0.0, TAU, 40, Color(1.0, 0.9, 0.55, part), 9.0)
		for i in 4:
			var way := Vector2.from_angle(PI * 0.5 * i + part * 3.0)
			canvas.draw_line(way * (64.0 - 32.0 * part), way * (84.0 - 32.0 * part), Color(1.0, 0.95, 0.75, part), 9.0)
		canvas.draw_set_transform(Vector2.ZERO)
	# The last hand has already landed when the next one is called, so its dust stays where it fell.
	for i in 2 + phase:
		var land := since(0.75 * i + 0.98, 0.42)
		if land >= 0.0 and land < 1.0:
			draw_impact(canvas, Vector2(_struck_x, ground()), land, 74.0, 50.0, Color("5a4a92"), Color(1.0, 0.88, 0.5), 18)


## Six golden hands. They circle him, close in while he winds up, spread as he lets go, and point where he aims.
func _draw_hands(canvas: CanvasItem, is_front: bool) -> void:
	var sheet: Dictionary = EnemySheets.of(&"hand")
	var frame := _frame()
	for i in HANDS:
		var turn := TAU * i / HANDS + clock * 0.55 + (sin(clock * 9.0) * 0.12 if frame == 6 else 0.0)
		# The far half of the circle passes behind him.
		if (sin(turn) >= 0.0) != is_front:
			continue
		var far := Vector2(112.0 + 10.0 * sin(clock * 2.0 + i), 50.0) * _reach
		var at := position + Vector2(0, -88) + Vector2(cos(turn), sin(turn)) * far
		var way := -1.0 if at.x > position.x else 1.0
		var lean := sin(clock * 2.0 + i) * 0.3
		if frame == 5:
			lean = way * 0.9 + sin(clock * 14.0 + i) * 0.1
		elif frame == 2:
			lean = -way * 0.5
		var size := 0.5 + 0.08 * sin(turn)
		FlowBlast.light(canvas, at, 20.0 + 12.0 * warning, Color(1.0, 0.8, 0.35, 0.30 + 0.45 * warning))
		for k in 3:
			# Each one leaves a short trail of gold.
			var was := turn - 0.09 * (k + 1)
			canvas.draw_circle(position + Vector2(0, -88) + Vector2(cos(was), sin(was)) * far, 3.0 - k * 0.8, Color(1.0, 0.85, 0.45, 0.4 - 0.1 * k))
		canvas.draw_set_transform(at, lean, Vector2(-way, 1) * size)
		canvas.draw_texture_rect_region(sheet.art, Rect2(-sheet.foot, sheet.cell), Rect2(Vector2.ZERO, sheet.cell), Color.WHITE.lerp(Color(1.7, 1.5, 1.2), warning).darkened(0.0 if is_front else 0.3))
		canvas.draw_set_transform(Vector2.ZERO)


func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + from * 180.0
	if x < arena.position.x + 40.0 or x > arena.end.x - 40.0:
		x = position.x - from * 180.0
	return {"x": x, "attack": "tap"}
