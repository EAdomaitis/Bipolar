class_name ScenePolish
extends Node2D
## The shine on a dressed level: ground and water mirror what stands on them, and bright things glow.
## Drawn after the level and Kelvin. Pictures only. Turned off in Settings on slow computers.

const REFLECTION := preload("res://scripts/effects/reflection.gdshader")
const FINISH := preload("res://scripts/effects/finish.gdshader")
const GROUND_DEPTH := 34.0
const LEDGE_DEPTH := 9.0
const WATER_DEPTH := 80.0

## A sheet of mirror over every surface in view.
class Mirror extends Node2D:
	var level: LevelData
	var shine := 0.5
	var ripple := 0.3

	func _process(_delta: float) -> void:
		material.set_shader_parameter("zoom", get_viewport().get_final_transform().y.y * get_canvas_transform().y.y)
		queue_redraw()

	func _draw() -> void:
		var view := Rect2(get_canvas_transform().affine_inverse().origin, get_viewport_rect().size)
		for rect in level.solids:
			_sheet(rect, view, shine, ripple, GROUND_DEPTH)
		for rect in level.platforms:
			_sheet(rect, view, shine * 0.8, ripple, LEDGE_DEPTH)
		for pool in level.water:
			_sheet(pool, view, 0.95, 0.9, WATER_DEPTH)

	func _sheet(rect: Rect2, view: Rect2, strength: float, wave: float, deep: float) -> void:
		var tall := minf(deep, rect.size.y)
		var left := maxf(rect.position.x, view.position.x)
		var right := minf(rect.end.x, view.end.x)
		var top := rect.position.y
		if right - left < 0.5 or top > view.end.y or top + tall < view.position.y:
			return
		var look := Color(strength, wave, deep / 100.0)
		draw_polygon(PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, top + tall), Vector2(left, top + tall)]),
				PackedColorArray([look, look, look, look]),
				PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2(0, tall), Vector2(0, tall)]))

## The last pass over the whole view.
class Finish extends Node2D:
	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(get_canvas_transform().affine_inverse().origin, get_viewport_rect().size).grow(2.0), Color.WHITE)


const BLOOM := 0.40
const BLOOM_HIT := 0.30

var reactor: MusicReactor
var climate: ClimateField
var _finish: ShaderMaterial


func setup(level: LevelData, world: Dictionary) -> void:
	var mirror := Mirror.new()
	mirror.level = level
	mirror.shine = world.get("shine", 0.45)
	mirror.ripple = world.get("ripple", 0.3)
	mirror.material = _shader(REFLECTION, {"sheen": world.light_color})
	var finish := Finish.new()
	finish.material = _shader(FINISH, {"shadow": world.haze})
	_finish = finish.material
	for node: Node2D in [mirror, finish]:
		# Each pass reads the picture as it is by then.
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		add_child(copy)
		add_child(node)


static func _shader(code: Shader, values: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = code
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	return made


func _process(_delta: float) -> void:
	visible = Options.switches.effects
	if visible and climate != null:
		_finish.set_shader_parameter("heat", climate.heat)
		_finish.set_shader_parameter("cold", climate.cold)
	if visible and reactor != null:
		_finish.set_shader_parameter("bloom", BLOOM + BLOOM_HIT * reactor.flow.light_at(reactor.flow.center.x))
