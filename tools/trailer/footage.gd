extends Control
## Plays real recorded video in the trailer. Frames are JPGs named by their time in milliseconds,
## kept in user://trailer_footage/<clip>/ so private recordings never enter the project.

var _views: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	size = Vector2(640, 360)


## Shows `crop` (in video pixels) of a clip inside `area` (in game pixels).
## `speed` 1.0 is real time, lower is slow motion.
func add(clip: String, from_ms: int, speed: float, crop: Rect2, area: Rect2, border := false) -> bool:
	var folder := "user://trailer_footage/%s/" % clip
	var names := Array(DirAccess.get_files_at(folder)).filter(func(n: String) -> bool: return n.ends_with(".jpg"))
	names.sort()
	if names.is_empty():
		push_error("No footage in " + folder)
		return false
	_views.append({"folder": folder, "names": names, "from": from_ms, "speed": speed, "crop": crop, "area": area, "border": border, "at": 0, "shown": -1, "art": null, "next": null, "mix": 0.0})
	return true


func _process(delta: float) -> void:
	for view in _views:
		var now: float = view.from + _time * 1000.0 * view.speed
		while view.at + 1 < view.names.size() and int(view.names[view.at + 1].get_basename()) <= now:
			view.at += 1
		if view.at != view.shown:
			view.shown = view.at
			view.art = _frame(view, view.at)
			view.next = _frame(view, mini(view.at + 1, view.names.size() - 1)) if view.speed < 1.0 else null
		if view.next != null and view.at + 1 < view.names.size():
			var start := int(view.names[view.at].get_basename())
			view.mix = clampf((now - start) / (int(view.names[view.at + 1].get_basename()) - start), 0.0, 1.0)
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("0a0618"))
	for view in _views:
		if view.border:
			draw_rect(view.area.grow(2.0), Color("c3a4ff"))
		if view.art != null:
			draw_texture_rect_region(view.art, view.area, view.crop)
		# Slow motion blends into the next frame so it stays smooth.
		if view.next != null:
			draw_texture_rect_region(view.next, view.area, view.crop, Color(1, 1, 1, view.mix))


func _frame(view: Dictionary, index: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(view.folder + view.names[index]))
