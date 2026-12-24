class_name EditorMarks
extends Node2D
## Outlines, handles and labels over the level being built. Also marks things players never see, like checkpoints.

const PICKED := Color("ffe07a")
const HANDLE := 3.5
const LINK := Color("6fe6f5")

var editor: LevelEditor
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	if editor == null or editor.draft == null or editor.draft.data.is_empty():
		return
	var draft := editor.draft
	var thin := 1.0 / editor.zoom
	_draw_edges(draft, thin)
	for ref in draft.all_refs():
		_draw_unseen(draft, ref, thin)
	for tie in draft.ties():
		draw_dashed_line(tie[0], tie[1], Color(LINK, 0.75), 1.5 * thin, 6.0 * thin)
	if editor.tool == "" and not editor.panel.is_over(editor.mouse) and editor.frame.size == Vector2.ZERO:
		var under := draft.at_point(editor.to_level(editor.mouse), 4.0 * thin)
		if not under.is_empty() and under not in editor.picked:
			draw_rect(draft.rect(under), Color(1, 1, 1, 0.45), false, thin)
	for ref: Array in editor.picked:
		_draw_picked(draft, ref, thin)
	if editor.frame.size != Vector2.ZERO:
		draw_rect(editor.frame, Color(PICKED, 0.14))
		draw_rect(editor.frame, PICKED, false, thin)
		if editor.tool != "":
			_label("%d X %d" % [editor.frame.size.x, editor.frame.size.y], editor.frame.end + Vector2(6, 6) * thin, PICKED)


func _draw_edges(draft: LevelDraft, thin: float) -> void:
	var b: Array = draft.data.get("bounds", [0, 0, 0, 0])
	draw_rect(Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]), Color(1, 1, 1, 0.10), false, thin)


func _label(text: String, at: Vector2, color: Color) -> void:
	PixelLetters.draw_shaded(self, text.to_upper(), at, 1.0 / minf(editor.zoom, 1.0), color)


## Things that cannot be seen while playing, or only once they start.
func _draw_unseen(draft: LevelDraft, ref: Array, thin: float) -> void:
	var item: Variant = draft.item(ref)
	var entry := draft.part(ref)
	var area := draft.rect(ref)
	match entry.id:
		"spawn":
			_label("Start", area.position + Vector2(-4, -10), KelvinState.BRIGHT[KelvinState.FLOW])
		"checkpoint":
			var foot := Vector2(item[0], item[1])
			draw_line(foot, foot + Vector2(0, -38), Color.WHITE, 2.0)
			draw_colored_polygon(PackedVector2Array([foot + Vector2(1, -38), foot + Vector2(18, -31), foot + Vector2(1, -24)]), KelvinState.COLORS[KelvinState.FLOW])
		"hot_room", "cold_room":
			var color: Color = KelvinState.COLORS[KelvinState.FIRE if entry.id == "hot_room" else KelvinState.ICE]
			draw_rect(area, Color(color, 0.05))
			draw_rect(area, Color(color, 0.6), false, thin)
			_label(entry.name, area.position + Vector2(5, 5), color)
		"avalanche":
			var foot: float = item.get("foot", 0.0)
			draw_dashed_line(Vector2(item.starts, foot), Vector2(item.starts, foot - 90), Color.WHITE, 2.0, 6.0)
			_label("Avalanche starts", Vector2(item.starts + 5, foot - 90), Color.WHITE)
		"void":
			draw_rect(area, Color(0.7, 0.5, 1.0, 0.35), false, thin)
		"lava":
			if item.get("rise", 0.0) > 0.0:
				draw_dashed_line(Vector2(area.position.x, item.get("top", 0.0)), Vector2(area.end.x, item.get("top", 0.0)), KelvinState.COLORS[KelvinState.FIRE], thin, 6.0)
	if item is Dictionary and item.get("arena") is Array:
		draw_rect(Rect2(item.arena[0], item.arena[1], item.arena[2], item.arena[3]), Color(KelvinState.COLORS[KelvinState.FIRE], 0.35), false, thin)


func _draw_picked(draft: LevelDraft, ref: Array, thin: float) -> void:
	var entry := draft.part(ref)
	if entry.is_empty():
		return
	var item: Variant = draft.item(ref)
	var area := draft.rect(ref)
	draw_rect(area, Color(PICKED, 0.10 + 0.05 * sin(_time * 5.0)))
	draw_rect(area, PICKED, false, 1.5 * thin)
	if entry.group == "Enemies" and item.get("roam", 0.0) > 1.0 and entry.id != "turret":
		var middle := area.get_center()
		draw_line(middle - Vector2(item.roam, 0), middle + Vector2(item.roam, 0), Color(PICKED, 0.6), thin)
	if editor.picked.size() > 1:
		return
	for handle in LevelParts.handles(entry, item):
		if not handle.id is Vector2i:
			draw_dashed_line(LevelParts.place_of(entry, item), handle.at, Color(PICKED, 0.6), thin, 5.0 * thin)
		if handle.id is String and handle.id == "to":
			_label("Moves to" if entry.id != "avalanche" else "Ends", handle.at + Vector2(6, -3) * thin, PICKED)
		elif handle.id is String and handle.id in ["from", "starts", "height", "reach", "aim", "drop", "top"]:
			_label(handle.id if handle.id != "drop" else "lands", handle.at + Vector2(6, -3) * thin, PICKED)
		var half := HANDLE * thin
		draw_rect(Rect2(handle.at - Vector2(half, half), Vector2(half, half) * 2.0), Color.WHITE)
		draw_rect(Rect2(handle.at - Vector2(half, half), Vector2(half, half) * 2.0), Color("3a2a10"), false, thin)
