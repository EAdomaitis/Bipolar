class_name StageLights
extends Node2D
## Glowing crystals, platform edges, floating lights and sparks that move with the song.
## Each reacts to its own part of the song: edges to the kick, crystals to bass, middle and bright
## sounds, floating lights to the highest. Draws additively over the level.

const VIOLET := Color("9a5cff")
const CYAN := Color("4fd8f0")
const PINK := Color("ff6fd8")
const MAX_SPARKS := 220
const MOTES := 80
const EDGE_STEP := 48.0
const EDGE_TALL := 15.0
## How much taller the light on an edge leaps on a hard hit.
const LEAP := 2.8
## The layer of the song each crystal color plays.
const CRYSTAL_PLAYS: Array[String] = ["bass", "middle", "bright"]
## Decorations only hint at light. Bright glows are for things Kelvin can use.
const PLANT_GLOW := 0.4
const CRYSTAL_GLOW := 0.4

var level: LevelData
var reactor: MusicReactor
## How strongly walking edges glow, from 0 to 1.
var edge_strength := 1.0
## Plants that give off light, from SceneryPlants. Empty in the plain look.
var plants: Array[Dictionary] = []
var plant_lights: Array = []
## Edge glow and floating lights. A world can use its own colors.
var edge_color := VIOLET
var platform_color := CYAN
var mote_colors: Array = [VIOLET, CYAN, PINK]
var crystal_colors: Array = [VIOLET, CYAN, PINK]
## Kelvin lights what is around him in his state's color. Null in the plain look.
var player: Player
## What Kelvin has woken. Null in the plain look.
var wakes: WakeField
var _glow_texture: GradientTexture2D
var _motes: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _time := 0.0
## How bright the song's highest sounds are, smoothed.
var _sparkle := 0.0


func setup(data: LevelData, music: MusicReactor) -> void:
	level = data
	reactor = music
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.32))
	_glow_texture = GradientTexture2D.new()
	_glow_texture.gradient = gradient
	_glow_texture.width = 64
	_glow_texture.height = 64
	_glow_texture.fill = GradientTexture2D.FILL_RADIAL
	_glow_texture.fill_from = Vector2(0.5, 0.5)
	_glow_texture.fill_to = Vector2(1.0, 0.5)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in MOTES * 2:
		_motes.append({"seed": Vector2(rng.randf(), rng.randf()), "speed": rng.randf_range(5.0, 16.0),
				"size": rng.randf_range(3.0, 9.0), "depth": rng.randf_range(0.5, 1.0),
				"color": rng.randi() % 3})


func follow(field: WakeField) -> void:
	wakes = field
	wakes.woke.connect(_release)


## 0 asleep to 1 awake for a crystal. They share the field with the plants, and come after them.
func _crystal_wake(index: int) -> float:
	return wakes.glow[plants.size() + index] if wakes != null else 0.3


## Something woke: it lets go of a few slow lights.
func _release(index: int) -> void:
	var is_plant := index < plants.size()
	var color: Color = plant_lights[plants[index].kind] if is_plant else _crystal_color(level.crystals[index - plants.size()])
	for i in roundi(6 * reactor.settings.particles):
		if _sparks.size() < MAX_SPARKS:
			_sparks.append({"at": wakes.points[index] + Vector2(randf_range(-10, 10), randf_range(-26, -6)),
					"velocity": Vector2(randf_range(-12, 12) + player.velocity.x * 0.10, randf_range(-30, -10)),
					"age": 0.0, "life": randf_range(1.6, 3.0), "color": color.lerp(Color.WHITE, 0.25), "phase": randf() * TAU})


func _view() -> Rect2:
	var to_world := get_canvas_transform().affine_inverse()
	return Rect2(to_world.origin, get_viewport_rect().size)


## Crystals give off lights as the music reaches them, a few at a time.
func _shed(delta: float) -> void:
	var view := _view().grow(20.0)
	for i in level.crystals.size():
		var crystal: Dictionary = level.crystals[i]
		if not view.has_point(crystal.at) or _sparks.size() >= MAX_SPARKS:
			continue
		var light := reactor.flow.light_at(crystal.at.x) + _crystal_wake(i) * 0.5
		if randf() < delta * light * light * 5.0 * reactor.settings.particles:
			_sparks.append({"at": crystal.at + Vector2(randf_range(-8, 8), -crystal.size * randf_range(0.3, 0.9)),
					"velocity": Vector2(randf_range(-10, 10), randf_range(-34, -14)),
					"age": 0.0, "life": randf_range(1.4, 2.6), "color": _crystal_color(crystal), "phase": randf() * TAU})


func _process(delta: float) -> void:
	if level == null:
		return
	_time += delta
	_sparkle = lerpf(_sparkle, reactor.ear.sparkle * reactor.settings.reaction, 1.0 - exp(-delta / 0.35))
	_shed(delta)
	for spark in _sparks:
		spark.age += delta
		# They drift upward and wander.
		spark.velocity.x += sin(_time * 1.9 + spark.phase) * 30.0 * delta
		spark.velocity *= exp(-0.5 * delta)
		spark.at += spark.velocity * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.age < s.life)
	queue_redraw()


func _draw() -> void:
	if level == null:
		return
	var strength := reactor.settings.glow
	var view := _view()
	_draw_edges(view, strength * edge_strength)
	_draw_motes(view, strength)
	if player != null and not player.is_out and Options.switches.effects:
		var own: Color = KelvinState.COLORS[player.temperature.state()]
		_blob(player.chest(), 74.0 + 16.0 * reactor.flow.pulse_at(player.global_position.x), own, (0.20 + 0.20 * reactor.flow.light_at(player.global_position.x)) * strength)
	_draw_trail(view, strength)
	for i in level.crystals.size():
		if view.grow(80.0).has_point(level.crystals[i].at):
			_draw_crystal(level.crystals[i], _crystal_wake(i), strength)
	for i in plants.size():
		var plant := plants[i]
		if view.grow(60.0).has_point(plant.at):
			var up := 20.0 if SceneryPlants.hangs(plant.kind) else -18.0
			var light := reactor.flow.light_at(plant.at.x)
			var awake := wakes.glow[i] if wakes != null else 0.0
			_blob(plant.at + Vector2(0, up), 26.0 + light * 8.0 + awake * 22.0, plant_lights[plant.kind], (light * 0.14 + awake * (0.32 + light * 0.20)) * strength * PLANT_GLOW)
	for spark in _sparks:
		var part: float = spark.age / spark.life
		var fade := sin(PI * sqrt(part))
		_blob(spark.at, 7.0, spark.color, fade * 0.7 * strength)
		draw_rect(Rect2(spark.at, Vector2(1.5, 1.5)), Color(1, 0.95, 1, fade))


## Light left where he ran, in the color of his state.
func _draw_trail(view: Rect2, strength: float) -> void:
	if wakes == null or not Options.switches.effects:
		return
	for spot in wakes.trail:
		if view.grow(30.0).has_point(spot.at):
			var left: float = 1.0 - spot.age / WakeField.TRAIL_LIFE
			var size := Vector2(26.0, 9.0) * (1.4 - left * 0.4)
			draw_texture_rect(_glow_texture, Rect2(spot.at - size, size * 2.0), false, Color(spot.color, 0.34 * left * left * strength))


func _draw_edges(view: Rect2, strength: float) -> void:
	for rect in level.solids:
		if rect.intersects(view):
			_edge(rect, view, edge_color, strength)
	for rect in level.platforms:
		if rect.intersects(view):
			_edge(rect, view, platform_color, strength * 1.15)


## Each part of an edge has its own light, so each hit can be seen rolling along the ground.
func _edge(rect: Rect2, view: Rect2, color: Color, strength: float) -> void:
	var left := maxf(rect.position.x, view.position.x - EDGE_STEP)
	var end := minf(rect.end.x, view.end.x + EDGE_STEP)
	if end - left < 1.0:
		return
	var top := rect.position.y
	var above := PackedVector2Array()
	var below := PackedVector2Array()
	var clear := PackedColorArray()
	var lit := PackedColorArray()
	var x := left
	while true:
		var pulse := reactor.flow.pulse_at(x)
		above.append(Vector2(x, top - EDGE_TALL * (0.7 + pulse * LEAP)))
		below.append(Vector2(x, top))
		clear.append(Color(color, 0.0))
		lit.append(Color(color, minf((0.05 + reactor.flow.light_at(x) * 0.16 + pulse * 1.5) * strength, 0.85)))
		if x >= end:
			break
		# The last piece may be a little longer, so none is ever too thin to draw.
		x = end if end - x < EDGE_STEP + 2.0 else x + EDGE_STEP
	for i in above.size() - 1:
		draw_polygon(PackedVector2Array([above[i], above[i + 1], below[i + 1], below[i]]), PackedColorArray([clear[i], clear[i + 1], lit[i + 1], lit[i]]))
	for i in below.size() - 1:
		var down := Vector2(0, 2)
		draw_polygon(PackedVector2Array([below[i], below[i + 1], below[i + 1] + down, below[i] + down]), PackedColorArray([lit[i], lit[i + 1], lit[i + 1], lit[i]]))


func _draw_motes(view: Rect2, strength: float) -> void:
	var count := mini(roundi(MOTES * reactor.settings.particles), _motes.size())
	var tick := reactor.hit("high")
	for i in count:
		var mote := _motes[i]
		var x := fposmod(mote.seed.x * view.size.x - view.position.x * mote.depth + sin(_time * 0.6 + i) * 9.0, view.size.x)
		var y := fposmod(mote.seed.y * view.size.y - view.position.y * mote.depth - _time * mote.speed, view.size.y)
		var twinkle := 0.65 + 0.35 * sin(_time * 1.7 + i * 2.1)
		var light := 0.08 + reactor.flow.light_at(view.position.x + x) * (0.34 + _sparkle * 0.22) + tick * 0.45
		_blob(view.position + Vector2(x, y), mote.size * (1.0 + tick * 0.5), mote_colors[mote.color], light * twinkle * strength)


## Which of the three crystal colors to use. Matches the columns in the crystal art.
static func crystal_color_index(crystal: Dictionary) -> int:
	return int(crystal.at.x / 16.0) % 3


func _crystal_color(crystal: Dictionary) -> Color:
	return crystal_colors[crystal_color_index(crystal)]


func _draw_crystal(crystal: Dictionary, awake: float, strength: float) -> void:
	var color := _crystal_color(crystal)
	var note := reactor.hit(CRYSTAL_PLAYS[crystal_color_index(crystal)])
	var light := reactor.flow.light_at(crystal.at.x) * 0.6 + note * 1.3
	var size: float = crystal.size
	strength *= CRYSTAL_GLOW
	var base: Vector2 = crystal.at
	_blob(base + Vector2(0, -size * 0.45), size * (1.8 + light * 0.5 + awake * 0.6), color, (0.14 + light * 0.34 + awake * 0.20) * strength)
	_blob(base + Vector2(0, -size * 0.6), size * 0.7, Color(1, 0.92, 1), (0.02 + light * 0.12 + awake * 0.10) * strength)


func _blob(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	draw_texture_rect(_glow_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, Color(color, minf(alpha, 1.0)))
