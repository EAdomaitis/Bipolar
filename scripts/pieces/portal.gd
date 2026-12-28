extends Piece
## {"a": middle, "a_way": the way out of it, "b", "b_way", "hue": number}. Whatever goes in one side comes out of
## the other, at the same speed: Kelvin, his shots, and what enemies throw. A shot goes through once, and the next
## portal swallows it, so two that face each other never keep it flying.

const WAYS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const LONG := 62.0
const DEEP := 9.0
const REST := 0.35
const SLOWEST := 200.0
## Coming out sideways and fast, he flies level for this long.
const FLIGHT := 0.34
const MOST_PASSES := 1

var ends: Array[Vector2] = []
var ways: Array[Vector2] = []
var _rest := 0.0
var _met := {}
var _pop := [0.0, 0.0]
## How far above a portal in the floor the ledge is that he drops from, or 0 when it is not one.
var _fall := 0.0


func build() -> void:
	ends = [point("a"), point("b")]
	ways = [WAYS.get(data.get("a_way", "left"), Vector2.LEFT), WAYS.get(data.get("b_way", "right"), Vector2.RIGHT)]

	_fall = _find_fall()


## A portal that lies in the floor has to be dropped into. He comes from the side away from the way out.
func _find_fall() -> float:
	if ways[0] != Vector2.UP or ways[1].y != 0.0 or data.has("boss"):
		return 0.0
	var side := signf(ends[1].x - ends[0].x)
	var found := 0.0
	for wall in room.level.solids:
		var edge := wall.end.x if side > 0.0 else wall.position.x
		var gap := (ends[0].x - edge) * side
		var high := ends[0].y - wall.position.y
		if gap > 0.0 and gap < 140.0 and high > 60.0 and high < 420.0:
			found = maxf(found, high)
	return found if found > 0.0 else 200.0


func start_over() -> void:
	_rest = 0.0
	_met.clear()


## A "small" one only lets shots through.
func long() -> float:
	return 34.0 if data.get("small", false) == true else LONG


## With "boss", the number of a boss, it is only there while that boss fights.
func is_open() -> bool:
	if not data.has("boss"):
		return true
	var enemies := room.combat.enemies
	var boss: Enemy = enemies[clampi(int(number("boss", 0)), 0, enemies.size() - 1)]
	return boss.is_awake and not boss.is_gone


func mouth(i: int) -> Rect2:
	var half := Vector2(DEEP, long() * 0.5) if ways[i].x != 0.0 else Vector2(long() * 0.5, DEEP)
	return Rect2(ends[i] - half, half * 2.0)


## Turns a direction from facing into one end to facing out of the other.
func turned(speed: Vector2, from: int) -> Vector2:
	return speed.rotated(ways[1 - from].angle() - (-ways[from]).angle())


func step(delta: float) -> void:
	if not is_open():
		return
	_rest -= delta
	for i in 2:
		_pop[i] = move_toward(_pop[i], 0.0, delta * 3.0)
	for key: Variant in _met.keys():
		_met[key] -= delta
		if _met[key] <= 0.0:
			_met.erase(key)
	for i in 2:
		var box := mouth(i)
		for shot in room.combat.shots:
			if not shot.is_over and not _met.has(shot) and box.grow(5.0).has_point(shot.position) and shot.way.dot(ways[i]) < 0.1:
				if shot.passes >= MOST_PASSES:
					room.combat.end_shot(shot, shot.position)
					_send(i)
					continue
				shot.passes += 1
				_met[shot] = 0.3
				shot.way = turned(shot.way, i).normalized()
				shot.position = ends[1 - i] + ways[1 - i] * 8.0 + _across(shot.position, i)
				_send(i)
		for threat in room.combat.threats.all:
			if not threat.is_over and not _met.has(threat) and box.has_point(threat.position) and threat.velocity.dot(ways[i]) < 0.0:
				if threat.passes >= MOST_PASSES:
					threat.is_over = true
					room.combat.threat_ended.emit(threat)
					_send(i)
					continue
				threat.passes += 1
				_met[threat] = 0.3
				threat.velocity = turned(threat.velocity, i)
				threat.position = ends[1 - i] + ways[1 - i] * 8.0 + _across(threat.position, i)
				_send(i)
		if _rest <= 0.0 and long() == LONG and not player.is_aiming_rebound and him().intersects(box):
			_rest = REST
			var out := ways[1 - i]
			var speed := turned(player.velocity, i)
			if speed.dot(out) < SLOWEST:
				speed += out * (SLOWEST - speed.dot(out))
			if out == Vector2.UP:
				speed.y = minf(speed.y, -430.0) # Enough to climb out.
			var at := ends[1 - i] + out * 20.0
			if out.x != 0.0:
				at.y += LONG * 0.5 - 2.0
				speed.y = minf(speed.y, 0.0)
			elif out == Vector2.DOWN:
				at.y += BODY.y
			player.carry_to(at, speed)
			if out.x != 0.0 and absf(speed.x) > 300.0:
				player.glide(FLIGHT)
			_send(i)
			field.went_through.emit(at)


func _send(i: int) -> void:
	_pop = [1.0, 1.0]
	if i >= 0:
		return


## Shots keep their place along the opening.
func _across(at: Vector2, i: int) -> Vector2:
	var side := ways[i].orthogonal()
	return -ways[1 - i].orthogonal() * clampf((at - ends[i]).dot(side), -LONG * 0.4, LONG * 0.4)


func _draw() -> void:
	if not is_open():
		return
	var tint := Color.from_hsv(fposmod(number("hue", 0.78), 1.0), 0.62, 1.0)
	if _fall > 0.0:
		_draw_drop(tint)
	for i in 2:
		draw_set_transform(ends[i], ways[i].angle())
		var tall: float = long() * 0.5 * (1.0 + _pop[i] * 0.12)
		for layer in 4:
			_oval(Vector2.ZERO, Vector2(16.0 - layer * 3.0, tall + 7.0 - layer * 3.0), Color(tint, 0.10 + layer * 0.03))
		_oval(Vector2.ZERO, Vector2(8, tall), Color("120a24"))
		for n in 5:
			var part := fposmod(time * 0.9 + n / 5.0, 1.0)
			_ring(Vector2(8, tall) * (1.0 - part), Color(tint.lightened(0.3), part * 0.8), 1.5)
		_ring(Vector2(8, tall), Color.WHITE.lerp(tint, 0.3), 2.5)
		if i == 0 and _fall > 0.0:
			continue
		# A small arrow shows which way is out.
		draw_polyline(PackedVector2Array([Vector2(16, -6), Vector2(22, 0), Vector2(16, 6)]), Color(tint.lightened(0.4), 0.5 + 0.4 * sin(time * 4.0)), 2.0)
	draw_set_transform(Vector2.ZERO)


## Light falls into a portal in the floor, and arrows in it show the way down. It starts above the ledge, so he sees it
## before he gets there, and pulls harder the closer he is.
func _draw_drop(tint: Color) -> void:
	var mouth_ := ends[0]
	var high := _fall + 62.0
	var top := mouth_.y - high
	var near := clampf(1.0 - absf(player.global_position.x - mouth_.x) / 420.0, 0.0, 1.0)
	var strong := 0.45 + 0.55 * near
	var bright := tint.lightened(0.45)
	for layer in 3:
		var low := 29.0 - layer * 8.0
		var wide := 44.0 - layer * 13.0
		draw_polygon(PackedVector2Array([Vector2(mouth_.x - wide, top), Vector2(mouth_.x + wide, top), Vector2(mouth_.x + low, mouth_.y), Vector2(mouth_.x - low, mouth_.y)]),
				PackedColorArray([Color(tint, 0.0), Color(tint, 0.0), Color(bright, 0.26 * strong), Color(bright, 0.26 * strong)]))
	# Streaks of light rush down and draw together at the mouth.
	for i in 22:
		var part := fposmod(time * (0.55 + 0.07 * (i % 4)) + i * 0.618, 1.0)
		var fallen := part * part
		var x := mouth_.x + sin(i * 2.4) * lerpf(40.0, 12.0, fallen)
		var y := lerpf(top, mouth_.y, fallen)
		draw_line(Vector2(x, y), Vector2(x, maxf(y - 6.0 - 30.0 * part, top)), Color(bright, sin(PI * part) * 0.8 * strong), 1.6)
	var count := maxi(int(high / 62.0), 3)
	for i in count:
		var part := fposmod(time * 0.5 + float(i) / count, 1.0)
		var at := Vector2(mouth_.x, lerpf(top + 6.0, mouth_.y - 12.0, part))
		var half := lerpf(21.0, 13.0, part)
		var seen := minf(sin(PI * part) * 1.7, 1.0) * strong
		var arrow := PackedVector2Array([at + Vector2(-half, -half * 0.62), at + Vector2(0, half * 0.3), at + Vector2(half, -half * 0.62), at + Vector2(half, -half * 0.12), at + Vector2(0, half * 0.86), at + Vector2(-half, -half * 0.12)])
		draw_colored_polygon(arrow, Color(bright.lerp(Color.WHITE, 0.45), seen))
		arrow.append(arrow[0])
		draw_polyline(arrow, Color(tint.darkened(0.65), seen * 0.9), 1.4)


func _oval(at: Vector2, half: Vector2, color_: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(at + Vector2(cos(TAU * i / 24.0) * half.x, sin(TAU * i / 24.0) * half.y))
	draw_colored_polygon(points, color_)


func _ring(half: Vector2, color_: Color, wide: float) -> void:
	if half.x < 0.6:
		return
	var points := PackedVector2Array()
	for i in 25:
		points.append(Vector2(cos(TAU * i / 24.0) * half.x, sin(TAU * i / 24.0) * half.y))
	draw_polyline(points, color_, wide)
