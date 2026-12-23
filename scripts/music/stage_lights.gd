class_name StageLights
extends Node2D
## Glowing crystals, platform edges, floating lights and sparks that follow the music.
## Draws additively over the level. Pulses are soft, with no full-screen flashing.

const VIOLET := Color("9a5cff")
const CYAN := Color("4fd8f0")
const PINK := Color("ff6fd8")
const MAX_SPARKS := 220
const MOTES := 80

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
var _glow_texture: GradientTexture2D
var _motes: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _time := 0.0


func setup(data: LevelData, music: MusicReactor) -> void:
	level = data
	reactor = music
	reactor.beat.connect(_on_beat)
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


func pulse(value: float) -> float:
	return value * reactor.settings.reaction


func _view() -> Rect2:
	var to_world := get_canvas_transform().affine_inverse()
	return Rect2(to_world.origin, get_viewport_rect().size)


func _on_beat(strength: float) -> void:
	var amount := roundi(5.0 * strength * reactor.settings.particles * minf(reactor.settings.reaction, 1.0))
	var view := _view().grow(20.0)
	for crystal in level.crystals:
		if not view.has_point(crystal.at):
			continue
		for i in amount:
			if _sparks.size() >= MAX_SPARKS:
				return
			_sparks.append({"at": crystal.at + Vector2(randf_range(-6, 6), -crystal.size * 0.7),
					"velocity": Vector2(randf_range(-32, 32), randf_range(-85, -35)),
					"age": 0.0, "life": randf_range(0.6, 1.2), "color": _crystal_color(crystal)})


func _process(delta: float) -> void:
	if level == null:
		return
	_time += delta
	for spark in _sparks:
		spark.age += delta
		spark.velocity.y += 45.0 * delta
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
		_blob(player.chest(), 74.0, own, 0.30 * strength)
	for crystal in level.crystals:
		if view.grow(80.0).has_point(crystal.at):
			_draw_crystal(crystal, strength)
	for plant in plants:
		if view.grow(60.0).has_point(plant.at):
			var up := 20.0 if SceneryPlants.hangs(plant.kind) else -18.0
			_blob(plant.at + Vector2(0, up), 30.0 + pulse(reactor.mid) * 14.0, plant_lights[plant.kind], (0.10 + pulse(reactor.mid) * 0.30) * strength)
	for spark in _sparks:
		var fade: float = 1.0 - spark.age / spark.life
		_blob(spark.at, 7.0, spark.color, fade * 0.7 * strength)
		draw_rect(Rect2(spark.at, Vector2(1.5, 1.5)), Color(1, 0.95, 1, fade))


func _draw_edges(view: Rect2, strength: float) -> void:
	var level_glow := (0.10 + pulse(bass_level()) * 0.38) * strength
	for rect in level.solids:
		if rect.intersects(view):
			_edge(rect, edge_color, level_glow)
	var platform_glow := (0.12 + pulse(reactor.mid) * 0.42) * strength
	for rect in level.platforms:
		if rect.intersects(view):
			_edge(rect, platform_color, platform_glow)


func bass_level() -> float:
	return reactor.bass


func _edge(rect: Rect2, color: Color, alpha: float) -> void:
	var tall := 15.0
	var left := rect.position.x
	var right := rect.end.x
	var top := rect.position.y
	var solid := Color(color, minf(alpha, 0.85))
	var clear := Color(color, 0.0)
	draw_polygon(PackedVector2Array([Vector2(left, top - tall), Vector2(right, top - tall), Vector2(right, top), Vector2(left, top)]),
			PackedColorArray([clear, clear, solid, solid]))
	draw_rect(Rect2(left, top, right - left, 2), solid)


func _draw_motes(view: Rect2, strength: float) -> void:
	var count := mini(roundi(MOTES * reactor.settings.particles), _motes.size())
	var shine := 0.16 + pulse(reactor.high) * 0.5
	for i in count:
		var mote := _motes[i]
		var x := fposmod(mote.seed.x * view.size.x - view.position.x * mote.depth + sin(_time * 0.6 + i) * 9.0, view.size.x)
		var y := fposmod(mote.seed.y * view.size.y - view.position.y * mote.depth - _time * mote.speed, view.size.y)
		var twinkle := 0.65 + 0.35 * sin(_time * 1.7 + i * 2.1)
		_blob(view.position + Vector2(x, y), mote.size, mote_colors[mote.color], shine * twinkle * strength)


## Which of the three crystal colors to use. Matches the columns in the crystal art.
static func crystal_color_index(crystal: Dictionary) -> int:
	return int(crystal.at.x / 16.0) % 3


func _crystal_color(crystal: Dictionary) -> Color:
	return crystal_colors[crystal_color_index(crystal)]


func _draw_crystal(crystal: Dictionary, strength: float) -> void:
	var color := _crystal_color(crystal)
	var level_now := pulse(reactor.bass)
	var size: float = crystal.size
	var base: Vector2 = crystal.at
	_blob(base + Vector2(0, -size * 0.45), size * (2.0 + level_now * 0.9), color, (0.28 + level_now * 0.5) * strength)
	_blob(base + Vector2(0, -size * 0.6), size * 0.7, Color(1, 0.92, 1), (0.05 + level_now * 0.4) * strength)


func _blob(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	draw_texture_rect(_glow_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, Color(color, minf(alpha, 1.0)))
