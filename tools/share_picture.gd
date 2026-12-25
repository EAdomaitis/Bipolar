extends SceneTree
## Makes the big picture for the website and for shared links, from the game's own art and effects.
##   Godot --path . --resolution 1280x720 --audio-driver Dummy -s tools/share_picture.gd -- <where to save.png>
## The bottom middle stays calm, because the Play button sits there on the website.

const SIZE := Vector2(1280, 720)
const NAME := "BIPOLAR"
const LETTER := 20.0
const NAME_Y := 46.0
const BIG := 5.0
const POSE := Rect2(128, 0, 128, 112)
## Where the two hands meet.
const MEET := Vector2(640, 300)
## Where the hand is in the pose.
const HAND := Vector2(107, 15)
const SECONDS := 2.6

var _rng := RandomNumberGenerator.new()
var _snow := Snowflakes.new()
var _trail_snow := Snowflakes.new()
var _back_fire := Flames.new()
var _hero_fire := Flames.new()
var _fire := Flames.new()
var _rift := Flames.new()
var _shards: Array[Dictionary] = []
## Kept here, or a picture is gone again before it is drawn.
var _art := {}


func _initialize() -> void:
	_make.call_deferred()


func _make() -> void:
	_rng.seed = 7
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(SIZE)
	var stage := SubViewport.new()
	stage.size = Vector2i(SIZE)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	_rift.make_violet()
	for file: String in ["ember_sky", "ember_middle", "frost_sky", "frost_middle", "kelvin_rebound_ice", "kelvin_rebound_fire"]:
		_art[file] = load("res://art/sprites/%s.png" % file)
	for i in 46:
		_shards.append({"at": Vector2(_rng.randf_range(20, 560), _rng.randf_range(250, 690)), "size": _rng.randf_range(6, 22), "turn": _rng.randf_range(-0.95, -0.55)})
	for drawer: Callable in [_draw_worlds, _draw_glow]:
		_layer(stage, drawer)
	stage.add_child(_rift)
	stage.add_child(_hero_fire)
	stage.add_child(_trail_snow)
	_layer(stage, _draw_shards)
	_layer(stage, _draw_heroes).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_layer(stage, _draw_clash)
	stage.add_child(_back_fire)
	_layer(stage, _draw_name)
	stage.add_child(_snow)
	stage.add_child(_fire)
	for i in int(SECONDS * 60):
		_burn()
		await process_frame
	await RenderingServer.frame_post_draw
	var where := OS.get_cmdline_user_args()
	stage.get_texture().get_image().save_png(where[0] if not where.is_empty() else "user://share.png")
	quit()


func _layer(stage: Node, drawer: Callable) -> Node2D:
	var node := Node2D.new()
	node.draw.connect(drawer.bind(node))
	stage.add_child(node)
	return node


func _split_x(y: float) -> float:
	return MEET.x + 26.0 * sin(y * 0.021) + (18.0 if int(y / 45.0) % 2 == 0 else -18.0)


func _split() -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 17:
		line.append(Vector2(_split_x(i * 45.0), i * 45.0))
	return line


func _draw_worlds(on: Node2D) -> void:
	for world: String in ["ember", "frost"]:
		for part: String in ["sky", "middle"]:
			var art: Texture2D = _art["%s_%s" % [world, part]]
			var by := SIZE.y / 941.0
			var high := art.get_height() * by
			var top := SIZE.y - high
			if world == "ember":
				on.draw_texture_rect(art, Rect2(0, top, SIZE.x, high), false)
				continue
			var line := _split()
			var points := PackedVector2Array([Vector2(0, top)])
			for spot in line:
				if spot.y >= top:
					points.append(spot)
			points.insert(1, Vector2(_split_x(top), top))
			points.append(Vector2(0, SIZE.y))
			var places := PackedVector2Array()
			for spot in points:
				places.append(Vector2(spot.x / SIZE.x, (spot.y - top) / high))
			on.draw_colored_polygon(points, Color.WHITE, places, art)
	# The top and bottom are darker, so the name and the button stand out.
	for i in 60:
		on.draw_rect(Rect2(0, i * 5, SIZE.x, 5), Color(0.02, 0.01, 0.06, 0.62 * (1.0 - i / 60.0)))
		on.draw_rect(Rect2(0, SIZE.y - i * 5, SIZE.x, 5), Color(0.02, 0.01, 0.06, 0.55 * (1.0 - i / 60.0)))


func _soft(on: Node2D, at: Vector2, size: float, color: Color) -> void:
	for i in 64:
		var part := i / 64.0
		on.draw_circle(at, size * (1.0 - part), Color(color, color.a * part / 16.0))


func _draw_glow(on: Node2D) -> void:
	_soft(on, MEET + Vector2(-240, 190), 330, Color(0.25, 0.70, 1.0, 0.55))
	_soft(on, MEET + Vector2(240, 190), 330, Color(1.0, 0.42, 0.08, 0.60))
	var line := _split()
	for wide: Array in [[34.0, 0.10], [20.0, 0.18], [10.0, 0.45]]:
		on.draw_polyline(line, Color(0.66, 0.30, 1.0, wide[1]), wide[0])
	on.draw_polyline(line, Color(0.96, 0.88, 1.0), 4.0)


func _draw_shards(on: Node2D) -> void:
	for shard in _shards:
		var along: Vector2 = Vector2.from_angle(shard.turn) * shard.size
		var side: Vector2 = along.orthogonal() * 0.24
		on.draw_colored_polygon(PackedVector2Array([shard.at - along * 1.6, shard.at + side, shard.at + along, shard.at - side]), Color(0.45, 0.80, 1.0, 0.75))
		on.draw_colored_polygon(PackedVector2Array([shard.at - along * 1.2, shard.at + side * 0.5, shard.at + along * 0.8]), Color(0.93, 0.99, 1.0, 0.95))


func _draw_heroes(on: Node2D) -> void:
	for side: Array in [["ice", 1.0, Color(0.55, 0.88, 1.0)], ["fire", -1.0, Color(1.0, 0.72, 0.25)]]:
		var art: Texture2D = _art["kelvin_rebound_" + side[0]]
		for ghost: Array in [[88.0, 0.16], [46.0, 0.30], [0.0, 1.0]]:
			var back := Vector2(-side[1] * ghost[0] * 0.75, ghost[0])
			on.draw_set_transform(MEET + Vector2(-side[1] * 10.0, 0) + back, 0.0, Vector2(side[1], 1.0) * BIG)
			on.draw_texture_rect_region(art, Rect2(-HAND, POSE.size), POSE, Color(side[2], ghost[1]) if ghost[1] < 1.0 else Color.WHITE)
	on.draw_set_transform(Vector2.ZERO)


func _draw_clash(on: Node2D) -> void:
	_soft(on, MEET, 120, Color(0.75, 0.45, 1.0, 0.9))
	for i in 14:
		var way := Vector2.from_angle(TAU * i / 14.0 + 0.2)
		var long := 150.0 if i % 2 == 0 else 84.0
		var color := Color(0.80, 0.95, 1.0) if way.x < -0.1 else Color(1.0, 0.86, 0.55) if way.x > 0.1 else Color(0.95, 0.85, 1.0)
		on.draw_colored_polygon(PackedVector2Array([MEET + way.orthogonal() * 6.0, MEET + way * long, MEET - way.orthogonal() * 6.0]), Color(color, 0.85))
	_soft(on, MEET, 46, Color(1, 1, 1, 3.0))


func _name_left() -> float:
	return SIZE.x * 0.5 - (NAME.length() * 6.0 - 1.0) * LETTER * 0.5


func _draw_name(on: Node2D) -> void:
	for i in NAME.length():
		var along := i / float(NAME.length() - 1)
		var color: Color = KelvinState.COLORS[KelvinState.ICE].lerp(KelvinState.COLORS[KelvinState.FLOW], minf(along * 2.0, 1.0)) if along < 0.5 \
				else KelvinState.COLORS[KelvinState.FLOW].lerp(KelvinState.COLORS[KelvinState.FIRE], along * 2.0 - 1.0)
		var spot := Vector2(_name_left() + i * 6.0 * LETTER, NAME_Y)
		var rows: Array = PixelLetters.GLYPHS[NAME[i]]
		for pass_number in 2:
			for row in rows.size():
				for column in 5:
					if rows[row] & (16 >> column):
						var cell := Rect2(spot + Vector2(column, row) * LETTER, Vector2.ONE * LETTER)
						if pass_number == 0:
							on.draw_rect(cell.grow(9.0), Color(0.03, 0.01, 0.08))
							on.draw_rect(Rect2(cell.position + Vector2(0, 8), cell.size).grow(9.0), Color(0.03, 0.01, 0.08))
						else:
							on.draw_rect(cell, color.lightened(0.55 - 0.09 * row))


## Snow falls off the cold end of the name, the hot end burns, and both Kelvins leave a trail.
func _burn() -> void:
	var left := _name_left()
	var word := (NAME.length() * 6.0 - 1.0) * LETTER
	if _rng.randf() < 0.13:
		_snow.add(Vector2(left - 30 + _rng.randf() * word * 0.42, NAME_Y + _rng.randf_range(-14, 170)), Vector2(_rng.randf_range(-40, 6), 24), 2.6, _rng.randf_range(20, 46), 0.6, 30.0)
	if _rng.randf() < 0.6:
		_trail_snow.add(MEET + Vector2(-_rng.randf_range(150, 560), _rng.randf_range(120, 420)), Vector2(-60, 30), 1.6, _rng.randf_range(16, 48))
	for i in 2:
		_back_fire.add(Vector2(left + word * _rng.randf_range(0.66, 1.02), NAME_Y + _rng.randf_range(-6, 70)), Vector2(_rng.randf_range(-40, 40), -40), _rng.randf_range(0.4, 0.8), _rng.randf_range(50, 95))
		var down := _rng.randf()
		_hero_fire.add(MEET + Vector2(70 + down * 400, 100 + down * 330) + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-70, 70)), Vector2(90, 60), _rng.randf_range(0.4, 0.9), _rng.randf_range(60, 130))
	if _rng.randf() < 0.25:
		_fire.add(Vector2(left + word * _rng.randf_range(0.70, 1.0), NAME_Y + _rng.randf_range(20, 140)), Vector2(_rng.randf_range(-20, 20), -10), _rng.randf_range(0.3, 0.6), _rng.randf_range(24, 46))
	for i in 3:
		var y := _rng.randf_range(330, 760)
		_rift.add(Vector2(_split_x(y), y), Vector2(_rng.randf_range(-16, 16), -20), 0.5, _rng.randf_range(22, 46))
