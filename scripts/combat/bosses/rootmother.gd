class_name Rootmother
extends Boss
## The jungle's boss. Living bark covers her heart. Only fire burns the bark away, and then everything hurts her
## until it has grown back. Her wings push Kelvin about, and her roots come up through the floor.

const BARK := 5.0
const OPEN_TIME := 6.5

var bark := BARK
var _open_left := 0.0
var _wind := 0.0


func _init() -> void:
	super()
	title = "THE ROOTMOTHER"
	max_health = 110.0
	box = Rect2(-46, -150, 92, 150)
	pause = 0.75
	stages = [0.66, 0.33]
	plans = [[&"roots", &"petals", &"gust", &"roots", &"seeds"], [&"petals", &"roots", &"seeds", &"gust", &"roots"], [&"gust", &"petals", &"roots", &"spiral", &"seeds", &"roots"]]


func reset() -> void:
	super()
	side = -1
	bark = BARK
	_open_left = 0.0
	_wind = 0.0


func is_open() -> bool:
	return _open_left > 0.0


func heart() -> Vector2:
	return position + Vector2(0, -117 if not is_open() else -92)


func new_phase() -> void:
	bark = BARK
	_open_left = 0.0
	pause = [0.75, 0.6, 0.45][phase - 1]


func takes(shot_element: StringName, kind: int) -> float:
	if is_open():
		return 1.0
	if shot_element == KelvinState.FIRE:
		bark -= 1.0 if kind != -1 else 0.7
		if bark <= 0.0:
			_open_left = OPEN_TIME
			field.room.thermal.flames.burst(heart(), 40, 260.0, 34.0)
			slam(heart())
		return 0.001
	return 0.0


func update(step: float, player: Player, combat: CombatField) -> void:
	if _open_left > 0.0:
		_open_left -= step
		if _open_left <= 0.0:
			bark = BARK
	super(step, player, combat)


func rest_step(_player: Player) -> void:
	pass


## Roots come up under him, and to both sides in later phases.
func roots(player: Player) -> void:
	if warn(0.4):
		return
	var index := beat(0.4, 0.55, 3 + phase)
	if index >= 0:
		var x := player.global_position.x + player.velocity.x * 0.25
		spout(x, 0.6, KelvinState.FLOW, 96.0)
		if phase > 1:
			spout(x + (90.0 if index % 2 == 0 else -90.0), 0.7, KelvinState.FLOW, 96.0)
	if t > 0.4 + 0.55 * (3 + phase) + 0.5:
		done()


## Slow petals that turn after him.
func petals(player: Player) -> void:
	if warn(0.7):
		return
	var index := beat(0.7, 0.22, 4 + phase * 2)
	if index >= 0:
		var way := Vector2.from_angle(-PI * 0.5 + (index - 3) * 0.55)
		var petal := field.threats.throw(heart() + way * 40.0, way * 150.0, KelvinState.FIRE if index % 3 == 0 else KelvinState.ICE, &"star", 6.0)
		petal.homing = 1.3
		petal.life = 4.2
	if t > 2.6:
		done()


## Her wings blow him toward the wall, with ice seeds on the wind.
func gust(player: Player) -> void:
	if warn(0.8):
		return
	var way := 1.0 if player.global_position.x > position.x else -1.0
	_wind = way
	if not player.is_dashing and not player.is_aiming_rebound:
		player.velocity.x += way * 900.0 * _step
	var index := beat(0.8, 0.26, 6)
	if index >= 0:
		field.threats.throw(Vector2(position.x + way * 60.0, ground() - 24.0 - (index % 3) * 46.0), Vector2(way * 270.0, 0), KelvinState.ICE, &"icicle", 6.0)
	if t > 2.7:
		_wind = 0.0
		done()


func seeds(player: Player) -> void:
	if warn(0.6):
		return
	var index := beat(0.6, 0.2, 6 + phase)
	if index >= 0:
		drop(arena.position.x + fposmod(player.global_position.x - arena.position.x + index * 143.0, arena.size.x), 0.6, KelvinState.ICE if index % 2 else KelvinState.FLOW, &"orb", 7.0)
	if t > 2.7:
		done()


func spiral(_player: Player) -> void:
	if warn(0.8):
		return
	var index := beat(0.8, 0.13, 20)
	if index >= 0:
		for i in 2:
			field.threats.throw(heart(), Vector2.from_angle(index * 0.42 + i * PI) * 145.0, KelvinState.ICE if i == 0 else KelvinState.FIRE, &"star", 5.0)
	if t > 3.8:
		done()


func look() -> Dictionary:
	var flap := sin(clock * (13.0 if act == &"gust" and warning <= 0.0 else 2.2)) * (0.05 if act == &"gust" else 0.02)
	return {"sheet": &"rootmother", "flips": false, "size": Vector2(1.0 + flap, (0.86 if is_open() else 1.0) - flap * 0.5 + 0.03 * warning),
			"at": Vector2(sin(clock * 60.0) * 1.5 * warning, 0), "tint": Color(1.25, 1.0, 0.9) if is_open() else Color.WHITE}


func draw_over(canvas: CanvasItem, time: float) -> void:
	var at := heart()
	if is_open():
		canvas.draw_circle(at, 26.0 + 4.0 * sin(time * 9.0), Color(0.6, 1.0, 1.0, 0.35))
		canvas.draw_arc(at, 30.0, -PI * 0.5, -PI * 0.5 + TAU * _open_left / OPEN_TIME, 40, Color.WHITE, 2.5)
		return
	# Woven bark over her heart. It thins out as it burns.
	var part := clampf(bark / BARK, 0.0, 1.0)
	for i in 6:
		var turn := i * PI / 6.0 + 0.2
		var way := Vector2.from_angle(turn) * 26.0
		var points := PackedVector2Array([at - way, at - way * 0.3 + way.orthogonal() * 0.25, at + way * 0.3 - way.orthogonal() * 0.25, at + way])
		canvas.draw_polyline(points, Color("1a1420"), 9.0 * part + 1.0)
		canvas.draw_polyline(points, Color("7a5a48").lerp(Color("ff9a3c"), 1.0 - part), 6.0 * part + 0.5)


func bot_plan(player: Player) -> Dictionary:
	if not is_open() and player.temperature.state() != KelvinState.FIRE:
		for one: ReboundField.Target in field.player.rebound_field.targets:
			if not one.is_shot and one.element == KelvinState.FIRE and one.rest <= 0.0:
				return {"x": one.position.x, "touch": one.position, "grab": true, "attack": ""}
	var from := 1.0 if player.global_position.x > position.x else -1.0
	return {"x": position.x + from * 150.0, "attack": "tap"}
