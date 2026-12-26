class_name SceneryBackdrop
extends Node2D
## Scenery behind the level: sky, then the middle distance, each scrolling at its own speed.
## Skies are darkened so Kelvin and anything glowing stand out.

const SCALE := 0.5
const SKY_DEPTH := 0.05

## Repeating strips in front of the sky, far to near:
## {"art": Texture2D, "depth": scroll speed, "base": bottom edge below the view, "tint": Color}
var strips: Array[Dictionary] = []
## Single pieces between the forest and the haze: {"art", "x": place along its layer, "depth", "tint",
## "scale", "flip"} plus "base" (bottom edge below the view) or "hang": true for the view's top.
var props: Array[Dictionary] = []
var sky: Texture2D
var sky_tint := Color.WHITE
## The sky's light: where it sits in the image, its size in game pixels, and its glow color.
var light_at := Vector2.ZERO
var light_radius := 60.0
var light_color := Color.WHITE
## Haze between the scenery and Kelvin, so his dark suit stands out.
var haze := Color.WHITE
var mist := 0.17
var scroll := Vector2.ZERO
## Camera height when Kelvin is at the bottom of the level.
var ground_view := 0.0
var reactor: MusicReactor
var _halo: GradientTexture2D
## Mist, drawn over the scenery.
var _air := ColorRect.new()
var _air_look := ShaderMaterial.new()


func _ready() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.75))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.36, Color(1, 1, 1, 0.42))
	_halo = GradientTexture2D.new()
	_halo.gradient = fade
	_halo.width = 256
	_halo.height = 256
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_air_look.shader = preload("res://scripts/effects/air.gdshader")
	_air_look.set_shader_parameter("mist_color", haze)
	_air_look.set_shader_parameter("mist", mist)
	_air.material = _air_look
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_air)


func _process(_delta: float) -> void:
	_air.visible = Options.switches.effects
	_air.size = get_viewport_rect().size
	_air_look.set_shader_parameter("size", _air.size)
	_air_look.set_shader_parameter("scroll", scroll.x * 0.6)
	queue_redraw()


func _sky_at() -> Vector2:
	var view := get_viewport_rect().size
	var size := sky.get_size() * SCALE
	return Vector2(-minf(scroll.x * SKY_DEPTH, size.x - view.x), minf(view.y - size.y + maxf(ground_view - scroll.y, 0.0) * 0.12, 0.0))


func _draw() -> void:
	var view := get_viewport_rect().size
	var climb := maxf(ground_view - scroll.y, 0.0)
	var size := sky.get_size() * SCALE
	var glow := 1.0
	var pulse := 0.0
	if reactor != null:
		glow = reactor.settings.glow
		pulse = reactor.flow.pulse_at(reactor.flow.center.x)
	var at := _sky_at()
	draw_texture_rect(sky, Rect2(at, size), false, sky_tint)
	# A level that runs left of its start pulls the sky's edge into view. A mirrored copy joins on without a seam.
	if at.x > 0.0:
		draw_set_transform(at, 0.0, Vector2(-1, 1))
		draw_texture_rect(sky, Rect2(Vector2.ZERO, size), false, sky_tint)
		draw_set_transform(Vector2.ZERO)
	_draw_light(at, glow, pulse)
	_draw_far(view, climb)
	for strip in strips:
		var width: float = strip.art.get_width() * SCALE
		var tall: float = strip.art.get_height() * SCALE
		var y: float = view.y - tall + strip.base + climb * strip.depth
		var x := -fposmod(scroll.x * strip.depth, width)
		while x < view.x:
			# A mirrored strip lets one picture stand in for two different layers.
			if strip.get("flip", false):
				draw_set_transform(Vector2(x + width, y), 0.0, Vector2(-1, 1))
				draw_texture_rect(strip.art, Rect2(0, 0, width, tall), false, strip.tint)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_texture_rect(strip.art, Rect2(x, y, width, tall), false, strip.tint)
			x += width
		if y + tall < view.y:
			draw_rect(Rect2(0, y + tall - 1.0, view.x, view.y), strip.get("below", Color("0c1626")))
	_draw_near(view, climb)
	for prop in props:
		_draw_prop(prop, view, climb)
	_draw_front(view, climb)
	var top := Color(haze, 0.05)
	var low := Color(haze, 0.30)
	draw_polygon(PackedVector2Array([Vector2(0, view.y * 0.35), Vector2(view.x, view.y * 0.35), view, Vector2(0, view.y)]),
			PackedColorArray([top, top, low, low]))


## The sky's light: a sun, a moon, or whatever a world has.
func _draw_light(at: Vector2, glow: float, pulse: float) -> void:
	var reach := light_radius * (2.8 + pulse * 0.55)
	draw_texture_rect(_halo, Rect2(at + light_at - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false,
			Color(light_color, minf((0.46 + pulse * 0.26) * glow, 1.0)))


## For worlds with more that moves: behind the strips, in front of them, and in front of the big pieces.
func _draw_far(_view: Vector2, _climb: float) -> void:
	pass


func _draw_near(_view: Vector2, _climb: float) -> void:
	pass


func _draw_front(_view: Vector2, _climb: float) -> void:
	pass


func _draw_prop(prop: Dictionary, view: Vector2, climb: float) -> void:
	var size: Vector2 = prop.art.get_size() * SCALE * prop.get("scale", 1.0)
	var x: float = prop.x - scroll.x * prop.depth
	if x > view.x or x + size.x < 0.0:
		return
	var y: float = 0.0 if prop.get("hang", false) else view.y - size.y + prop.base + climb * prop.depth
	var flip: bool = prop.get("flip", false)
	draw_set_transform(Vector2(x + (size.x if flip else 0.0), y), 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect(prop.art, Rect2(Vector2.ZERO, size), false, prop.tint)
	draw_set_transform(Vector2.ZERO)
