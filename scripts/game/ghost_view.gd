class_name GhostView
extends Node2D
## Another run's Kelvin, see-through, and the line he leaves behind. The line takes the color of his
## state and is thick where dash was held. Marks show each jump, dash and rebound.

const CHUNK := 40
const BREAK := 60.0
const MARKS := {"jump": "JUMP", "dash": "DASH", "rebound": "REBOUND"}

var _run: GhostRun
var _is_watched := false
var _tick := 0.0
var _time := 0.0
## Pieces of the line: {"from": first sample, "points", "colors", "is_wide", "box"}.
var _pieces: Array[Dictionary] = []


func setup(run: GhostRun, is_watched: bool) -> void:
	_run = run
	_is_watched = is_watched
	_pieces.clear()
	if run == null:
		return
	var piece := {}
	for i in run.places.size():
		var at := run.places[i] + Vector2(0, -20)
		var held := GhostRun.is_held(run.looks[i])
		var is_broken := i > 0 and run.places[i].distance_to(run.places[i - 1]) > BREAK
		if piece.is_empty() or is_broken or piece.points.size() > CHUNK or piece.is_wide != held:
			# Pieces share an end point, unless he was sent back.
			var start: Array = [] if piece.is_empty() or is_broken else [piece.points[-1]]
			piece = {"from": i - start.size(), "points": PackedVector2Array(start), "colors": PackedColorArray(), "is_wide": held, "box": Rect2(at, Vector2.ZERO)}
			for point: Vector2 in start:
				piece.colors.append(_color(i))
				piece.box = piece.box.expand(point)
			_pieces.append(piece)
		piece.points.append(at)
		piece.colors.append(_color(i))
		piece.box = piece.box.expand(at)


func _color(sample: int) -> Color:
	return KelvinState.COLORS[GhostRun.state_of(_run.looks[sample])].lightened(0.35)


func show_at(tick: float) -> void:
	_tick = tick
	visible = _run != null
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if Smooth.is_on and visible:
		queue_redraw()


func _draw() -> void:
	if _run == null:
		return
	var view := Rect2(get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO, get_viewport_rect().size).grow(30.0)
	var now := _tick / GhostRun.EVERY
	if Options.switches.show_trace or _is_watched:
		for piece in _pieces:
			if piece.box.grow(2.0).intersects(view):
				_draw_piece(piece, now)
		_draw_marks(view)
	if not _is_watched and _tick < _run.ticks:
		_draw_kelvin()


## Bright behind the ghost. While watching, what is still to come shows faintly.
func _draw_piece(piece: Dictionary, now: float) -> void:
	var points: PackedVector2Array = piece.points
	var colors: PackedColorArray = piece.colors
	var wide := 3.0 if piece.is_wide else 2.0
	var done := clampi(int(now) - int(piece.from) + 1, 0, points.size())
	if _is_watched and points.size() > 1:
		draw_polyline(points, Color(colors[0], 0.22), 1.0)
	if done > 1:
		var bright := colors.slice(0, done)
		for i in bright.size():
			bright[i].a = 1.0 if _is_watched else 0.8
		# A dark edge keeps the line readable in front of any scenery.
		draw_polyline(points.slice(0, done), Color(0.05, 0.03, 0.12, 0.55), wide + 2.0)
		draw_polyline_colors(points.slice(0, done), bright, wide)


func _draw_marks(view: Rect2) -> void:
	for event in _run.events:
		if event[0] > _tick:
			break
		if not MARKS.has(event[1]):
			continue
		var at := _run.place_at(event[0]) + Vector2(0, -20)
		if not view.has_point(at):
			continue
		draw_circle(at, 3.5, Color(0.05, 0.03, 0.12, 0.8))
		draw_circle(at, 2.2, Color(1, 1, 1, 0.9))
		if event[1] == "rebound":
			draw_arc(at, 7.0, 0, TAU, 24, Color(1, 1, 1, 0.7), 1.0)
		if _is_watched:
			var word: String = MARKS[event[1]]
			PixelLetters.draw(self, word, at + Vector2(-PixelLetters.width(word, 1.0) * 0.5, 8), 1.0, Color(1, 1, 1, 0.75))


func _draw_kelvin() -> void:
	var look := _run.look_at(_tick)
	if GhostRun.is_out(look):
		return
	var at := Smooth.between(_run.place_at(_tick - 1.0), _run.place_at(_tick))
	var fall := (_run.place_at(_tick + 1.0).y - _run.place_at(_tick - 1.0).y) * GhostRun.TICKS * 0.5
	var picked := KelvinSprites.frame_for(GhostRun.pose_of(look), at.x * 0.075, _time, fall, _since_shot() / GhostRun.TICKS)
	var sheet: Texture2D = KelvinSprites.SHEETS[GhostRun.state_of(look)][picked[0]]
	draw_set_transform(at, 0.0, Vector2(GhostRun.facing_of(look) * picked[2], 1) * KelvinSprites.SCALE)
	draw_texture_rect_region(sheet, Rect2(-KelvinSprites.FOOT, KelvinSprites.CELL), Rect2(Vector2(KelvinSprites.CELL.x * picked[1], 0), KelvinSprites.CELL), Color(1, 1, 1, 0.5))
	draw_set_transform(Vector2.ZERO)


func _since_shot() -> float:
	var since := 9999.0
	for event in _run.events:
		if event[0] > _tick:
			break
		if event[1] == "shot":
			since = _tick - event[0]
	return since
