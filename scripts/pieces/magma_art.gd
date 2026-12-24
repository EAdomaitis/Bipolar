class_name MagmaArt
extends RefCounted
## Draws moving magma for hot floors and lava. The pictures are made by tools/build_magma.py. Visual only.

const TILE := 96
const FRAMES := 12
const BUBBLE := preload("res://art/sprites/magma_bubble.png")
const BUBBLE_SIZE := 16.0
const BUBBLE_FRAMES := 8


## Repeats the current frame of `sheet` across an area. Tiles line up with the level, so they never jump.
static func draw_strip(canvas: CanvasItem, sheet: Texture2D, box: Rect2, time: float, speed: float) -> void:
	var frame := int(time * speed) % FRAMES
	var x := box.position.x
	while x < box.end.x:
		var into := fposmod(x - box.position.x, TILE)
		var wide := minf(TILE - into, box.end.x - x)
		canvas.draw_texture_rect_region(sheet, Rect2(x, box.position.y, wide, box.size.y), Rect2(frame * TILE + into, 0, wide, box.size.y))
		x += wide


## Bubbles swell and burst along the top, one every `apart` pixels, each at its own moment.
static func draw_bubbles(canvas: CanvasItem, box: Rect2, time: float, apart: float) -> void:
	for i in int(box.size.x / apart):
		var clock := time * (0.65 + 0.12 * (i % 3)) + i * 0.37
		var frame := int(fposmod(clock, 1.0) * (BUBBLE_FRAMES + 4))
		if frame >= BUBBLE_FRAMES:
			continue
		var x := box.position.x + fposmod(i * apart + floorf(clock) * 29.0, maxf(box.size.x - BUBBLE_SIZE, 1.0))
		canvas.draw_texture_rect_region(BUBBLE, Rect2(roundf(x), box.position.y - BUBBLE_SIZE + 4.0, BUBBLE_SIZE, BUBBLE_SIZE), Rect2(frame * BUBBLE_SIZE, 0, BUBBLE_SIZE, BUBBLE_SIZE))


## Sparks spat out of it, up to `high` pixels.
static func draw_sparks(canvas: CanvasItem, box: Rect2, time: float, apart: float, high: float) -> void:
	for i in int(box.size.x / apart):
		var clock := time * (0.8 + 0.17 * (i % 4)) + i * 0.61
		var part := fposmod(clock, 1.0)
		var turn := floorf(clock)
		var x := box.position.x + fposmod(i * apart * 1.7 + turn * 37.0, box.size.x) + sin(part * 5.0 + i) * 5.0
		var y := box.position.y - high * (0.6 + 0.4 * sin(turn * 2.3 + i)) * 4.0 * part * (1.0 - part)
		canvas.draw_rect(Rect2(roundf(x), roundf(y), 2, 2), Color(1.0, lerpf(0.95, 0.4, part), lerpf(0.6, 0.1, part), 1.0 - part * part))
