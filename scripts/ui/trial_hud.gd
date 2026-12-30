class_name TrialHud
extends CanvasLayer
## The running clock, and what is shown at the finish.

const FLASH := Color("ffe07a")
## In a speedrun, the next level starts by itself after this long.
const GO_ON_AFTER := 1.8
const AWARD_TIME := 3.6

var _trial: TimeTrial
var _face := Node2D.new()
var _list := MenuList.new()
var _is_best := false
var _old_best := 0
var _shown := 0.0
var _is_leaving := false
var _award := {}
var _award_left := 0.0
## Where this time stands among everyone's.
var _standing := ""
var _prompt := TextPrompt.new()
var _made: Array[Dictionary] = []


func setup(trial: TimeTrial) -> void:
	_trial = trial
	layer = 5
	add_child(_face)
	_face.draw.connect(_draw_face)
	_face.add_child(_list)
	_list.visible = false
	_list.wide = 260.0
	_list.backed.connect(_to_map)
	_prompt.visible = false
	_face.add_child(_prompt)
	trial.finished.connect(_on_finished)
	# A pinned player's time comes from the leaderboard.
	if Options.pinned.begins_with("online:") and Records.ticks_of(Options.pinned, trial.info) == 0 and Online.board_of(trial.info) != "":
		Online.get_board(get_tree(), Online.board_of(trial.info), Records.stamp_of(trial.info), func(_board: Dictionary) -> void: pass)


func reset() -> void:
	_list.visible = false
	_standing = ""
	_shown = 0.0
	var best := Records.run_of("best", _trial.info)
	_old_best = best.ticks if best != null else 0


func _process(delta: float) -> void:
	_shown += delta
	_award_left -= delta
	if _award_left <= 0.0:
		_award = Achievements.fresh.pop_front() if not Achievements.fresh.is_empty() else {}
		if not _award.is_empty():
			_award_left = AWARD_TIME
			SoundBoard.menu(self, &"award")
	if Speedrun.is_on() and not Speedrun.is_over() and _trial.phase == TimeTrial.Phase.DONE and _shown > GO_ON_AFTER:
		_go_on()
	_face.queue_redraw()


func _go_on() -> void:
	if not _is_leaving:
		_is_leaving = true
		Speedrun.next(get_tree())


func _to_map() -> void:
	Game.leave_level(get_tree())


func _on_finished(_ticks: int, is_best: bool) -> void:
	_is_best = is_best
	_shown = 0.0
	_standing = ""
	_list.row = MenuList.ROW
	if not _trial.is_watching and not Game.start_at.is_finite():
		_send_time()
	var room: MovementRoom = _trial.get_parent()
	var items: Array[Dictionary] = []
	if Speedrun.is_on():
		if Speedrun.is_over():
			items.append({"label": "Run again", "act": func() -> void: Speedrun.start(get_tree(), Speedrun.world)})
			_add_online(items)
		else:
			items.append({"label": "Next level", "act": _go_on})
		items.append({"label": "Speedruns" if Speedrun.is_over() else "End the run", "act": _to_map})
		_list.show_items(items, 0, 0.3)
		return
	if _trial.is_watching:
		items.append({"label": "Watch again", "act": func() -> void: room.restart()})
		items.append({"label": "Race this ghost", "act": func() -> void: Game.play(get_tree(), _trial.info, Game.rival)})
	else:
		var next := Game.next_level()
		if next.is_empty() and _is_world_done():
			items.append({"label": "World map", "act": func() -> void: Game.open_map(get_tree())})
		if not next.is_empty():
			items.append({"label": "Next level", "act": func() -> void: Game.play(get_tree(), next)})
		items.append({"label": "Try again", "act": func() -> void:
			room.restart()
			room.hold_until_release()})
		if Records.run_of("best", _trial.info) != null:
			items.append({"label": "Race my best", "act": func() -> void: Game.play(get_tree(), _trial.info, "best")})
			items.append({"label": "Watch my best", "act": func() -> void: Game.play(get_tree(), _trial.info, "best", true)})
			if not is_best:
				Records.last = _trial.run
				items.append({"label": "Watch this run", "act": func() -> void: Game.play(get_tree(), _trial.info, "last", true)})
			_add_online(items)
	items.append({"label": "Stay on this map" if items[0].label == "World map" else Game.exit_name(), "act": _to_map})
	_list.row = 18.0 if items.size() > 6 else MenuList.ROW
	_list.show_items(items, 0, 0.6)


## Joining the leaderboard, and telling people.
func _add_online(items: Array[Dictionary]) -> void:
	if Game.is_building or not Game.is_custom() and Game.is_lab():
		return
	if not Online.has_name():
		items.append({"label": "Join the leaderboard", "act": _join})
	items.append({"label": "Share this time", "act": _show_share})


func _join() -> void:
	_prompt.position = Vector2(_face.get_viewport_rect().size.x * 0.5, 180)
	NamePage.ask_name(get_tree(), _prompt, func(answer: Dictionary) -> void:
		if answer.has("error"):
			_standing = Online.why(answer).to_upper()
			return
		_list.items = _list.items.filter(func(item: Dictionary) -> bool: return item.label != "Join the leaderboard")
		_list.picked = 0
		_send_time())


## Sends the best time in, and says where it stands.
func _send_time() -> void:
	if not Online.has_name():
		return
	if Speedrun.is_on():
		# The leaderboard checks a speedrun against the times on its levels, so those go too.
		var here := Records.run_of("best", _trial.info)
		if here != null:
			Online.send(get_tree(), Online.board_of(_trial.info), Records.stamp_of(_trial.info), here.ticks, here)
		if Speedrun.is_over():
			var best := Speedrun.best(Speedrun.world)
			if not best.is_empty():
				Online.send(get_tree(), Online.speedrun_board(Speedrun.world), Speedrun.stamp_of(Speedrun.world), int(best.ticks), null, _on_board)
		return
	var run := Records.run_of("best", _trial.info)
	var board := Online.board_of(_trial.info)
	if run != null and board != "":
		Online.send(get_tree(), board, Records.stamp_of(_trial.info), run.ticks, run, _on_board)


func _on_board(board: Dictionary) -> void:
	if board.get("is_held", false):
		_standing = Online.HELD
	elif not board.has("error") and not board.me.is_empty():
		_standing = "YOUR BEST IS NUMBER %d OF %d IN THE WORLD" % [board.me.rank, board.total]


func _show_share() -> void:
	_made = _list.items
	var text := "I beat %s in Bipolar in %s. Can you beat that?" % [_trial.info.name, GhostRun.time_text(_trial.ticks)]
	if Speedrun.is_on():
		text = "I ran %s in Bipolar in %s. Can you beat that?" % ["the whole game" if Speedrun.world == "" else Speedrun.name_of(Speedrun.world), GhostRun.time_text(Speedrun.ticks)]
	var code := Online.board_of(_trial.info) if Game.is_custom(_trial.info) else ""
	var items := ShareLinks.items(text, Online.level_link(code) if code != "" else Online.SITE, func(note: String) -> void: _standing = note.to_upper())
	items.append({"label": "Back", "act": func() -> void: _list.show_items(_made)})
	_list.row = 18.0
	_list.show_items(items, 0, 0.1)


## Whether to point the way out: everything on this map is finished, and he came from the map.
func _is_world_done() -> bool:
	return not Game.is_custom() and not Game.is_from_times and Progress.is_beaten(Game.world(Game.place))


func _unhandled_input(event: InputEvent) -> void:
	if not _trial.is_watching or _trial.phase != TimeTrial.Phase.RUNNING:
		return
	if event.is_echo():
		return
	var way := MenuList.direction_of(event)
	if way == Vector2i.LEFT:
		_trial.pace = maxf(_trial.pace * 0.5, 0.25)
	elif way == Vector2i.RIGHT:
		_trial.pace = minf(_trial.pace * 2.0, 4.0)


func _draw_face() -> void:
	var view := _face.get_viewport_rect().size
	var middle := view.x * 0.5
	if _trial.phase == TimeTrial.Phase.DONE:
		_draw_finish(view, middle)
		_draw_award(view.y - 44.0 if _trial.has_beaten_world else 10.0)
		return
	_draw_award(48.0 if TouchControls.is_on else 10.0)
	if Speedrun.is_on():
		_draw_run_clock(view)
		return
	if Options.switches.show_timer or _trial.is_watching:
		var clock := GhostRun.time_text(_trial.ticks)
		PixelLetters.draw_shaded(_face, clock, Vector2(view.x - 12 - PixelLetters.width(clock, 2.0), 10), 2.0, Color.WHITE)
	if _trial.rival != null:
		var who := Records.name_of(Game.rival).to_upper()
		var line := "%s %s" % [who, GhostRun.time_text(_trial.rival.ticks)]
		PixelLetters.draw_shaded(_face, line, Vector2(view.x - 12 - PixelLetters.width(line, 1.0), 30), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	elif Options.pinned != "" and Options.switches.show_timer and Records.ticks_of(Options.pinned, _trial.info) > 0:
		var line := "%s %s" % [Records.name_of(Options.pinned).to_upper(), GhostRun.time_text(Records.ticks_of(Options.pinned, _trial.info))]
		PixelLetters.draw_shaded(_face, line, Vector2(view.x - 12 - PixelLetters.width(line, 1.0), 30), 1.0, TimesPage.GAP)
	_draw_targets(view)
	var hint_y := 12.0 if (_trial.get_parent() as MovementRoom).level.fits_screen() else view.y - 14.0
	if _trial.is_watching:
		PixelLetters.draw_centered(_face, TouchControls.hint("WATCHING    LEFT / RIGHT  SPEED %sX    ESC  LEAVE", "WATCHING    LEFT / RIGHT  SPEED %sX") % String.num(_trial.pace), Vector2(middle, hint_y), 1.0, Color.WHITE)
	elif _trial.phase == TimeTrial.Phase.READY:
		PixelLetters.draw_shaded(_face, _trial.info.name.to_upper(), Vector2(12 + TouchControls.corner(), 10), 1.5, Color.WHITE)
		var hint := TouchControls.hint("TAB  BACK TO BUILDING", "PAUSE  BACK TO BUILDING") if Game.is_building else "BREAK EVERY TARGET" if not _trial.goal.visible else "THE CLOCK STARTS WHEN YOU MOVE"
		_draw_start_hint(hint, Vector2(middle, hint_y))


## The line shown until he moves, with how to start over beside it.
func _draw_start_hint(text: String, at: Vector2) -> void:
	var retry := HoldRestart.hint()
	var line := text + ("        " if text != "" and retry != "" else "") + retry
	PixelLetters.draw_centered(_face, line, at, 1.0, Color(1, 1, 1, 0.6 + 0.4 * sin(_shown * 4.0)))


## How many targets are left, and which way those off the screen are.
func _draw_targets(view: Vector2) -> void:
	var targets: Array[Piece] = _trial.get_parent().pieces.targets()
	if targets.is_empty():
		return
	var x := view.x - 18.0
	for i in range(targets.size() - 1, -1, -1):
		var is_broken: bool = targets[i].get("is_broken") == true
		_face.draw_circle(Vector2(x, 52), 5.0, Color("17122b"))
		_face.draw_circle(Vector2(x, 52), 4.0, Color(1, 1, 1, 0.18) if is_broken else targets[i].call("color"))
		if not is_broken:
			_face.draw_circle(Vector2(x, 52), 1.6, Color.WHITE)
		x -= 12.0
	var frame := Rect2(Vector2.ZERO, view).grow(-14.0)
	var to_screen := _trial.get_viewport().get_canvas_transform()
	for target in targets:
		var at: Vector2 = to_screen * (target.call("place") as Vector2)
		if target.get("is_broken") == true or Rect2(Vector2.ZERO, view).has_point(at):
			continue
		var edge := at.clamp(frame.position, frame.end)
		var way := (at - edge).normalized()
		var side := way.orthogonal() * 5.0
		_face.draw_colored_polygon(PackedVector2Array([edge + way * 7.0, edge - way * 3.0 + side, edge - way * 3.0 - side]), Color(target.call("color"), 0.75 + 0.25 * sin(_shown * 5.0)))


## Paper in the three colors of his states, falling while the world is celebrated.
func _draw_confetti(view: Vector2) -> void:
	for i in 90:
		var start := fposmod(i * 0.377, 1.0) * 1.6
		var age := _shown - start
		if age < 0.0:
			continue
		var fall := fposmod(age * (46.0 + i * 13 % 40), view.y + 30.0) - 15.0
		var at := Vector2(fposmod(i * 97.3, view.x) + sin(age * 2.0 + i) * 14.0, fall)
		var shade: Color = [KelvinState.BRIGHT[KelvinState.ICE], KelvinState.BRIGHT[KelvinState.FLOW], KelvinState.BRIGHT[KelvinState.FIRE], FLASH][i % 4]
		_face.draw_rect(Rect2(at, Vector2(4.0, 1.0 + 4.0 * absf(sin(age * 5.0 + i)))), Color(shade, 0.85))


## The whole run on top, this level under it.
func _draw_run_clock(view: Vector2) -> void:
	var clock := GhostRun.time_text(Speedrun.ticks)
	PixelLetters.draw_shaded(_face, clock, Vector2(view.x - 12 - PixelLetters.width(clock, 2.0), 10), 2.0, FLASH)
	var line := "%d/%d  %s" % [Speedrun.splits.size() + 1, Speedrun.levels.size(), GhostRun.time_text(_trial.ticks)]
	PixelLetters.draw_shaded(_face, line, Vector2(view.x - 12 - PixelLetters.width(line, 1.0), 30), 1.0, Color.WHITE)
	if not Speedrun.rival.is_empty() and not Speedrun.splits.is_empty():
		var gap := Speedrun.gap()
		var text := ("+" if gap > 0 else "-") + GhostRun.time_text(absi(gap))
		PixelLetters.draw_shaded(_face, text, Vector2(view.x - 12 - PixelLetters.width(text, 1.0), 42), 1.0, KelvinState.BRIGHT[KelvinState.FIRE] if gap > 0 else KelvinState.BRIGHT[KelvinState.ICE])
	if _trial.phase == TimeTrial.Phase.READY:
		PixelLetters.draw_shaded(_face, _trial.info.name.to_upper(), Vector2(12 + TouchControls.corner(), 10 if _award.is_empty() else 50), 1.5, Color.WHITE)
		_draw_start_hint("", Vector2(view.x * 0.5, 12.0 if (_trial.get_parent() as MovementRoom).level.fits_screen() else view.y - 14.0))


func _draw_award(y: float) -> void:
	if _award.is_empty():
		return
	var name: String = _award.name.to_upper()
	var wide := maxf(PixelLetters.width(name, 1.5), PixelLetters.width(_award.about.to_upper(), 1.0)) + 20.0
	var out := smoothstep(0.0, 0.25, minf(_award_left, AWARD_TIME - _award_left))
	var at := Vector2(lerpf(-wide, 10.0, out), y)
	_face.draw_rect(Rect2(at, Vector2(wide, 34)), Color(0.05, 0.03, 0.12, 0.88))
	_face.draw_rect(Rect2(at, Vector2(3, 34)), FLASH)
	PixelLetters.draw_shaded(_face, name, at + Vector2(11, 6), 1.5, FLASH)
	PixelLetters.draw_shaded(_face, _award.about.to_upper(), at + Vector2(11, 21), 1.0, Color.WHITE)


func _draw_finish(view: Vector2, middle: float) -> void:
	var fade := minf(_shown * 4.0, 1.0)
	_face.draw_rect(Rect2(Vector2.ZERO, view), Color(0.04, 0.02, 0.10, 0.62 * fade))
	if Speedrun.is_on():
		_draw_split(middle)
		return
	var heading: String = "END OF RUN" if _trial.is_watching else "NEW BEST TIME" if _is_best and _old_best > 0 else _trial.info.name.to_upper()
	if _trial.has_beaten_world:
		_draw_confetti(view)
		var pop := 1.0 + 0.5 * maxf(1.0 - _shown * 3.0, 0.0)
		var cheer := "%s COMPLETE" % Game.world(Game.place).name.to_upper()
		var size := minf(3.0, (view.x - 40.0) / PixelLetters.width(cheer, 1.0))
		PixelLetters.draw_centered(_face, cheer, Vector2(middle, 14), size * pop, FLASH)
	PixelLetters.draw_centered(_face, heading, Vector2(middle, 44), 2.0, FLASH if _is_best else Color.WHITE)
	PixelLetters.draw_centered(_face, GhostRun.time_text(_trial.ticks), Vector2(middle, 68), 5.0, Color.WHITE)
	var y := 116.0
	if not _trial.is_watching:
		if _old_best > 0:
			_line(middle, y, "YOUR BEST BEFORE", _old_best)
			y += 14.0
		for who: String in Records.goals(["maker"] + Records.CREATORS.keys() + Records.bot_on(_trial.info)):
			var ticks := Records.ticks_of(who, _trial.info)
			if ticks > 0:
				_line(middle, y, Records.name_of(who).to_upper(), ticks)
				y += 14.0
	if not _trial.is_watching and not Game.is_custom() and Game.next_level().is_empty() and not Progress.is_beaten(Game.world(Game.place)):
		var left: int = Game.built_levels(Game.place).filter(func(info: Dictionary) -> bool: return not Progress.has_finished(info)).size()
		if left > 0:
			PixelLetters.draw_centered(_face, "%d MORE TO FINISH ON THIS MAP" % left, Vector2(middle, y + 2.0), 1.0, FLASH)
			y += 12.0
	PixelLetters.draw_centered(_face, _standing, Vector2(middle, y + 2.0), 1.0, FLASH)
	_list.position = Vector2(middle, maxf(y + 16.0, 168.0))


func _draw_split(middle: float) -> void:
	var is_over := Speedrun.is_over()
	var heading := "NEW BEST RUN" if is_over and _is_best and not Speedrun.rival.is_empty() else "RUN COMPLETE" if is_over else "%s  %s" % [_trial.info.name.to_upper(), GhostRun.time_text(_trial.ticks)]
	PixelLetters.draw_centered(_face, Speedrun.name_of(Speedrun.world).to_upper(), Vector2(middle, 26), 1.0, MenuList.QUIET)
	PixelLetters.draw_centered(_face, heading, Vector2(middle, 44), 2.0, FLASH if is_over else Color.WHITE)
	PixelLetters.draw_centered(_face, GhostRun.time_text(Speedrun.ticks), Vector2(middle, 68), 5.0, Color.WHITE)
	var y := 116.0
	if not Speedrun.rival.is_empty():
		_line(middle, y, "YOUR BEST RUN", int(Speedrun.rival.splits[Speedrun.splits.size() - 1]), Speedrun.ticks)
		y += 14.0
	for who: String in Records.goals([Records.shown_bot()]):
		var sum := Records.total(who, Speedrun.levels.slice(0, Speedrun.splits.size()))
		if sum.count == Speedrun.splits.size():
			_line(middle, y, Records.name_of(who).to_upper(), sum.ticks, Speedrun.ticks)
			break
	PixelLetters.draw_centered(_face, _standing, Vector2(middle, 148), 1.0, FLASH)
	_list.position = Vector2(middle, 168.0)


## One time to compare with, and how far ahead or behind this run was.
func _line(middle: float, y: float, who: String, count: int, mine := _trial.ticks) -> void:
	var gap := mine - count
	var text := "%s  %s   %s%s" % [who, GhostRun.time_text(count), "-" if gap <= 0 else "+", GhostRun.time_text(absi(gap))]
	PixelLetters.draw_centered(_face, text, Vector2(middle, y), 1.5, KelvinState.BRIGHT[KelvinState.ICE] if gap <= 0 else KelvinState.COLORS[KelvinState.FIRE])
