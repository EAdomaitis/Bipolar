class_name EquinoxBackdrop
extends SceneryBackdrop
## The Equinox's scenery, where ice and fire are held in balance and it is coming apart. The moon has split and its
## halves pull at each other, snow falls in the night and embers rise in the dawn, loose stones hang on threads of
## light, and great scales tip with Kelvin's temperature: ice weighs down one side, fire the other. Pictures only.

const VIOLET := Color("b46bff")
const PALE := Color("f3e2ff")
const ICE := Color("a9e6ff")
const EMBER := Color("ff8a3c")

## Higher than the other worlds' skies, so the moon stands clear above the towers.
const SKY_LOWER := 46.0
const MOON := Vector2(418, 150)
const MOON_RADIUS := 78.0
## Where the moon's halves end inside their picture, at 2 pixels per game pixel.
const LEFT_HALF := Rect2(0, 0, 147, 312)
const RIGHT_HALF := Rect2(166, 0, 146, 312)
## How far each half rests from the crack, how far it wanders, and how far a hard hit pushes it.
const APART := 6.0
const WANDER := 3.5
const PUSH := 4.0
## The light in the crack takes a new shape this often.
const FLICKER := 14.0
const ARC_TIME := 0.32

const RUBBLE_CELL := Vector2(176, 140)
const RUBBLE_SPACING := 118.0
## Layers of loose stones, far to near: depth, size, height on screen, and tint.
const RUBBLE := [
	{"depth": 0.20, "size": 0.20, "high": 96.0, "low": 190.0, "tint": Color(0.46, 0.41, 0.56)},
	{"depth": 0.38, "size": 0.31, "high": 70.0, "low": 220.0, "tint": Color(0.56, 0.50, 0.64)},
]

## The scales hang in the fork at the top of each great pillar. Sizes are from the pillar's own top, in game pixels.
const SCALES := 0.40
const PIVOT := 68.0
const GEM_AT := 6.0
const GEM_SIZE := 0.30
## Where the pans hook onto the beam, from its middle, and the ring at the top of each pan, in picture pixels.
const HOOK := Vector2(418, 37)
const PAN_RING := 16.0
## The most the scales lean, with Kelvin at either end of the bar, and how far they rock by themselves.
const LEAN := 0.135
const ROCK := 0.030
const FLAKES := 46
const EMBERS := 40

var moon: Texture2D
var beam: Texture2D
var ice_pan: Texture2D
var fire_pan: Texture2D
var gem: Texture2D
var rubble: Texture2D
var center: Texture2D
var center_tint := Color.WHITE
## Whose temperature tips the scales. Menus have nobody, and there they only rock.
var player: Player

## Looked up instead of worked out, because the snow and stones ask hundreds of times a frame.
static var _numbers := _make_noise()

var _time := 0.0
var _lean := 0.0
var _lean_speed := 0.0
## The pans hang behind the beam's movement and swing on after it.
var _swing := 0.0
var _swing_speed := 0.0
var _arc_left := 0.0
var _arc_seed := 0
var _was_hit := false
var _flames := Flames.new()
## Fades all the fire together, since each flame's own color means something else.
var _far_fire := CanvasGroup.new()
var _fed := 0.0


func _ready() -> void:
	super()
	# Dim, so it never looks like fire Kelvin can use, and behind the mist, like the scales it belongs to.
	_far_fire.self_modulate = Color(0.52, 0.42, 0.50, 0.62)
	add_child(_far_fire)
	move_child(_far_fire, 0)
	_far_fire.add_child(_flames)
	# Ice is always on the left and fire on the right, like the scales.
	for prop in props:
		prop.flip = false


func _process(delta: float) -> void:
	super(delta)
	delta = minf(delta, 0.05)
	_time += delta
	var wanted := sin(_time * 0.62) * ROCK + sin(_time * 0.27 + 1.0) * ROCK * 0.5
	if player != null:
		wanted += clampf((player.temperature.step - Temperature.START) / 2.0, -1.0, 1.0) * LEAN
	var pull := (wanted - _lean) * 9.0 - _lean_speed * 1.9
	_lean_speed += pull * delta
	_lean += _lean_speed * delta
	_swing_speed += (-_swing * 14.0 - _swing_speed * 1.1 - pull * 1.6) * delta
	_swing += _swing_speed * delta

	var hit := _pulse()
	if hit > 0.55 and not _was_hit:
		_arc_left = ARC_TIME
		_arc_seed = randi() % 4096
	_was_hit = hit > 0.35
	_arc_left = maxf(_arc_left - delta, 0.0)
	_burn(delta)


func _pulse() -> float:
	return reactor.flow.pulse_at(reactor.flow.center.x) if reactor != null else 0.0


func _light() -> float:
	return reactor.flow.light_at(reactor.flow.center.x) if reactor != null else 0.4


func _sky_at() -> Vector2:
	var at := super()
	return Vector2(at.x, minf(at.y + SKY_LOWER, 0.0))


## The sky's own halo is left out: each half of the moon has its own.
func _draw_light(at: Vector2, glow: float, pulse: float) -> void:
	var middle := at + MOON
	var part := APART + sin(_time * 0.41) * WANDER + pulse * PUSH
	var lift := sin(_time * 0.29) * 3.0
	for side: int in [-1, 1]:
		var reach := MOON_RADIUS * (2.3 + pulse * 0.35)
		_glow(middle + Vector2(side * (34.0 + part), side * lift), reach, Color(ICE if side < 0 else EMBER, (0.20 + pulse * 0.16) * glow))
	_seam(at, glow, pulse)
	for side: int in [-1, 1]:
		var half := LEFT_HALF if side < 0 else RIGHT_HALF
		var from := Vector2(half.position.x * SCALE - MOON_RADIUS, -MOON_RADIUS)
		draw_set_transform(middle + Vector2(side * part, side * lift), side * (0.018 + 0.014 * sin(_time * 0.37)))
		draw_texture_rect_region(moon, Rect2(from, half.size * SCALE), half, Color(0.80, 0.82, 0.90) if side < 0 else Color(0.88, 0.76, 0.78))
	draw_set_transform(Vector2.ZERO)
	if _arc_left > 0.0:
		_arcs(middle, part, lift, glow)


## The light that holds the sky together. It is restless, and thick where the moon tears.
func _seam(at: Vector2, glow: float, pulse: float) -> void:
	var line := PackedVector2Array()
	var beat := floori(_time * FLICKER)
	var y := -8.0
	while y < 300.0:
		var near := clampf(1.0 - absf(y - at.y - MOON.y) / (MOON_RADIUS + 14.0), 0.0, 1.0)
		var slow := sin(y * 0.09 + _time * 0.8) * 2.2 * near
		line.append(Vector2(roundf(at.x + MOON.x + slow + (_noise(int(y) * 7 + beat * 131) - 0.5) * (1.2 + near * (5.0 + pulse * 6.0))), y))
		y += 7.0
	_glow(at + MOON, 92.0 + pulse * 34.0, Color(VIOLET, (0.34 + pulse * 0.30) * glow))
	draw_polyline(line, Color(VIOLET, (0.10 + pulse * 0.10) * glow), 9.0)
	draw_polyline(line, Color(VIOLET, (0.30 + pulse * 0.25) * glow), 4.0)
	draw_polyline(line, Color(PALE, (0.70 + pulse * 0.30) * glow), 1.0)


## Sparks that jump between the halves on a hard hit.
func _arcs(middle: Vector2, part: float, lift: float, glow: float) -> void:
	var left := _arc_left / ARC_TIME
	for i in 3:
		var y := lerpf(-54.0, 54.0, (i + _noise(_arc_seed + i)) / 3.0)
		var from := middle + Vector2(-part - 5.0 - _noise(_arc_seed + i * 5) * 22.0, y - lift)
		var to := middle + Vector2(part + 5.0 + _noise(_arc_seed + i * 9) * 22.0, y + lift + (_noise(_arc_seed + i * 3) - 0.5) * 24.0)
		var line := PackedVector2Array()
		for k in 7:
			var jag := (_noise(_arc_seed + i * 17 + k + floori(_time * 30.0) * 3) - 0.5) * 11.0
			line.append(from.lerp(to, k / 6.0) + Vector2(0, jag * sin(k / 6.0 * PI)))
		draw_polyline(line, Color(VIOLET, 0.45 * left * glow), 3.0)
		draw_polyline(line, Color(PALE, left * glow), 1.0)


## Between the sky and the towers: the far snow and embers. Between the towers and the pillars: loose stones.
func _draw_far(view: Vector2, _climb: float) -> void:
	_weather(view, 0.10, 0.7, 0.5, 0)


func _draw_near(view: Vector2, climb: float) -> void:
	for i in RUBBLE.size():
		_stones(RUBBLE[i], i, view, climb)


func _draw_front(view: Vector2, _climb: float) -> void:
	_weather(view, 0.42, 1.2, 0.85, 400)


## Stones that broke off and never fell. Every other one is tied to the next by a thread of light.
func _stones(layer: Dictionary, index: int, view: Vector2, climb: float) -> void:
	var first := floori(scroll.x * layer.depth / RUBBLE_SPACING) - 1
	for i in range(first, first + ceili(view.x / RUBBLE_SPACING) + 3):
		var at := _stone_at(layer, i, index, climb)
		if posmod(i, 3) == 0:
			_thread(at, _stone_at(layer, i + 1, index, climb), layer.size)
	for i in range(first, first + ceili(view.x / RUBBLE_SPACING) + 3):
		var own := i * 71 + index * 1009
		var turn := sin(_time * (0.22 + _noise(own + 4) * 0.25) + _noise(own + 5) * TAU) * 0.30
		var size: float = layer.size * lerpf(0.65, 1.25, _noise(own + 3))
		draw_set_transform(_stone_at(layer, i, index, climb), turn, Vector2(-size if _noise(own + 7) < 0.5 else size, size))
		draw_texture_rect_region(rubble, Rect2(-RUBBLE_CELL * 0.5, RUBBLE_CELL), Rect2(Vector2(RUBBLE_CELL.x * floori(_noise(own + 6) * 4.99), 0), RUBBLE_CELL), layer.tint)
	draw_set_transform(Vector2.ZERO)


func _stone_at(layer: Dictionary, i: int, index: int, climb: float) -> Vector2:
	var own := i * 71 + index * 1009
	var bob := sin(_time * (0.5 + _noise(own + 1) * 0.5) + _noise(own + 2) * TAU) * 5.0
	return Vector2((i + _noise(own) * 0.7) * RUBBLE_SPACING - scroll.x * layer.depth, lerpf(layer.high, layer.low, _noise(own + 8)) + bob + climb * layer.depth)


func _thread(from: Vector2, to: Vector2, size: float) -> void:
	var line := PackedVector2Array()
	var beat := floori(_time * FLICKER * 0.6)
	for k in 9:
		line.append(from.lerp(to, k / 8.0) + Vector2(0, sin(k / 8.0 * PI) * 9.0 + (_noise(beat * 37 + k * 11 + int(size * 100.0)) - 0.5) * 6.0 * sin(k / 8.0 * PI)))
	var light := _light()
	draw_polyline(line, Color(VIOLET, 0.28 * light), 3.0)
	draw_polyline(line, Color(VIOLET.lerp(PALE, 0.4), 0.75 * light), 1.0)


## Snow falls on the night's side of the crack and embers rise on the dawn's. Close to it, both turn violet.
func _weather(view: Vector2, depth: float, size: float, strength: float, seed_from: int) -> void:
	var crack := _sky_at().x + MOON.x
	for i in FLAKES + EMBERS:
		var is_ember := i >= FLAKES
		var own := seed_from + i * 13
		var speed := lerpf(12.0, 26.0, _noise(own)) * (1.3 if is_ember else 1.0) * size
		var y := fposmod(_noise(own + 1) * 400.0 + (-_time if is_ember else _time) * speed - scroll.y * depth, view.y + 20.0) - 10.0
		var x := fposmod(_noise(own + 2) * 700.0 + sin(_time * 0.8 + own) * 9.0 + (8.0 if is_ember else -6.0) * _time - scroll.x * depth, view.x + 20.0) - 10.0
		var side := (x - crack) if is_ember else (crack - x)
		var here := clampf(side / 60.0 + 0.35, 0.0, 1.0)
		if here <= 0.0:
			continue
		var color := VIOLET.lerp(EMBER if is_ember else Color("e6f7ff"), clampf(side / 90.0, 0.0, 1.0))
		var twinkle := 0.65 + 0.35 * sin(_time * lerpf(3.0, 7.0, _noise(own + 3)) + own) if is_ember else 0.85
		var wide := roundf(lerpf(1.0, 2.0, _noise(own + 4)) * size)
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(wide, wide)), Color(color, here * strength * twinkle))


func _draw_prop(prop: Dictionary, view: Vector2, climb: float) -> void:
	if prop.art != center:
		super(prop, view, climb)
		return
	var top := _pillar_top(prop, view, climb)
	var is_near := absf(top.x - view.x * 0.5) < view.x * 0.5 + 280.0
	if is_near:
		_draw_scales(top + Vector2(0, PIVOT * prop.scale), prop.scale)
	super(prop, view, climb)
	if is_near:
		_draw_gem(top + Vector2(0, GEM_AT), prop.scale)


func _pillar_top(prop: Dictionary, view: Vector2, climb: float) -> Vector2:
	var size: Vector2 = prop.art.get_size() * SCALE * prop.scale
	return Vector2(prop.x - scroll.x * prop.depth + size.x * 0.5, view.y - size.y + prop.base + climb * prop.depth)


func _draw_scales(at: Vector2, scaled: float) -> void:
	var size := SCALES * scaled
	for side: int in [-1, 1]:
		var pan := ice_pan if side < 0 else fire_pan
		var hook := _hook(at, side, size)
		# Cold sinks off one pan and heat stands over the other.
		var warm := 0.5 + 0.5 * clampf(_lean * side / LEAN, -1.0, 1.0)
		var glow := (0.10 + 0.16 * warm + _pulse() * 0.10) * (reactor.settings.glow if reactor != null else 1.0)
		_glow(hook + Vector2(0, (230.0 if side > 0 else 280.0) * size), 74.0 * scaled, Color(ICE if side < 0 else EMBER, glow))
		draw_set_transform(hook, _swing * 0.9 + _lean * 0.12, Vector2(size, size))
		draw_texture(pan, Vector2(-pan.get_width() * 0.5, -PAN_RING), center_tint)
		if side < 0:
			_cold(warm)
	draw_set_transform(at, _lean, Vector2(size, size))
	draw_texture(beam, -beam.get_size() * 0.5, center_tint)
	draw_set_transform(Vector2.ZERO)


## Mist spilling over the rim of the ice pan, in the pan's own space.
func _cold(strength: float) -> void:
	for i in 7:
		var part := fposmod(_time * 0.16 + i * 0.377, 1.0)
		var x := lerpf(-120.0, 120.0, _noise(i * 3 + 90)) * (1.0 + part * 0.25)
		var size := Vector2(120, 62) * (0.6 + part)
		draw_texture_rect(_halo, Rect2(Vector2(x, 225.0 + part * 120.0) - size * 0.5, size), false, Color(ICE, (0.10 + 0.14 * strength) * sin(part * PI)))


func _hook(at: Vector2, side: int, size: float) -> Vector2:
	return at + Vector2(HOOK.x * side, HOOK.y).rotated(_lean) * size


## The crystal between the horns: the balance itself. It leans with the scales and burns brighter on the beat.
## High up it sinks to where Kelvin walks and could pass for something to pick up, so it fades out on the way.
func _draw_gem(at: Vector2, scaled: float) -> void:
	var shown := clampf((130.0 - at.y) / 60.0, 0.0, 1.0)
	if shown <= 0.0:
		return
	var light := _light()
	var spot := at + Vector2(0, sin(_time * 1.1) * 3.5)
	_glow(spot, (54.0 + light * 22.0) * scaled, Color(VIOLET, (0.08 + light * 0.20) * shown))
	draw_set_transform(spot, _lean * 1.4, Vector2.ONE * GEM_SIZE * scaled)
	draw_texture(gem, -gem.get_size() * 0.5, Color(0.40, 0.36, 0.50).lerp(Color(0.78, 0.72, 0.88), clampf(light, 0.0, 1.0)) * Color(1, 1, 1, shown))
	draw_set_transform(Vector2.ZERO)


## Feeds the fire in every pan in view. Its node scrolls with the pillars, so flames stay where they were lit.
func _burn(delta: float) -> void:
	var view := get_viewport_rect().size
	var climb := maxf(ground_view - scroll.y, 0.0)
	_flames.visible = Options.switches.effects
	_flames.position = Vector2(-scroll.x * SceneryTheme.CENTER_DEPTH, climb * SceneryTheme.CENTER_DEPTH)
	_fed += delta * 26.0 * (0.8 + _pulse() * 1.2 + clampf(_lean / LEAN, 0.0, 1.0) * 0.8)
	var count := int(_fed)
	_fed -= count
	if not _flames.visible:
		return
	for prop in props:
		if prop.art != center:
			continue
		var top := _pillar_top(prop, view, climb)
		var hook := _hook(top + Vector2(0, PIVOT * prop.scale), 1, SCALES * prop.scale)
		if hook.x < -80.0 or hook.x > view.x + 80.0:
			continue
		for i in count:
			var bowl: Vector2 = Vector2(randf_range(-74.0, 74.0), 176.0).rotated(_swing * 0.9) * SCALES * prop.scale
			_flames.add(hook + bowl - _flames.position, Vector2(randf_range(-5, 5), -12.0), randf_range(0.35, 0.75), randf_range(15.0, 27.0), 70.0)


func _glow(at: Vector2, reach: float, color: Color) -> void:
	draw_texture_rect(_halo, Rect2(at - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, color)


static func _make_noise() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var made := PackedFloat32Array()
	for i in 4096:
		made.append(rng.randf())
	return made


## The same number from 0 to 1 for the same seed, every time.
static func _noise(from: int) -> float:
	return _numbers[from & 4095]
