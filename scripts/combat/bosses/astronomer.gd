class_name Astronomer
extends Boss
## The ruins' boss. Six hands move the sky for him, each with a pattern of its own. He floats, so he is only level with
## a shot at times. What he throws goes through the portals too, and comes back to him.

const HANDS := 6

var _hover := 0.0
var _slam_x := 0.0
var _reach := 1.0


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
	if t > 0.75 * count + 0.5:
		done()


func stream(player: Player) -> void:
	if warn(0.5):
		return
	var index := beat(0.5, 0.16, 8 + phase * 2)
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


func look() -> Dictionary:
	return {"sheet": &"astronomer", "flips": false, "size": Vector2(1.0 + 0.03 * warning, 1.0 + sin(clock * 1.7) * 0.012), "turn": sin(clock * 0.8) * 0.03}


func draw_over(canvas: CanvasItem, time: float) -> void:
	var sheet: Dictionary = EnemySheets.ALL[&"hand"]
	for i in HANDS:
		var turn := TAU * i / HANDS + time * 0.55
		var far := Vector2(112.0 + 10.0 * sin(time * 2.0 + i), 50.0)
		var at := position + Vector2(0, -88) + Vector2(cos(turn), sin(turn)) * far
		var way := -1.0 if at.x > position.x else 1.0
		canvas.draw_set_transform(at, sin(time * 2.0 + i) * 0.3, Vector2(-way, 1) * (0.5 + 0.06 * sin(turn)))
		canvas.draw_texture_rect_region(sheet.art, Rect2(-sheet.foot, sheet.cell), Rect2(Vector2.ZERO, sheet.cell), Color.WHITE.lerp(Color(1.7, 1.5, 1.2), warning))
	canvas.draw_set_transform(Vector2.ZERO)


func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	var x := position.x + from * 180.0
	if x < arena.position.x + 40.0 or x > arena.end.x - 40.0:
		x = position.x - from * 180.0
	return {"x": x, "attack": "tap"}
