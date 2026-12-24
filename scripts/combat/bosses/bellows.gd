class_name Bellows
extends Boss
## The volcano's mini-boss: a furnace with fists. His front is iron. Only the grate in his head is weak, and it is
## high up, so ride the steam and shoot in from the side. He leaps from wall to wall.

const HEAD := 100.0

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


func takes(_element: StringName, _kind: int) -> float:
	return 1.0 if hit_at.y < position.y - HEAD else 0.0


func rest_step(player: Player) -> void:
	face(player)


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


## Leaps to the other side of the room. Run under him.
func leap(_player: Player) -> void:
	if warn(0.85):
		_from = position.x
		_goal = arena.position.x + 180.0 if position.x > middle() else arena.end.x - 180.0
		return
	var part := minf((t - 0.85) / 1.05, 1.0)
	position = Vector2(lerpf(_from, _goal, part), ground() - 4.0 * 175.0 * part * (1.0 - part))
	if once(1.9):
		slam(Vector2(position.x, ground()))
		for way: int in [-1, 1]:
			field.threats.wave(Vector2(position.x + way * 70.0, ground()), way * 260.0, KelvinState.FIRE, 22.0)
	if t > 2.4:
		done()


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


func look() -> Dictionary:
	return {"sheet": &"bellows", "flips": false, "at": Vector2(sin(clock * 70.0) * 2.0 * warning, 0),
			"size": Vector2(1.0 + 0.05 * warning, 1.0 + sin(clock * 3.0) * 0.015 - (0.12 if act == &"leap" else 0.04) * warning), "tint": Color(1.35, 1.05, 0.9) if warning > 0.5 else Color.WHITE}


func draw_over(canvas: CanvasItem, time: float) -> void:
	# His weak spot shines.
	var at := position + Vector2(0, -128)
	canvas.draw_arc(at, 24.0 + 2.0 * sin(time * 6.0), 0, TAU, 28, Color(1.0, 0.95, 0.7, 0.75), 2.0)
	if flame.size.x <= 0.0:
		return
	for i in 26:
		var part := fposmod(i * 0.618 + time * 2.4, 1.0)
		var x := lerpf(flame.position.x if side > 0 else flame.end.x, flame.end.x if side > 0 else flame.position.x, part)
		canvas.draw_circle(Vector2(x, flame.get_center().y + sin(i * 5.1 + time * 20.0) * 9.0), 7.0 + 9.0 * part, Color(1.0, 0.85 - 0.55 * part, 0.25 * (1.0 - part), 0.55))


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
