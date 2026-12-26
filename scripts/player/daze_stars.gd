class_name DazeStars
extends Node2D
## What shows that a plain hit has knocked Kelvin down: a flash where he was struck, dust as he skids, and stars around
## his head that go out one by one, so you can see when he will be up again. Visual only.

const COUNT := 4
const HEAD := Vector2(0, -44)
const ORBIT := Vector2(15, 4.5)
const FLASH_TIME := 0.16
const POP_TIME := 0.18
const GOLD := Color("ffe08a")
const EDGE := Color("3a1466")

var _player: Player
var _time := 0.0
var _flash := 0.0
var _struck := Vector2.ZERO
var _pops: Array[Dictionary] = []
var _lit := 0
var _owed := 0.0
var _dust := IceShards.new()


func setup(player: Player) -> void:
	_player = player
	_dust.palette = [Color("cbb8e8"), Color("a58fce"), Color("6f5aa0"), Color("3a2a66"), Color("efe4ff"), Color("d8c8f4"), Color("bfa9e6")]
	add_child(_dust)
	player.dazed.connect(func() -> void:
		_flash = FLASH_TIME
		_struck = player.shown_chest() + Vector2(player.facing * 8.0, 0)
		_lit = COUNT)
	player.respawned.connect(func() -> void:
		_lit = 0
		_pops.clear())


func _process(delta: float) -> void:
	if _player == null:
		return
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	var left := ceili(_player.daze_left() * COUNT)
	while _lit > left:
		_lit -= 1
		_pops.append({"at": _spot(_lit), "age": 0.0})
	for pop in _pops:
		pop.age += delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p.age < POP_TIME)
	if _player.is_dazed() and _player.is_on_floor() and absf(_player.velocity.x) > 25.0:
		_owed += delta * 45.0
		while _owed > 1.0:
			_owed -= 1.0
			_dust.puff(_player.shown_at() + Vector2(0, -1), 1, 40.0, 9.0)
	queue_redraw()


func _spot(i: int) -> Vector2:
	var turn := _time * 6.5 + TAU * i / COUNT
	# On the ground he sits lower than he stands.
	var low := 11.0 if _player.is_on_floor() else 4.0
	return _player.shown_at() + HEAD + Vector2(-_player.facing * 3.0, low) + Vector2.from_angle(turn) * ORBIT


func _draw() -> void:
	if _player == null:
		return
	if _flash > 0.0:
		var part := 1.0 - _flash / FLASH_TIME
		FlowBlast.light(self, _struck, 30.0 + 14.0 * part, Color(1.0, 0.92, 0.75, 0.8 * (1.0 - part)))
		if part < 0.9:
			for i in 7:
				var way := Vector2.from_angle(TAU * i / 7.0 + 0.3)
				var wide := way.orthogonal() * 3.4 * (1.0 - part)
				var far := (30.0 if i % 2 == 0 else 18.0) * (0.55 + part * 0.6)
				draw_colored_polygon(PackedVector2Array([_struck + wide, _struck + way * far, _struck - wide]), Color(1, 1, 1, 1.0 - part * part))
	if _player.is_dazed():
		for i in _lit:
			var near := sin(_time * 6.5 + TAU * i / COUNT) * 0.5 + 0.5
			_star(_spot(i), 3.6 + 1.8 * near, sin(_time * 5.0 + i) * 0.4, GOLD.lerp(Color.WHITE, near * 0.6), 0.6 + 0.4 * near)
	for pop in _pops:
		var part: float = pop.age / POP_TIME
		_star(pop.at + Vector2(0, -6.0 * part), 5.0 + 5.0 * sin(PI * minf(part + 0.15, 1.0)), part * 2.0, Color.WHITE, 1.0 - part)


func _star(at: Vector2, size: float, turn: float, color: Color, fade: float) -> void:
	for layer: Array in [[size + 1.5, EDGE], [size, color]]:
		var points := PackedVector2Array()
		for k in 10:
			points.append(at + Vector2.from_angle(turn - PI * 0.5 + TAU * k / 10.0) * layer[0] * (1.0 if k % 2 == 0 else 0.48))
		draw_colored_polygon(points, Color(layer[1], fade))
