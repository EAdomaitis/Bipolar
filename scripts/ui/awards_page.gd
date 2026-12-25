class_name AwardsPage
extends Node2D
## Every achievement, how far along it is, and which are won.

signal closed

const ROW := 27.0
const TOP := 58.0
const SHOWN := 10
const WIDE := 250.0

var picked := 0
var _scroll := 0.0
## How far a finger has pulled the list since it last moved on.
var _pulled := 0.0


func _unhandled_input(event: InputEvent) -> void:
	var way := MenuList.direction_of(event)
	var by := way.y
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		by = -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pulled -= event.relative.y
		by = int(_pulled / ROW)
		_pulled -= by * ROW
	if by != 0:
		picked = clampi(picked + by, 0, Achievements.all().size() - 1)
		SoundBoard.menu(self, &"menu_move")
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_scroll = lerpf(_scroll, clampf(picked - SHOWN * 0.5, 0.0, Achievements.all().size() - SHOWN), 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var list := Achievements.all()
	draw_rect(Rect2(-WIDE - 14, 6, WIDE * 2.0 + 28, 346), Color(0.05, 0.03, 0.12, 0.84))
	PixelLetters.draw_shaded(self, "ACHIEVEMENTS", Vector2(-WIDE, 14), 2.5, Color.WHITE)
	var won := list.filter(func(award: Dictionary) -> bool: return Achievements.has_won(award.id)).size()
	_right("%d/%d" % [won, list.size()], 18, 2.0, TrialHud.FLASH)
	for i in list.size():
		var y := TOP + (i - _scroll) * ROW
		if y < TOP - 4.0 or y > TOP + (SHOWN - 0.6) * ROW:
			continue
		var award: Dictionary = list[i]
		var has := Achievements.has_won(award.id)
		if i == picked:
			draw_rect(Rect2(-WIDE - 6, y - 4, WIDE * 2.0 + 12, ROW - 2), Color(KelvinState.COLORS[KelvinState.FLOW], 0.34))
		draw_rect(Rect2(-WIDE, y, 3, 18), TrialHud.FLASH if has else Color(MenuList.QUIET, 0.35))
		PixelLetters.draw_shaded(self, award.name.to_upper(), Vector2(-WIDE + 10, y), 1.5, TrialHud.FLASH if has else Color.WHITE)
		PixelLetters.draw_shaded(self, award.about.to_upper(), Vector2(-WIDE + 10, y + 13), 1.0, MenuList.QUIET)
		var goal := Achievements.goal_of(award)
		_right("DONE" if has else "%d/%d" % [mini(Achievements.progress_of(award), goal), goal], y + 3, 1.0, TrialHud.FLASH if has else MenuList.QUIET)
	PixelLetters.draw_centered(self, TouchControls.hint("UP AND DOWN  LOOK THROUGH     ESC  BACK", "SLIDE UP AND DOWN TO LOOK THROUGH"), Vector2(0, 340), 1.0, MenuList.QUIET)


func _right(text: String, y: float, size: float, color: Color) -> void:
	PixelLetters.draw_shaded(self, text, Vector2(WIDE - PixelLetters.width(text, size), y), size, color)
