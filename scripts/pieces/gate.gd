extends Piece
## {"box", "link"}. A barrier that opens while every switch with its link is on. With "boss", the number of a boss, it shuts
## while that boss fights, and "exit" keeps it shut until the boss falls. With "guards", a list of enemy
## numbers, it opens once those are beaten. "shut" makes it work the other way round.

var _box := Rect2()
var _body: StaticBody2D
var _guards: Array[int] = []
var is_open := false
var _fade := 1.0


func build() -> void:
	_box = area("box")
	_body = solid(_box)
	var listed: Variant = data.get("guards")
	if listed is PackedFloat64Array:
		for n: float in listed:
			_guards.append(int(n))


func start_over() -> void:
	is_open = data.has("boss") and data.get("exit", false) != true
	_fade = float(not is_open)
	set_solid(_body, not is_open)


func step(_delta: float) -> void:
	var wanted := _wants_open()
	if wanted == is_open:
		return
	if not wanted and _box.grow(2.0).intersects(him()):
		return # Never closes on him.
	is_open = wanted
	set_solid(_body, not is_open)
	field.opened.emit(_box.get_center())


func _wants_open() -> bool:
	var enemies := room.combat.enemies
	if data.has("boss"):
		var boss: Enemy = enemies[clampi(int(number("boss", 0)), 0, enemies.size() - 1)]
		return boss.is_gone or (not boss.is_awake and data.get("exit", false) != true)
	if not _guards.is_empty():
		return _guards.all(func(i: int) -> bool: return i >= enemies.size() or enemies[i].is_gone)
	var switches := field.pieces.filter(func(p: Piece) -> bool: return p.link == link and p != self and "is_on" in p)
	var are_on: bool = not switches.is_empty() and switches.all(func(p: Piece) -> bool: return p.is_on)
	return are_on != (data.get("shut", false) == true)


func _process(delta: float) -> void:
	_fade = move_toward(_fade, 0.0 if is_open else 1.0, delta * 5.0)
	super(delta)


func _draw() -> void:
	var edge := Color("ffd27a") if _guards.is_empty() else Color("ff5fae")
	draw_rect(_box, Color(edge, 0.05 + 0.10 * (1.0 - _fade)), false, 1.0)
	if _fade <= 0.0:
		return
	draw_rect(_box, Color(0.09, 0.07, 0.18, 0.88 * _fade))
	var is_tall := _box.size.y >= _box.size.x
	var long := _box.size.y if is_tall else _box.size.x
	var at := 8.0
	while at < long:
		var spot := _box.position + (Vector2(_box.size.x * 0.5, at) if is_tall else Vector2(at, _box.size.y * 0.5))
		draw_circle(spot, 3.0 + sin(time * 5.0 + at * 0.1), Color(edge, 0.85 * _fade))
		at += 16.0
	draw_rect(_box, Color(edge, _fade), false, 2.0)
	if _guards.size() > 0:
		# Light runs from the gate to whoever still guards it.
		for i in _guards:
			if i < room.combat.enemies.size() and not room.combat.enemies[i].is_gone:
				draw_dashed_line(_box.get_center(), room.combat.enemies[i].position, Color(edge, 0.28), 1.5, 9.0)
