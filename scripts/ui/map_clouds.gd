class_name MapClouds
extends RefCounted
## The clouds over worlds that are not open yet, and how they leave: they pull together while light builds
## behind them, burst apart, and the last wisps and sparks drift off. Looks only.

## When they burst, from 0 to 1.
const BURST := 0.34
const TONES := [Color("4a4282"), Color("8c84c6"), Color("c4bff0"), Color("f6f3ff")]
## Where each cloud sits around the middle of a world, back to front: x, y, its shape, and how bright it is.
const PLACES := [[-30, -36, 3, 0.74], [34, -30, 4, 0.70], [2, -14, 3, 0.84], [-52, 2, 4, 0.86], [50, 6, 3, 0.82],
		[-14, 14, 4, 0.94], [-62, 28, 1, 0.96], [62, 32, 0, 0.94], [24, 30, 3, 1.0], [-26, 36, 0, 1.0]]

static var _shapes: Array[ImageTexture] = []
static var _wisp: ImageTexture


## Big round lumps on a flatter bottom, lit from above, in four flat tones.
static func _shape(lumps: Array, size: Vector2i) -> ImageTexture:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var tall := -1.0
			var light := 0.0
			for lump: Array in lumps:
				var from := Vector2(x + 0.5 - lump[0], (y + 0.5 - lump[1]) * (1.0 if y < lump[1] else 1.7)) / float(lump[2])
				var high := 1.0 - from.length_squared()
				if high > 0.0 and high > tall:
					tall = high
					light = -from.y * 0.8 - from.x * 0.35 + sqrt(high) * 0.35
			if tall > 0.0:
				image.set_pixel(x, y, TONES[3] if light > 0.52 else TONES[2] if light > 0.05 else TONES[1])
	# A dark edge, so they stand out from the sea and from each other.
	var edged := image.duplicate() as Image
	for y in size.y:
		for x in size.x:
			if image.get_pixel(x, y).a == 0.0:
				for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next := Vector2i(x, y) + way
					if Rect2i(Vector2i.ZERO, size).has_point(next) and image.get_pixelv(next).a > 0.0:
						edged.set_pixel(x, y, TONES[0])
	return ImageTexture.create_from_image(edged)


static func _make() -> void:
	_shapes = [
		_shape([[17, 27, 13], [33, 19, 17], [52, 25, 14], [64, 30, 9]], Vector2i(76, 42)),
		_shape([[13, 25, 10], [27, 20, 14], [44, 16, 14], [57, 26, 11]], Vector2i(70, 38)),
		_shape([[14, 22, 12], [30, 17, 13], [44, 23, 11]], Vector2i(58, 34)),
		_shape([[18, 44, 15], [38, 30, 22], [62, 24, 21], [84, 36, 18], [101, 46, 11]], Vector2i(114, 62)),
		_shape([[14, 40, 12], [34, 34, 18], [56, 22, 20], [77, 33, 17], [92, 42, 11]], Vector2i(105, 58))]
	_wisp = _shape([[7, 9, 6], [14, 7, 6]], Vector2i(22, 16))


static func _put(canvas: CanvasItem, shape: Texture2D, at: Vector2, scaled: Vector2, tint: Color) -> void:
	var size := shape.get_size() * scaled
	canvas.draw_texture_rect(shape, Rect2((at - size * 0.5).round(), size), false, tint)


## `part` is 0 while they stay and 1 once they are gone. `glow` is the color of the world behind them.
static func draw(canvas: CanvasItem, middle: Vector2, part: float, time: float, glow: Color) -> void:
	if part >= 1.0:
		return
	if _shapes.is_empty():
		_make()
	var pull := smoothstep(0.0, BURST, part)
	var fly := clampf((part - BURST) / (1.0 - BURST), 0.0, 1.0)
	var gone := 1.0 - pow(1.0 - fly, 3.0)
	if part > 0.0 and fly == 0.0:
		# Light builds up behind them, and escapes between them.
		for i in 9:
			var way := Vector2.from_angle(TAU * i / 9.0 + time * 0.5)
			var side := way.orthogonal() * (5.0 + 5.0 * pull)
			var far := middle + way * Vector2(1.0, 0.8) * (40.0 + 62.0 * pull)
			canvas.draw_polygon(PackedVector2Array([middle, far + side, far - side]), PackedColorArray([Color(glow, 0.9 * pull), Color(glow, 0.0), Color(glow, 0.0)]))
	for i in PLACES.size():
		var home := Vector2(PLACES[i][0], PLACES[i][1])
		var way := Vector2(home.x, home.y - 14.0).normalized()
		var at := home + Vector2(sin(time * 0.5 + i * 1.9) * 4.0, sin(time * 0.8 + i * 2.3) * 2.0)
		at *= 1.0 - 0.30 * pull * (1.0 - fly)
		if fly == 0.0:
			at += Vector2(sin(time * 47.0 + i * 3.0), cos(time * 53.0 + i)) * 1.6 * pull * pull
		at += way * gone * (96.0 + (i * 29) % 46) + Vector2(0, -22.0 * fly * fly)
		# They squash as they pull together, stretch as they burst, then shrink away.
		var scaled := Vector2(1.0 + 0.10 * pull, 1.0 - 0.14 * pull) if fly == 0.0 else Vector2.ONE * (1.12 - 0.85 * smoothstep(0.15, 1.0, fly))
		var tint := Color.WHITE.lerp(Color(glow.lightened(0.25), 1.0), 0.60 * pull * (1.0 - fly))
		var bright: float = lerpf(PLACES[i][3], 1.0, fly)
		tint *= Color(bright, bright, lerpf(bright, 1.0, 0.45))
		tint.a = 1.0 - smoothstep(0.62, 1.0, fly)
		_put(canvas, _shapes[PLACES[i][2]], middle + at, scaled, tint)
	if fly <= 0.0:
		return
	# The burst: a flash, two rings over the sea, torn wisps, and sparks in the world's color.
	var flash := 1.0 - smoothstep(0.0, 0.16, fly)
	if flash > 0.0:
		canvas.draw_circle(middle, 34.0 + 50.0 * fly / 0.16, Color(glow.lightened(0.7), 0.75 * flash))
	canvas.draw_set_transform(middle + Vector2(0, 26), 0.0, Vector2(1.0, 0.45))
	for i in 2:
		var ring := clampf((fly - i * 0.10) / 0.55, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			canvas.draw_arc(Vector2.ZERO, 24.0 + 130.0 * (1.0 - pow(1.0 - ring, 2.0)), 0.0, TAU, 48, Color(glow.lightened(0.5), 0.9 * (1.0 - ring)), 3.0 - i)
	canvas.draw_set_transform(Vector2.ZERO)
	for i in 16:
		var way := Vector2.from_angle(i * 2.4 + i % 3) * Vector2(1.0, 0.7)
		var at := middle + way * (26.0 + (i * 11) % 22 + gone * (34.0 + (i * 37) % 80)) + Vector2(0, -16.0 * fly)
		_put(canvas, _wisp, at, Vector2.ONE * (1.0 - 0.7 * fly), Color(1, 1, 1, smoothstep(0.0, 0.10, fly) * (1.0 - smoothstep(0.45, 0.95, fly))))
	for i in 26:
		var way := Vector2.from_angle(i * 1.7 + 0.4)
		var at := middle + way * gone * (30.0 + (i * 23) % 84) + Vector2(0, -34.0 * gone + 58.0 * fly * fly)
		var size := 3.0 if i % 3 == 0 else 2.0
		canvas.draw_rect(Rect2(at.round(), Vector2(size, size)), Color(glow.lightened(0.35 if i % 2 else 0.75), (1.0 - smoothstep(0.7, 1.0, fly)) * (0.7 + 0.3 * sin(time * 18.0 + i))))
