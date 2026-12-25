class_name Gate
extends Piece
## {"box", "link"}. A barrier that opens while every switch with its link is on. With "boss", the number of a boss, it shuts
## while that boss fights, and "exit" keeps it shut until the boss falls. With "guards", a list of enemy
## numbers, it opens once those are beaten. It shows a slot for each switch, or a small picture of each enemy. "shut" makes it work the other way round.

const KEY_SLOT := 11.0
const FOE_SLOT := 13.0
const BOSS_SLOT := 16.0
## Seconds the light of a switch takes to reach its slot.
const FLIGHT := 0.22

var _box := Rect2()
var _body: StaticBody2D
var _guards: Array[int] = []
var is_open := false
var _fade := 1.0
## The slots stay a moment longer than the bars, so the last one is seen filling.
var _plate := 1.0
var _keys: Array[Piece] = []
var _filled: Array[float] = []


func build() -> void:
	_box = area("box")
	_body = solid(_box)
	if not data.has("boss"):
		_guards = guard_numbers(data)


## The numbers of the enemies that hold a gate shut, from its data.
static func guard_numbers(from: Dictionary) -> Array[int]:
	var found: Array[int] = []
	if from.has("boss"):
		found.append(maxi(int(from.boss), 0))
	var listed: Variant = from.get("guards")
	if listed is PackedFloat64Array and not from.has("boss"):
		for n: float in listed:
			found.append(int(n))
	return found


func start_over() -> void:
	var foes := _guarding()
	is_open = (data.has("boss") and data.get("exit", false) != true) or (not foes.is_empty() and foes.all(room.combat.is_beaten_guard))
	_fade = float(not is_open)
	_plate = _fade
	_filled.fill(0.0)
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
	var switches := _switches()
	var are_on: bool = not switches.is_empty() and switches.all(func(p: Piece) -> bool: return p.is_on)
	return are_on != (data.get("shut", false) == true)


## The switches that open it.
func _switches() -> Array[Piece]:
	return field.pieces.filter(func(p: Piece) -> bool: return p.link == link and link != "" and p != self and "is_on" in p)


func _guarding() -> Array[Enemy]:
	var enemies := room.combat.enemies
	var found: Array[Enemy] = []
	if data.has("boss"):
		found.append(enemies[clampi(int(number("boss", 0)), 0, enemies.size() - 1)])
	for i in _guards:
		if i < enemies.size():
			found.append(enemies[i])
	return found


func _process(delta: float) -> void:
	_fade = move_toward(_fade, 0.0 if is_open else 1.0, delta * 5.0)
	_plate = move_toward(_plate, 0.0 if is_open else 1.0, delta * (1.4 if is_open else 5.0))
	if _keys.is_empty() and _guards.is_empty() and not data.has("boss"):
		_keys = _switches()
		_filled.resize(_keys.size())
	for i in _keys.size():
		_filled[i] = move_toward(_filled[i], float(_keys[i].is_on), delta / FLIGHT)
	super(delta)


## Where each slot sits: in a row along the door, around its middle.
func _slots(count: int, radius: float) -> Array[Vector2]:
	var is_tall := _box.size.y >= _box.size.x
	var room_for := maxf(_box.size.x, _box.size.y) - 24.0
	var gap := minf(radius * 2.0 + 3.0, room_for / maxf(count, 1))
	var spots: Array[Vector2] = []
	for i in count:
		var far := (i - (count - 1) * 0.5) * gap
		spots.append(_box.get_center() + (Vector2(0, far) if is_tall else Vector2(far, 0)))
	return spots


func _draw() -> void:
	var foes := _guarding()
	GateArt.door(self, _box, GateArt.YELLOW if foes.is_empty() else GateArt.RED, _fade, time)
	if foes.is_empty():
		_draw_keys()
	else:
		_draw_foes(foes)


func _draw_keys() -> void:
	if _keys.is_empty():
		return
	# One that shuts again keeps showing how long is left.
	var is_timed := _keys.any(func(k: Piece) -> bool: return k.is_on and k.time_left() < 1.0)
	var fade := 1.0 if is_timed else _plate
	var spots := _slots(_keys.size(), KEY_SLOT)
	for i in _keys.size():
		var key := _keys[i]
		var shade: Color = key.color()
		if fade > 0.0 and not key.is_on:
			draw_dashed_line(spots[i], key.place(), Color(shade, 0.16 * fade), 1.0, 7.0)
	if fade > 0.0:
		GateArt.plate(self, spots, KEY_SLOT, GateArt.YELLOW, fade)
	for i in _keys.size():
		var key := _keys[i]
		var shade: Color = key.color()
		var there := smoothstep(0.75, 1.0, _filled[i])
		if fade > 0.0:
			draw_circle(spots[i], KEY_SLOT, Color(shade, 0.4 * there * fade))
			GateArt.gem(self, spots[i], KEY_SLOT * 0.78, Color(shade, fade), there)
			draw_arc(spots[i], KEY_SLOT, -PI * 0.5, -PI * 0.5 + TAU * (key.time_left() if key.is_on else 0.0), 28, Color(1, 1, 1, fade), 2.0)
		# The light of a switch flies to its slot.
		if key.is_on and _filled[i] < 1.0:
			var from: Vector2 = key.place()
			for step in 8:
				var far := clampf(_filled[i] - step * 0.05, 0.0, 1.0)
				draw_circle(from.lerp(spots[i], far), 5.0 - step * 0.5, Color(shade.lerp(Color.WHITE, 0.7 - step * 0.08), 0.9 - step * 0.1))


func _draw_foes(foes: Array[Enemy]) -> void:
	if _plate <= 0.0:
		return
	var is_boss := data.has("boss")
	var radius := BOSS_SLOT if is_boss else FOE_SLOT
	var spots := _slots(foes.size(), radius)
	for i in foes.size():
		if not foes[i].is_gone and not is_boss:
			draw_dashed_line(spots[i], foes[i].position, Color(GateArt.RED, 0.24), 1.5, 9.0)
	GateArt.plate(self, spots, radius, GateArt.RED, _plate)
	for i in foes.size():
		var is_beaten := foes[i].is_gone
		GateArt.portrait(self, foes[i], spots[i], radius * 1.7, Color(0.32, 0.3, 0.42, _plate) if is_beaten else Color(1.15, 1.15, 1.15, _plate))
		draw_arc(spots[i], radius, 0, TAU, 28, Color(GateArt.METAL_LIGHT if is_beaten else GateArt.RED, _plate), 1.5)
		if is_beaten:
			for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
				var arm := way * radius * 0.55
				draw_line(spots[i] - arm, spots[i] + arm, Color(GateArt.DARK, _plate), 4.5)
				draw_line(spots[i] - arm, spots[i] + arm, Color(1, 1, 1, _plate), 2.0)
