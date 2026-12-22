class_name WildsBackdrop
extends Node2D
## Luminous Wilds scenery behind the level: sky, then forest, each scrolling at its own speed.
## Darkened to twilight so Kelvin and anything glowing stand out.

const SKY := preload("res://art/sprites/wilds_sky.png")
const SCALE := 0.5
const SKY_DEPTH := 0.05
const TWILIGHT := Color(0.50, 0.44, 0.66)
## Where the sun sits in the sky image, in game pixels.
const SUN := Vector2(328, 286)
const SUN_RADIUS := 62.0

## Repeating strips in front of the sky, far to near:
## {"art": Texture2D, "depth": scroll speed, "base": bottom edge below the view, "tint": Color}
var strips: Array[Dictionary] = []
var scroll := Vector2.ZERO
## Camera height when Kelvin is at the bottom of the level.
var ground_view := 0.0
var reactor: MusicReactor
var _halo: GradientTexture2D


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


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var climb := maxf(ground_view - scroll.y, 0.0)
	var size := SKY.get_size() * SCALE
	var bass := 0.0
	var glow := 1.0
	if reactor != null:
		bass = reactor.bass * reactor.settings.reaction
		glow = reactor.settings.glow
	var at := Vector2(-minf(scroll.x * SKY_DEPTH, size.x - view.x), minf(view.y - size.y + climb * 0.12, 0.0))
	draw_texture_rect(SKY, Rect2(at, size), false, TWILIGHT)
	var reach := SUN_RADIUS * (2.7 + bass * 0.8)
	draw_texture_rect(_halo, Rect2(at + SUN - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false,
			Color(1.0, 0.70, 0.66, minf((0.42 + bass * 0.45) * glow, 1.0)))
	for strip in strips:
		var width: float = strip.art.get_width() * SCALE
		var tall: float = strip.art.get_height() * SCALE
		var y: float = view.y - tall + strip.base + climb * strip.depth
		var x := -fposmod(scroll.x * strip.depth, width)
		while x < view.x:
			draw_texture_rect(strip.art, Rect2(x, y, width, tall), false, strip.tint)
			x += width
		if y + tall < view.y:
			draw_rect(Rect2(0, y + tall - 1.0, view.x, view.y), strip.get("below", Color("0c1626")))
