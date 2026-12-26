class_name Bellows
extends Boss
## The volcano's mini-boss: a furnace with fists. His front is iron. Only the grate in his head is weak, and it is
## high up, so ride the steam and shoot in from the side. He leaps from wall to wall.

const HEAD := 100.0
## Kelvin may ride one jet of steam for this long. Then the furnace jumps on it.
const CAMP_TIME := 3.0

var _is_glowing := false


func _init() -> void:
	super()
	title = "THE BELLOWS"
	max_health = 84.0
	box = Rect2(-62, -146, 124, 146)
	pause = 0.8
	touch = KelvinState.FIRE
	stages = [0.5]
	plans = [[&"puff", &"stomp", &"leap", &"breath"], [&"puff", &"breath", &"leap", &"stomp", &"puff", &"stomp"]]


func reset() -> void:
	super()
	side = -1
	_camped = 0.0
	_is_hunting = false


func takes(_element: StringName, _kind: int) -> float:
	return 1.0 if hit_at.y < position.y - HEAD else 0.0


func update(step: float, player: Player, combat: CombatField) -> void:
	super(step, player, combat)
	var at := player.global_position
	if not is_awake or at.y > ground() - 50.0 or absf(at.x - _camp_x) > 40.0:
		_camp_x = at.x
		_camped = 0.0
	else:
		_camped += step


func rest_step(player: Player) -> void:
	face(player)
	if _camped > CAMP_TIME:
		_is_hunting = true
		begin(&"leap")


## Coals thrown in an arc.
func puff(player: Player) -> void:
	if warn(0.8):
		return
	var index := beat(0.8, 0.28, 3 + phase)
	if index >= 0:
		var from := position + Vector2(0, -150)
		var time := 1.0
		var goal := player.global_position + Vector2([0, 90, -90, 40, -40][index], -10)
		var coal := field.threats.throw(from, Vector2((goal.x - from.x) / time, (goal.y - from.y - 0.5 * 640.0 * time * time) / time), KelvinState.FIRE, &"orb", 8.0)
		coal.pull = 640.0
	if t > 2.4:
		done()


func stomp(_player: Player) -> void:
	if warn(0.75):
		return
	if once(0.75) or (phase > 1 and once(1.35)):
		slam(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			field.threats.wave(Vector2(position.x + way * 70.0, ground()), way * 300.0, KelvinState.FIRE, 26.0)
	if t > 1.9:
		done()


## Leaps to the other side of the room, or onto Kelvin's steam if he never leaves it. Run under him.
func leap(player: Player) -> void:
	if warn(0.85):
		_from = position.x
		_goal = arena.position.x + 180.0 if position.x > middle() else arena.end.x - 180.0
		if _is_hunting:
			_goal = clampf(player.global_position.x, arena.position.x + 66.0, arena.end.x - 66.0)
		return
	var part := minf((t - 0.85) / 1.05, 1.0)
	position = Vector2(lerpf(_from, _goal, part), ground() - 4.0 * 175.0 * part * (1.0 - part))
	if once(1.9):
		slam(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			field.threats.wave(Vector2(position.x + way * 70.0, ground()), way * 260.0, KelvinState.FIRE, 22.0)
	if t > 2.4:
		_is_hunting = false
		_camped = 0.0
		done()


var _camp_x := 0.0
var _camped := 0.0
var _is_hunting := false
var _goal := 0.0
var _from := 0.0


## Fire along the floor from his grate. Up on the steam is safe.
func breath(player: Player) -> void:
	if t < 0.05:
		face(player)
	if warn(1.0):
		return
	if t < 2.4:
		var far := minf((t - 1.0) * 520.0, 420.0)
		var from := position + Vector2(side * 56.0, -34)
		flame = Rect2(from, Vector2.ZERO).expand(from + Vector2(side * far, 0)).grow_individual(0, 13, 0, 16)
	else:
		flame = Rect2()
		done()


## His drawing for this moment: 0 rest, 1 breath in, 2 blast, 3 stamp, 4 crouched, 5 in the air, 6 grate open, 7 beaten.
func _frame() -> int:
	if is_gone:
		return 7
	match act:
		&"puff":
			if warning > 0.0:
				return 1
			var now := (t - 0.8) / 0.28
			# He swallows between one coal and the next.
			return (2 if fposmod(now, 1.0) < 0.6 else 1) if now < 3 + phase else 0
		&"stomp":
			if warning > 0.0 or phase > 1 and t > 1.08 and t < 1.35:
				return 3
			return 4 if t < 1.08 or phase > 1 and t < 1.68 else 0
		&"leap":
			if warning > 0.0:
				return 4
			return 5 if t < 1.9 else 4 if t < 2.2 else 0
		&"breath":
			return 1 if warning > 0.0 and warning < 0.7 else 6
	# At rest his chest fills and empties.
	return 0


func pictures() -> Array[StringName]:
	return [&"bellows", &"bellows_more"]


func look() -> Dictionary:
	var frame := _frame()
	var landed := frame == 4 and warning <= 0.0
	var picture := posed(&"bellows" if frame < 4 else &"bellows_more", frame % 4, 0.20 if landed else 0.11 if frame == 2 or frame == 3 else 0.07, true)
	var breath := sin(clock * 3.0) * 0.018
	picture.size += Vector2(breath * 0.6, breath)
	if frame == 1:
		# He swells with every bit of air he takes.
		picture.size += Vector2(0.09, 0.05) * warning
	elif frame == 4 and warning > 0.0:
		picture.size += Vector2(0.06, -0.10) * warning
	elif frame == 5:
		# He stretches on the way up and folds on the way down.
		picture.size += Vector2(-0.07, 0.10) * cos(clampf(since(0.85, 1.05), 0.0, 1.0) * PI)
		picture["turn"] = clampf((_goal - _from) / 300.0, -1.0, 1.0) * 0.10 * sin(TAU * clampf(since(0.85, 1.05), 0.0, 1.0))
	var shake := 2.0 * warning if warning > 0.0 else 1.4 if frame == 6 else 0.0
	picture["at"] = Vector2(sin(clock * 70.0) * shake, 0)
	return picture


## Where his eyes are in each drawing.
const EYES: Array[Vector2] = [Vector2(0, -127), Vector2(0, -138), Vector2(0, -130), Vector2(0, -128), Vector2(0, -102), Vector2(0, -98), Vector2(-28, -133), Vector2(0, -110)]


func draw_under(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	draw_smear(canvas, Color(1.6, 0.9, 0.5))
	if act == &"leap" and warning <= 0.0 and t < 1.9:
		# A trail of fire hangs where he flew, and his shadow shows where he lands.
		var part := since(0.85, 1.05)
		for i in 9:
			var was := part - 0.035 * (i + 1)
			if was > 0.0:
				var spot := Vector2(lerpf(_from, _goal, was), ground() - 4.0 * 175.0 * was * (1.0 - was) - 40.0)
				SteamVent.puff(canvas, i + int(clock * 12.0), spot, 46.0 - 3.6 * i, i * 1.3, Color(1.0, 0.65 - 0.05 * i, 0.15, 0.5 - 0.05 * i))
		var near := 0.35 + 0.65 * part
		canvas.draw_set_transform(Vector2(_goal, ground() - 2.0), 0.0, Vector2(1.0, 0.12))
		canvas.draw_circle(Vector2.ZERO, 74.0 * near, Color(0.05, 0.0, 0.05, 0.5 * near))
		canvas.draw_arc(Vector2.ZERO, 74.0 * near + 6.0, 0.0, TAU, 48, Color(1.0, 0.5, 0.15, 0.9 * near), 7.0)
		canvas.draw_set_transform(Vector2.ZERO)


func draw_over(canvas: CanvasItem, _time: float) -> void:
	if not is_awake:
		return
	var frame := _frame()
	var head := mark(EYES[frame])
	# His head is the weak spot, so two bright marks circle it wherever it goes.
	FlowBlast.light(canvas, head, 34.0 + 4.0 * sin(clock * 6.0), Color(1.0, 0.8, 0.35, 0.4))
	for i in 2:
		var turn := clock * 2.0 + PI * i
		canvas.draw_arc(head, 27.0 + 2.0 * sin(clock * 6.0), turn, turn + 1.9, 18, Color(1.0, 0.95, 0.7, 0.85), 2.0)
	_draw_embers(canvas, frame)
	match act:
		&"puff":
			_draw_blast(canvas, head + Vector2(0, 8))
		&"stomp":
			var foot := Vector2(position.x, ground())
			if warning > 0.0:
				draw_gather(canvas, mark(Vector2(22, -30)), Color(1.0, 0.55, 0.15), 48.0, 12)
			draw_impact(canvas, foot, since(0.75, 0.7), 205.0, 92.0, Color("6b3a38"), Color(1.0, 0.55, 0.12), 40)
			if phase > 1:
				draw_impact(canvas, foot, since(1.35, 0.7), 205.0, 92.0, Color("6b3a38"), Color(1.0, 0.55, 0.12), 40)
		&"leap":
			if warning > 0.0:
				# Steam squeezes out of his knees.
				for i in 8:
					var part := fposmod(clock * 1.9 + i * 0.381, 1.0)
					var way := -1.0 if i % 2 == 0 else 1.0
					SteamVent.puff(canvas, i, position + Vector2(way * (54.0 + 46.0 * part), -14.0 - 12.0 * part), 10.0 + 16.0 * part, i, Color(1.0, 0.93, 0.88, 0.75 * warning * (1.0 - part)))
			draw_impact(canvas, Vector2(_from, ground()), since(0.85, 0.5), 80.0, 34.0, Color("6b3a38"), Color(1.0, 0.55, 0.12), 14)
			draw_impact(canvas, Vector2(position.x, ground()), since(1.9, 0.75), 230.0, 116.0, Color("6b3a38"), Color(1.0, 0.55, 0.12), 48)
		&"breath":
			_draw_breath(canvas)


## He leaks fire all the time, and more of it the more he is hurt.
func _draw_embers(canvas: CanvasItem, frame: int) -> void:
	var hurt := 1.0 - clampf(health / max_health, 0.0, 1.0)
	for i in 6 + int(hurt * 12.0):
		var part := fposmod(clock * (0.7 + 0.1 * (i % 3)) + i * 0.381, 1.0)
		var spot := position + Vector2(sin(i * 2.4) * 62.0 + sin(clock * 3.0 + i) * 6.0, EYES[frame].y * (0.55 + 0.75 * part))
		canvas.draw_rect(Rect2(spot, Vector2.ONE * (2.6 - 1.8 * part)), Color(1.0, lerpf(0.9, 0.3, part), 0.2, 1.0 - part))
	if hurt > 0.5:
		for i in 6:
			var part := fposmod(clock * 0.8 + i * 0.29, 1.0)
			SteamVent.puff(canvas, i, position + Vector2(sin(i * 2.9) * 44.0 + 12.0 * part, -100.0 - 58.0 * part), 9.0 + 17.0 * part, i + part, Color(0.24, 0.16, 0.2, 0.5 * (1.0 - part)))


func _draw_blast(canvas: CanvasItem, mouth: Vector2) -> void:
	if warning > 0.0:
		draw_gather(canvas, mark(Vector2(0, -72)), Color(1.0, 0.65, 0.2), 88.0, 18)
		return
	var now := (t - 0.8) / 0.28
	if now >= 3 + phase:
		return
	var part := fposmod(now, 1.0)
	FlowBlast.light(canvas, mouth, 54.0 * (1.0 - part) + 12.0, Color(1.0, 0.75, 0.3, 1.0 - part))
	canvas.draw_arc(mouth + Vector2(0, -20.0 * part), 8.0 + 34.0 * part, PI, TAU, 28, Color(1.0, 0.9, 0.6, 1.0 - part), 3.5 * (1.0 - part) + 0.4)
	draw_tongue(canvas, mouth, mouth + Vector2(0, -58), 20.0, 9, 1.0 - part * 0.6)
	for i in 10:
		var way := Vector2.from_angle(-PI * 0.5 + (i - 4.5) * 0.2) * (34.0 + 9.0 * (i * 7 % 5)) * sqrt(part)
		canvas.draw_line(mouth + way, mouth + way * 0.8, Color(1.0, 0.85, 0.4, 1.0 - part), 2.4 * (1.0 - part) + 0.4)


## The grate swings open, and the furnace pours down and along the floor.
func _draw_breath(canvas: CanvasItem) -> void:
	var grate := mark(Vector2(-17, -70))
	if warning > 0.0:
		draw_gather(canvas, grate if warning >= 0.7 else mark(Vector2(0, -72)), Color(1.0, 0.65, 0.2), 80.0, 18)
		return
	if flame.size.x <= 0.0:
		return
	var way := float(side)
	var from := flame.position.x if side > 0 else flame.end.x
	var far := flame.size.x
	var line := flame.get_center().y
	var turn := Vector2(from + way * 14.0, line)
	FlowBlast.light(canvas, grate, 46.0 + 6.0 * sin(clock * 31.0), Color(1.0, 0.8, 0.4, 0.95))
	draw_tongue(canvas, grate, turn, 42.0, 18)
	# A long body of flame: dark red outside, white in the middle.
	for layer in 3:
		var count := int(far / [11.0, 12.0, 15.0][layer]) + 2
		for i in count:
			var part := fposmod(float(i) / count + clock * (1.5 + 0.35 * layer), 1.0)
			var spot := Vector2(from + way * far * part, line + sin(i * 3.7 + clock * 16.0) * [9.0, 6.0, 3.0][layer] - 5.0 * part)
			var size: float = [40.0, 29.0, 16.0][layer] * (0.75 + 0.45 * sin(PI * minf(part * 1.15, 1.0)))
			var color: Color = [Color(0.95, 0.22, 0.05, 0.6), Color(1.0, 0.55, 0.10, 0.75), Color(1.0, 0.94, 0.62, 0.9)][layer]
			SteamVent.puff(canvas, i + int(clock * 15.0), spot, size, i * 1.7, Color(color, color.a * (1.0 - pow(part, 5.0))))
	var tip := Vector2(from + way * far, line)
	FlowBlast.light(canvas, tip, 40.0, Color(1.0, 0.5, 0.1, 0.6))
	for i in int(far / 16.0):
		var part := fposmod(clock * 1.7 + i * 0.381, 1.0)
		var root := Vector2(from + way * far * fposmod(i * 0.618, 1.0), line - 6.0)
		canvas.draw_rect(Rect2(root + Vector2(way * 26.0 * part, -44.0 * part), Vector2.ONE * (2.8 - 1.8 * part)), Color(1.0, lerpf(0.9, 0.35, part), 0.2, 1.0 - part))
	# The floor glows under it.
	canvas.draw_rect(Rect2(flame.position.x, ground() - 2.0, far, 3.0), Color(1.0, 0.6, 0.2, 0.7 + 0.2 * sin(clock * 24.0)))


func bot_plan(player: Player) -> Dictionary:
	# The closest vent on this side of him that is not under him.
	var best := middle()
	var least := INF
	for piece in field.room.pieces.pieces:
		if piece.data.kind == "steam":
			var x: float = piece.point("at").x
			var far := absf(x - player.global_position.x)
			if absf(x - position.x) > 95.0 and (x > position.x) == (player.global_position.x > position.x) and far < least:
				least = far
				best = x
	if act == &"puff" and t > 0.7:
		return {"x": best + (110.0 if best < middle() else -110.0), "attack": ""}
	return {"x": best, "up": ground() - 108.0, "attack": "tap" if player.chest().y < position.y - HEAD else ""}
