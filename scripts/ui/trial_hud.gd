class_name TrialHud
extends CanvasLayer
## The running clock, and what is shown at the finish.

const FLASH := Color("ffe07a")

var _trial: TimeTrial
var _face := Node2D.new()
var _list := MenuList.new()
var _is_best := false
var _old_best := 0
var _shown := 0.0


func setup(trial: TimeTrial) -> void:
	_trial = trial
	layer = 5
	add_child(_face)
	_face.draw.connect(_draw_face)
	_face.add_child(_list)
	_list.visible = false
	_list.wide = 260.0
	_list.backed.connect(_to_map)
	trial.finished.connect(_on_finished)


func reset() -> void:
	_list.visible = false
	_shown = 0.0
	var best := Records.run_of("best", _trial.info)
	_old_best = best.ticks if best != null else 0


func _process(delta: float) -> void:
	_shown += delta
	_face.queue_redraw()


func _to_map() -> void:
	Game.open_map(get_tree(), Game.place)


func _on_finished(_ticks: int, is_best: bool) -> void:
	_is_best = is_best
	_shown = 0.0
	var room: MovementRoom = _trial.get_parent()
	var items: Array[Dictionary] = []
	if _trial.is_watching:
		items.append({"label": "Watch again", "act": func() -> void: room.restart()})
		items.append({"label": "Race this ghost", "act": func() -> void: Game.play(get_tree(), _trial.info, Game.rival)})
	else:
		var next := Game.next_level()
		if not next.is_empty():
			items.append({"label": "Next level", "act": func() -> void: Game.play(get_tree(), next)})
		items.append({"label": "Try again", "act": func() -> void:
			room.restart()
			room.hold_until_release()})
		items.append({"label": "Race my best", "act": func() -> void: Game.play(get_tree(), _trial.info, "best")})
		items.append({"label": "Watch my best", "act": func() -> void: Game.play(get_tree(), _trial.info, "best", true)})
	items.append({"label": "Map", "act": _to_map})
	_list.show_items(items, 0, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if not _trial.is_watching or _trial.phase != TimeTrial.Phase.RUNNING:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_trial.pace = maxf(_trial.pace * 0.5, 0.25)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_trial.pace = minf(_trial.pace * 2.0, 4.0)


func _draw_face() -> void:
	var view := _face.get_viewport_rect().size
	var middle := view.x * 0.5
	if _trial.phase == TimeTrial.Phase.DONE:
		_draw_finish(view, middle)
		return
	if Options.switches.show_timer or _trial.is_watching:
		var clock := GhostRun.time_text(_trial.ticks)
		PixelLetters.draw_shaded(_face, clock, Vector2(view.x - 12 - PixelLetters.width(clock, 2.0), 10), 2.0, Color.WHITE)
	if _trial.rival != null:
		var who := Records.name_of(Game.rival).to_upper()
		var line := "%s %s" % [who, GhostRun.time_text(_trial.rival.ticks)]
		PixelLetters.draw_shaded(_face, line, Vector2(view.x - 12 - PixelLetters.width(line, 1.0), 30), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	if _trial.is_watching:
		PixelLetters.draw_centered(_face, "WATCHING    LEFT / RIGHT  SPEED %sX    ESC  LEAVE" % String.num(_trial.pace), Vector2(middle, view.y - 14), 1.0, Color.WHITE)
	elif _trial.phase == TimeTrial.Phase.READY:
		PixelLetters.draw_shaded(_face, _trial.info.name.to_upper(), Vector2(12, 10), 1.5, Color.WHITE)
		PixelLetters.draw_centered(_face, "THE CLOCK STARTS WHEN YOU MOVE", Vector2(middle, view.y - 14), 1.0, Color(1, 1, 1, 0.6 + 0.4 * sin(_shown * 4.0)))


func _draw_finish(view: Vector2, middle: float) -> void:
	var fade := minf(_shown * 4.0, 1.0)
	_face.draw_rect(Rect2(Vector2.ZERO, view), Color(0.04, 0.02, 0.10, 0.62 * fade))
	var heading: String = "END OF RUN" if _trial.is_watching else "NEW BEST TIME" if _is_best and _old_best > 0 else _trial.info.name.to_upper()
	PixelLetters.draw_centered(_face, heading, Vector2(middle, 44), 2.0, FLASH if _is_best else Color.WHITE)
	PixelLetters.draw_centered(_face, GhostRun.time_text(_trial.ticks), Vector2(middle, 68), 5.0, Color.WHITE)
	var y := 116.0
	if not _trial.is_watching:
		if _old_best > 0:
			_line(middle, y, "YOUR BEST BEFORE", _old_best)
			y += 14.0
		for who: String in Records.CREATORS:
			var run := Records.run_of(who, _trial.info)
			if run != null:
				_line(middle, y, Records.CREATORS[who].to_upper(), run.ticks)
				y += 14.0
	_list.position = Vector2(middle, maxf(y + 16.0, 168.0))


## One time to compare with, and how far ahead or behind this run was.
func _line(middle: float, y: float, who: String, count: int) -> void:
	var gap := _trial.ticks - count
	var text := "%s  %s   %s%s" % [who, GhostRun.time_text(count), "-" if gap <= 0 else "+", GhostRun.time_text(absi(gap))]
	PixelLetters.draw_centered(_face, text, Vector2(middle, y), 1.5, KelvinState.BRIGHT[KelvinState.ICE] if gap <= 0 else KelvinState.COLORS[KelvinState.FIRE])
