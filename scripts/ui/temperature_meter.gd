class_name TemperatureMeter
extends Node2D
## The temperature bar: a glass tube from frozen solid to overheated, with Kelvin's face riding on it.
## Ice or fire runs from Flow in the middle out to him. The crystal he is nearest to wakes up, and beats when he is
## about to die. Shows whatever step it is given. It holds no rules.

const ART := preload("res://art/sprites/thermal_meter.png")
const SHADER := preload("res://scripts/ui/temperature_tube.gdshader")
const FACES := {
	KelvinState.FLOW: preload("res://art/sprites/kelvin_idle.png"),
	KelvinState.ICE: preload("res://art/sprites/kelvin_idle_ice.png"),
	KelvinState.FIRE: preload("res://art/sprites/kelvin_idle_fire.png"),
}
## The middle of his head in the first idle picture. It sits exactly in the middle of the ring.
const FACE := Vector2(61.5, 24.5)
const SCALE := 0.4
## Where the five steps are, in pixels from the middle.
const STEPS := [-94.4, -46.8, 0.0, 47.2, 96.0]
const LINE_Y := 43.0
const TUBE := Vector2(174, 12)
## The parts of the picture this uses: each end with its ice or fire, each end's crystal, and the three rings.
const ENDS := [Rect2(22, 36, 110, 124), Rect2(506, 36, 112, 124)]
const CRYSTALS := [Rect2(61, 64, 47, 82), Rect2(537, 64, 47, 82)]
const RINGS := [Rect2(181, 85, 44, 44), Rect2(298, 85, 44, 44), Rect2(416, 85, 44, 44)]
const ART_MIDDLE := Vector2(320, 107)
## The marker springs into place: how hard, and how soon it settles.
const PULL := 260.0
const SETTLE := 21.0

## How the glass splits when Kelvin does: jagged lines from his marker, in pixels. The tube is 12 high.
const SPLITS := [[Vector2(0, 0), Vector2(16, -3), Vector2(24, 2), Vector2(37, -2), Vector2(49, 3), Vector2(66, -1)], [Vector2(0, 0), Vector2(-17, 2), Vector2(-27, -3), Vector2(-38, 1), Vector2(-54, -2)],
	[Vector2(24, 2), Vector2(29, 6)], [Vector2(37, -2), Vector2(33, -6)], [Vector2(-27, -3), Vector2(-31, -6)], [Vector2(-38, 1), Vector2(-42, 6)]]
## The same on his medallion, from where the blow landed.
const BLOW := Vector2(4, 3)
const FACE_SPLITS := [[Vector2(-3, -3), Vector2(-4, -8), Vector2(-9, -13)], [Vector2(3, -4), Vector2(2, -9), Vector2(5, -15)], [Vector2(5, 1), Vector2(9, -1)], [Vector2(1, 5), Vector2(3, 10)], [Vector2(-5, 2), Vector2(-9, 1), Vector2(-15, 5)]]

var step := 3
## Kelvin is cracked, so the bar is too. The states that would seal him call out until he reaches one.
var is_cracked := false:
	set(value):
		if value and not is_cracked:
			_struck = 1.0
			_shed(12, 90.0, 26.0)
		elif is_cracked and not value:
			_mend = 1.0
		is_cracked = value
var _split := 0.0
var _struck := 0.0
var _mend := 0.0
var _slivers := IceShards.new()
## How far a held dash is toward Flow State, from -1 to 1. The marker creeps to show it coming.
var lean := 0.0
var _shown := 3.0
var _speed := 0.0
var _bump := 0.0
var _time := 0.0
var _beat := 0.0
var _taken := 0.0
var _wave_from := 0.0
var _breath := [0.0, 0.0]
var _wisps := 0.0
var _rng := RandomNumberGenerator.new()
var _glass := ShaderMaterial.new()
var _tube := Node2D.new()
var _front := Node2D.new()
var _snow := Snowflakes.new()
var _fire := Flames.new()
var _violet := Flames.new()


func _init() -> void:
	_rng.seed = 5
	_glass.shader = SHADER
	_tube.material = _glass
	_tube.position.y = LINE_Y
	_violet.make_violet()
	_tube.draw.connect(func() -> void: _tube.draw_rect(Rect2(-TUBE * 0.5, TUBE), Color.WHITE))
	_front.draw.connect(_draw_front)
	_slivers.palette = CrackArt.glass(KelvinState.ICE)
	for layer: Node2D in [_tube, _fire, _violet, _snow, _front, _slivers]:
		add_child(layer)


## Shown when something other than the temperature took him.
var word := ""


func set_step(value: int) -> void:
	word = ""
	value = clampi(value, KelvinState.FROZEN, KelvinState.OVERHEATED)
	if value != step:
		_bump = 1.0
		_wave_from = _along(_shown)
		_burst(Vector2(_along(value), LINE_Y), value)
	step = value


## A second blow: all the glass goes.
func shatter() -> void:
	_struck = 1.0
	_shed(34, 150.0, TUBE.x)


func _shed(count: int, speed: float, wide: float) -> void:
	_slivers.chips(Vector2(_along(_shown), LINE_Y) if wide < TUBE.x else Vector2(0, LINE_Y), count, speed, 2.6, INF, Vector2(wide * 0.5, 5))


## How close he is to dying, from 0 (in Ice or Fire State, or between) to 1.
func danger() -> float:
	return clampf(absf(_shown - 3.0) - 1.0, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	delta = minf(delta, 0.05)
	var goal := clampf(step + lean, 1.0, 5.0)
	var was := _shown
	_speed += ((goal - _shown) * PULL - _speed * SETTLE) * delta
	_shown = clampf(_shown + _speed * delta, 1.0, 5.0)
	_bump = move_toward(_bump, 0.0, delta * 2.2)
	_struck = move_toward(_struck, 0.0, delta * 2.6)
	_mend = move_toward(_mend, 0.0, delta * 2.4)
	_split = move_toward(_split, float(is_cracked), delta * (9.0 if is_cracked else 2.4))
	# A blow rocks the whole bar.
	var rock := Vector2(sin(_time * 71.0), cos(_time * 57.0)) * _struck * _struck * 3.0
	_tube.position = Vector2(0, LINE_Y) + rock
	_front.position = rock
	var dead := step == KelvinState.FROZEN or step == KelvinState.OVERHEATED
	_taken = move_toward(_taken, float(dead), delta * (3.4 if dead else 5.0))
	# The heart beats faster the nearer he is to an end.
	_beat = fmod(_beat + delta * lerpf(1.1, 3.2, danger()), 1.0)
	for i in 2:
		var near := clampf((3.0 - _shown if i == 0 else _shown - 3.0), 0.0, 2.0) * 0.5
		_breath[i] = lerpf(_breath[i], near, 1.0 - exp(-8.0 * delta))
	_feed(delta, was)
	_glass.set_shader_parameter("marker", _along(_shown))
	_glass.set_shader_parameter("danger", danger())
	_glass.set_shader_parameter("taken", _taken)
	_glass.set_shader_parameter("wave", _bump * _bump)
	_glass.set_shader_parameter("wave_at", lerpf(_along(step), _wave_from, _bump * _bump))
	queue_redraw()
	_front.queue_redraw()


## Snow and fire at the ends, more as he comes near, and wisps off his marker while his energy runs out.
func _feed(delta: float, was: float) -> void:
	var cold: float = _breath[0]
	var hot: float = _breath[1]
	if _rng.randf() < delta * (1.5 + cold * 16.0 + _taken * 20.0 * float(step == KelvinState.FROZEN)):
		_snow.add(Vector2(STEPS[0] + _rng.randf_range(-16, 16), LINE_Y + _rng.randf_range(-18, 6)),
				Vector2(_rng.randf_range(-14, 14), -8), _rng.randf_range(0.7, 1.3), _rng.randf_range(5, 8 + cold * 5), 1.6, 18.0)
	if _rng.randf() < delta * (5.0 + hot * 32.0 + _taken * 30.0 * float(step == KelvinState.OVERHEATED)):
		_fire.add(Vector2(STEPS[4] + _rng.randf_range(-11, 11), LINE_Y + _rng.randf_range(-2, 10)),
				Vector2(_rng.randf_range(-12, 12), -16), _rng.randf_range(0.25, 0.5), _rng.randf_range(9, 13 + hot * 12), 90.0)
	if _taken > 0.0 and _rng.randf() < delta * 60.0:
		var at := Vector2(_rng.randf_range(-TUBE.x, TUBE.x) * 0.5, LINE_Y)
		if step == KelvinState.FROZEN:
			_snow.add(at, Vector2(0, -18), 0.8, _rng.randf_range(5, 10), 2.0, 20.0)
		elif step == KelvinState.OVERHEATED:
			_fire.add(at, Vector2(0, -20), 0.4, _rng.randf_range(10, 18), 100.0)
	# Only a slow slide toward Flow is energy running out. A quick one is a change, which has its own burst.
	var toward := absf(was - 3.0) - absf(_shown - 3.0)
	if step in [2, 4] and toward > 0.0 and absf(lean) > 0.02 and _bump < 0.3:
		_wisps += delta * 26.0
		while _wisps > 1.0:
			_wisps -= 1.0
			var from := Vector2(_along(_shown), LINE_Y + _rng.randf_range(-7, 7))
			var home := -signf(from.x) * _rng.randf_range(60, 110)
			_violet.add(from, Vector2(home, _rng.randf_range(-20, 10)), 0.35, _rng.randf_range(6, 10), 30.0)


func _burst(at: Vector2, value: int) -> void:
	if value < 3:
		_snow.burst(at, 12, 95.0, 9.0)
		_snow.bloom(at, 58.0)
	elif value > 3:
		_fire.burst(at, 16, 105.0, 17.0)
	else:
		_violet.burst(at, 14, 95.0, 15.0)


func _along(place: float) -> float:
	var low := clampi(int(place), 1, 4)
	return lerpf(STEPS[low - 1], STEPS[low], place - low)


## A heartbeat: two quick knocks, then rest.
func _knock() -> float:
	return maxf(exp(-pow((_beat - 0.10) * 16.0, 2.0)), 0.7 * exp(-pow((_beat - 0.32) * 16.0, 2.0)))


## A piece of the picture, in its own place, grown around `pivot`.
func _part(canvas: CanvasItem, from: Rect2, pivot: Vector2, grow: float, tint: Color) -> void:
	var at := Vector2(0, LINE_Y) + (pivot - ART_MIDDLE) * SCALE
	canvas.draw_texture_rect_region(ART, Rect2(at + (from.position - pivot) * SCALE * grow, from.size * SCALE * grow), from, tint)


## Behind the tube: the two ends. The far one sleeps.
func _draw() -> void:
	for i in 2:
		var awake: float = _breath[i]
		var middle := Vector2(84.0 if i == 0 else 560.0, 107.0)
		var at := Vector2(STEPS[i * 4], LINE_Y)
		var color: Color = KelvinState.COLORS[KelvinState.ICE if i == 0 else KelvinState.FIRE]
		var knock := _knock() * danger() * float(awake > 0.4)
		FlowBlast.light(self, at, 34.0 + awake * 26.0 + knock * 14.0, Color(color, 0.25 + awake * 0.45 + knock * 0.3))
		var grow := 0.92 + awake * 0.22 + sin(_time * (1.7 + i) + i * 2.0) * 0.025 + knock * 0.16
		_part(self, ENDS[i], middle, grow, Color.WHITE.darkened(0.30 * (1.0 - awake)))


## In front of it: the crystals, the rings he can stop at, his face and the name of his state.
func _draw_front() -> void:
	var state := KelvinState.at_step(step)
	var dead := step == KelvinState.FROZEN or step == KelvinState.OVERHEATED
	var knock := _knock() * danger()
	for i in 2:
		var awake: float = _breath[i]
		_part(_front, CRYSTALS[i], CRYSTALS[i].get_center(), 0.96 + awake * 0.2 + knock * 0.16 * float(awake > 0.4), Color.WHITE.lerp(Color(1.5, 1.5, 1.5), knock * awake))
	for i in 3:
		var near := clampf(1.0 - absf(_shown - (i + 2)), 0.0, 1.0)
		# While he is cracked, the places that would seal him call out.
		var call := _split * (1.0 - near) * (0.5 + 0.5 * sin(_time * 7.0)) if is_cracked else 0.0
		if call > 0.0:
			FlowBlast.light(_front, Vector2(STEPS[i + 1], LINE_Y), 20.0 + 6.0 * call, Color(KelvinState.COLORS[KelvinState.at_step(i + 2)], 0.75 * call))
		_part(_front, RINGS[i], RINGS[i].get_center(), 0.95 + near * 0.3 + call * 0.22, Color.WHITE.darkened(0.25 * (1.0 - near) * (1.0 - call)))
	var at := Vector2(_along(_shown), LINE_Y)
	var color: Color = KelvinState.COLORS[state]
	var bright: Color = KelvinState.BRIGHT[state]
	var size := 1.0 + _bump * 0.35 + knock * 0.12
	if _bump > 0.0:
		# Rays thrown out of the medallion, no plain rings.
		for ray in 8:
			var way := Vector2.from_angle(TAU * ray / 8.0 + 0.4)
			var out := way.orthogonal() * 2.2 * _bump
			var far := 13.0 + (24.0 if ray % 2 == 0 else 14.0) * (1.0 - _bump * _bump)
			if out.length() > 0.3:
				_front.draw_colored_polygon(PackedVector2Array([at + way * 9.0 + out, at + way * far, at + way * 9.0 - out]), Color(bright, _bump))
	FlowBlast.light(_front, at, 23.0 * size, Color(color, 0.6 + knock * 0.4))
	_front.draw_circle(at, 12.5 * size, Color("0d0720"))
	_front.draw_circle(at, 11.0 * size, Color(color.darkened(0.62), 1.0))
	var tint := Color.WHITE.lerp(Color(2.2, 2.2, 2.2), maxf(_bump - 0.6, 0.0) * 2.0)
	if dead:
		tint = Color(0.75, 0.95, 1.35) if step == KelvinState.FROZEN else Color(1.5, 0.62, 0.45)
	# His picture is cut to the ring, at half its size.
	var art: Texture2D = FACES[state]
	var middle := FACE + Vector2(0, sin(_time * 2.6) * 0.5)
	var edge := PackedVector2Array()
	var spots := PackedVector2Array()
	for i in 32:
		var way := Vector2.from_angle(TAU * i / 32.0)
		edge.append(at + way * 11.4 * size)
		spots.append((middle + way * 22.8) / art.get_size())
	_front.draw_colored_polygon(edge, tint, spots, art)
	_front.draw_arc(at, 11.8 * size, 0.0, TAU, 40, bright.lerp(Color.WHITE, maxf(_bump, knock)), 1.5)
	# A glint runs around the ring.
	_front.draw_arc(at, 11.8 * size, _time * 2.4, _time * 2.4 + 0.9, 10, Color.WHITE, 2.0)
	if _split > 0.0:
		_draw_splits(at, size, state)
	var label: String = KelvinState.LABELS[state]
	if dead:
		label = word if word != "" else "FROZEN SOLID" if step == KelvinState.FROZEN else "OVERHEATED"
	var letter := 1.5 + _bump * 0.4
	var place := Vector2(-PixelLetters.width(label, letter) * 0.5, 66.0)
	PixelLetters.draw(_front, label, place + Vector2(1, 1), letter, Color("0d0720"))
	PixelLetters.draw(_front, label, place, letter, bright.lerp(Color.WHITE, _bump))


## Cracks across the tube and over his face: dark depth with a bright edge, and light in them that beats.
func _draw_splits(at: Vector2, size: float, state: StringName) -> void:
	var beat := pow(0.5 + 0.5 * sin(_time * 6.0), 2.0)
	var bright: Color = KelvinState.BRIGHT[state].lerp(Color.WHITE, 0.3 + 0.7 * maxf(_struck, _mend))
	var fade := _split if not is_cracked else 1.0
	for line: Array in SPLITS:
		_draw_split(line, at, 1.0, Rect2(-TUBE.x * 0.5 + 1.0, LINE_Y - 5.5, TUBE.x - 2.0, 11.0), bright, fade, 1.0 + 0.4 * beat)
	# The medallion hides where they start.
	for line: Array in FACE_SPLITS:
		_draw_split([Vector2.ZERO] + line, at + BLOW * size, size, Rect2(at - Vector2.ONE * 15.0 * size, Vector2.ONE * 30.0 * size), bright, fade * 0.9, 0.7 + 0.3 * beat)
	FlowBlast.light(_front, at + BLOW * size, 6.0 + 3.0 * beat + 16.0 * _struck, Color(bright, (0.55 + 0.35 * beat) * fade))
	for i in 5:
		var way := Vector2.from_angle(TAU * i / 5.0 + 0.6)
		_front.draw_line(at + BLOW * size, at + BLOW * size + way * (2.5 + beat), Color(Color.WHITE, fade), 1.0)


func _draw_split(line: Array, from: Vector2, size: float, inside: Rect2, color: Color, fade: float, wide: float) -> void:
	var shown := (line.size() - 1) * _split if is_cracked else float(line.size() - 1)
	for i in line.size() - 1:
		if shown <= i:
			return
		var a: Vector2 = from + line[i] * size
		var b: Vector2 = from + line[i + 1] * size
		if not inside.has_point(a):
			return
		b = b.clamp(inside.position, inside.end)
		var thin := 1.0 - 0.55 * i / maxf(line.size() - 1, 1.0)
		_front.draw_line(a, b, Color(0.03, 0.01, 0.08, fade), (wide + 1.2) * thin)
		_front.draw_line(a, b, Color(color, fade), wide * thin)
