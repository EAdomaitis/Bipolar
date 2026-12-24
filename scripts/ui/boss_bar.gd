class_name BossBar
extends CanvasLayer
## A boss's name and health along the bottom of the screen. White marks show where its next phase starts.

class Bar:
	extends Control
	var boss: Enemy
	var shown := 0.0
	var trail := 1.0
	var show := 0.0

	func _draw() -> void:
		if show <= 0.0 or boss == null:
			return
		var wide := 300.0
		var at := Vector2(size.x * 0.5 - wide * 0.5, size.y - 20.0 + 20.0 * (1.0 - show))
		draw_rect(Rect2(at, Vector2(wide, 7)).grow(2), Color(0.05, 0.03, 0.12, 0.85 * show))
		draw_rect(Rect2(at, Vector2(wide * trail, 7)), Color(1, 0.95, 0.85, show))
		draw_rect(Rect2(at, Vector2(wide * shown, 7)), Color("ff4f8b", show))
		draw_rect(Rect2(at, Vector2(wide * shown, 2)), Color(1, 0.75, 0.85, show))
		var marks: Variant = boss.get("stages")
		if marks is Array:
			for mark: float in marks:
				draw_rect(Rect2(at + Vector2(wide * mark - 0.5, -1), Vector2(1.5, 9)), Color(1, 1, 1, show))
		var letters: String = str(boss.get("title"))
		PixelLetters.draw_centered(self, letters, at + Vector2(wide * 0.5, -20), 2.0, Color(1, 1, 1, show))

var _bar := Bar.new()
var _field: CombatField


func setup(field: CombatField) -> void:
	_field = field
	layer = 5
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)


func _process(delta: float) -> void:
	var boss := _field.boss()
	if boss != null:
		_bar.boss = boss
	_bar.show = move_toward(_bar.show, float(boss != null), delta * (2.5 if boss != null else 0.8))
	if _bar.boss != null:
		_bar.shown = clampf(_bar.boss.health / _bar.boss.max_health, 0.0, 1.0) if not _bar.boss.is_gone else 0.0
		_bar.trail = move_toward(_bar.trail, _bar.shown, delta * 0.35) if _bar.trail > _bar.shown else _bar.shown
	_bar.queue_redraw()
