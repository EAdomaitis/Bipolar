class_name TimesPage
extends Node2D
## Every level with its times, for hunting the creators' records.
## Up and down pick a level, the dash button picks who to compare with, left and right jump between worlds, and Enter opens its leaderboard.

signal closed

const ROW := 15.0
const TOP := 76.0
const SHOWN := 15
## Right edges of the four columns of times. The second is a creator's, or a pinned player's. The third is a bot's.
const COLUMNS := [-18.0, 78.0, 204.0, 268.0]
## Where a click opens the choice of who to compare with: the names over the times.
const COMPARE := Rect2(-14, 54, 288, 19)
const WIDE := 270.0
const BOT := Color("d9b3ff")
const BEST_BOT := Color("ff9de2")
const GAP := Color("ffe07a")

## Rows from top to bottom: {"world"} for a heading or {"world", "level"}.
var rows: Array[Dictionary] = []
var picked := 1
var _scroll := 0.0
## How far a finger has pulled the list since it last moved on.
var _pulled := 0.0
## The leaderboard of the picked level, while it is open.
var _board: BoardPage
var _time := 0.0
## The choice of who to compare with, while it is open.
var _choice := MenuList.new()
var _seen := 0
## Finding any player by name: what was asked, and who fits.
var _prompt := TextPrompt.new()
var _found: Array = []
var _is_finding := false
var _choice_note := ""


func _ready() -> void:
	_choice.visible = false
	_choice.wide = 356.0
	_choice.row = 18.0
	_choice.letter = 1.5
	_choice.position = Vector2(0, 98)
	_choice.backed.connect(_close_choice)
	add_child(_choice)
	_prompt.position = Vector2(0, 180)
	_prompt.visible = false
	_prompt.answered.connect(_on_typed)
	add_child(_prompt)
	if Options.pinned.begins_with("online:"):
		Online.get_times(get_tree(), Records.name_of(Options.pinned))
	for world: Dictionary in Game.catalog().worlds:
		var levels := timed_levels(world)
		if levels.is_empty() or not Progress.is_unlocked(world):
			continue
		rows.append({"world": world, "levels": levels})
		for info: Dictionary in levels:
			rows.append({"world": world, "level": info})
	CreatorTimes.refresh(get_tree(), rows.filter(func(row: Dictionary) -> bool: return row.has("level")).map(func(row: Dictionary) -> Dictionary: return row.level))


## A world's finished work: playable and with a clock.
static func timed_levels(world: Dictionary) -> Array:
	return world.levels.filter(func(info: Dictionary) -> bool: return Game.is_built(info) and not info.get("is_lab", false))


## The game itself, without extras like the target rooms.
static func all_levels() -> Array:
	var all := []
	for world: Dictionary in Game.catalog().worlds:
		if not world.get("is_extra", false):
			all.append_array(timed_levels(world))
	return all


func pick_level(id: String) -> void:
	for i in rows.size():
		if rows[i].get("level", {}).get("id", "") == id:
			picked = i
	_scroll = _wanted_scroll()


func _wanted_scroll() -> float:
	return clampf(picked - SHOWN * 0.5, 0.0, maxf(rows.size() - SHOWN, 0.0))


func move(by: int) -> void:
	picked = posmod(picked + by, rows.size())
	if not rows[picked].has("level"):
		picked = posmod(picked + by, rows.size())


func jump_world(by: int) -> void:
	var heads := range(rows.size()).filter(func(i: int) -> bool: return not rows[i].has("level"))
	var now := 0
	for i in heads.size():
		if heads[i] < picked:
			now = i
	picked = heads[posmod(now + by, heads.size())] + 1


func open_board() -> void:
	var row := rows[picked]
	_board = BoardPage.new()
	_board.info = row.level
	_board.world = row.world.id
	_board.is_from_times = true
	add_child(_board)
	_board.closed.connect(func() -> void:
		_board.queue_free()
		_board = null)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or rows.is_empty() or _board != null or _choice.visible:
		return
	var way := MenuList.direction_of(event)
	if way.y != 0:
		move(way.y)
	elif way.x != 0:
		jump_world(way.x)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index == MOUSE_BUTTON_LEFT and COMPARE.has_point(get_global_transform_with_canvas().affine_inverse() * event.position):
			_open_choice()
		elif event.button_index == MOUSE_BUTTON_LEFT and _row_under(event) >= 0:
			# A finger may be about to slide, so its first tap only picks.
			var is_new := _row_under(event) != picked
			picked = _row_under(event)
			get_viewport().set_input_as_handled()
			if not (TouchControls.is_on and is_new):
				open_board()
			return
	elif event is InputEventMouseMotion and TouchControls.is_on:
		_pull(event)
		return
	elif event is InputEventMouseMotion:
		if _row_under(event) >= 0:
			picked = _row_under(event)
		return
	elif Options.is_press(event, "dash"):
		_open_choice()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		SoundBoard.menu(self, &"menu_pick")
		open_board()
		return
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		closed.emit()
		return
	else:
		return
	SoundBoard.menu(self, &"menu_move")
	get_viewport().set_input_as_handled()


## Everyone he can measure himself against, with their times on the whole game.
func _open_choice() -> void:
	_is_finding = false
	_choice_note = "THEIR TIMES AND THE GAP SHOW EVERYWHERE"
	_choice.show_items(_choices(), maxi(_choices().find_custom(func(item: Dictionary) -> bool: return item.has("tag")), 0), 0.15)


func _choices() -> Array[Dictionary]:
	_seen = Records._players.size()
	var levels := all_levels()
	var items: Array[Dictionary] = []
	var shown := _found if _is_finding else Records.pin_choices(levels)
	for one: Dictionary in shown:
		if _is_finding:
			one.total = Records.total(one.who, levels)
		var sum: Dictionary = one.total
		var item := {"label": Records.name_of(one.who), "value": GhostRun.time_text(sum.ticks) if sum.count == levels.size() else "%d of %d" % [sum.count, levels.size()],
			"act": _choose.bind(one.who)}
		if one.who == Records.pinned() or Records.pinned() == "creator" and Records.CREATORS.has(one.who):
			item.tag = "Now"
			item.color = GAP
		items.append(item)
	items.append({"label": "Find another player" if _is_finding else "Find a player by name", "color": KelvinState.BRIGHT[KelvinState.ICE], "act": func() -> void: _prompt.ask("Whose times?", "", Online.LONGEST_NAME)})
	items.append({"label": "Back", "act": _open_choice if _is_finding else _close_choice})
	return items


func _choose(who: String) -> void:
	Records.pin(who)
	if who.begins_with("online:"):
		Online.get_times(get_tree(), Records.name_of(who))
	_close_choice()


func _on_typed(text: String) -> void:
	var name := Online.clean_name(text)
	if name == "":
		return
	_choice_note = "LOOKING FOR %s" % name
	Online.find_players(get_tree(), name, func(answer: Dictionary) -> void: _on_found(name, answer))


## Players come from the leaderboards, and the bots are found by name too.
func _on_found(name: String, answer: Dictionary) -> void:
	var names: Array = answer.get("names", Records._players.keys().filter(func(one: String) -> bool: return name in one))
	var who: Array = names.map(func(one: String) -> String: return Records.clean_pin("online:" + one))
	who.append_array((Records.BOTS.keys() + Records.RIVALS.keys()).filter(func(bot: String) -> bool: return name in Records.name_of(bot).to_upper()))
	who = who.filter(func(one: String) -> bool: return one != "" and one != "online:" + Online.name_or_blank())
	if who.is_empty():
		_choice_note = Online.why(answer).to_upper() if answer.has("error") else "NOBODY CALLED %s HAS A TIME YET" % name
		return
	_found = who.slice(0, 10).map(func(one: String) -> Dictionary: return {"who": one})
	_is_finding = true
	_choice_note = "PLAYERS CALLED %s" % name
	for one: Dictionary in _found:
		if one.who.begins_with("online:"):
			Online.get_times(get_tree(), Records.name_of(one.who), func(_answer: Dictionary) -> void: _seen = -1)
	_choice.show_items(_choices(), 0, 0.15)


func _close_choice() -> void:
	_choice.visible = false


## Slides the list under a finger, and stops at its ends.
func _pull(event: InputEventMouseMotion) -> void:
	if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		return
	_pulled -= event.relative.y
	var by := int(_pulled / ROW)
	_pulled -= by * ROW
	var next := clampi(picked + by, 1, rows.size() - 1)
	if not rows[next].has("level"):
		next += 1 if by > 0 else -1
	picked = next


func _row_under(event: InputEventMouse) -> int:
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	var over := int(floorf((at.y - TOP) / ROW + _scroll))
	var is_inside := absf(at.x) < WIDE and at.y >= TOP and at.y < TOP + SHOWN * ROW
	return over if is_inside and over >= 0 and over < rows.size() and rows[over].has("level") else -1


func _process(delta: float) -> void:
	_time += delta
	_scroll = lerpf(_scroll, _wanted_scroll(), 1.0 - exp(-14.0 * delta))
	# Players are found while the leaderboards come in.
	if _choice.visible and _seen != Records._players.size():
		var at := _choice.picked
		_choice.items = _choices()
		_choice.picked = mini(at, _choice.items.size() - 1)
	queue_redraw()


func _draw() -> void:
	if _board != null:
		return
	if _choice.visible:
		draw_rect(Rect2(-202, 40, 404, 286), Color(0.05, 0.03, 0.12, 0.92))
		draw_rect(Rect2(-202, 40, 404, 286), Color(KelvinState.COLORS[KelvinState.FLOW], 0.6), false, 1.0)
		PixelLetters.draw_centered(self, "COMPARE MY TIMES WITH", Vector2(0, 52), 2.0, Color.WHITE)
		PixelLetters.draw_centered(self, _choice_note, Vector2(0, 74), 1.0, MenuList.QUIET)
		return
	draw_rect(Rect2(-WIDE - 14, 6, WIDE * 2.0 + 28, 346), Color(0.05, 0.03, 0.12, 0.84))
	PixelLetters.draw_shaded(self, "LEADERBOARDS", Vector2(-WIDE, 14), 2.5, Color.WHITE)
	PixelLetters.draw_shaded(self, "WHOLE GAME", Vector2(-WIDE, 42), 1.5, MapScreen.DONE)
	_draw_totals(all_levels(), 42, 1.5)
	var fast: bool = Options.switches.fast_bot
	var column := 2 if Records.BOTS.has(Records.pinned()) else 1
	var left: float = COLUMNS[column - 1] + 9.0
	draw_rect(Rect2(left, 57, COLUMNS[column] + 7.0 - left, TOP + SHOWN * ROW - 60.0), Color(GAP, 0.09))
	draw_rect(Rect2(left, 57, COLUMNS[column] + 7.0 - left, 1), Color(GAP, 0.8))
	_right("GAP TO " + Records.name_of(Records.pinned()).to_upper(), COLUMNS[3], 20, 1.0, GAP)
	for i in 4:
		_right(["YOU", Records.RIVALS.get(_person(), Records.name_of(_person())).to_upper(), "CLAUDE OPTIMIZED" if fast else "CLAUDE", "GAP"][i], COLUMNS[i], 62, 1.0, _bot_color() if i == 2 else GAP if i == 3 else BOT if i == 1 and Records.RIVALS.has(_person()) else MenuList.QUIET)
	for i in rows.size():
		var y := TOP + (i - _scroll) * ROW
		if y < TOP - 4.0 or y > TOP + (SHOWN - 0.6) * ROW:
			continue
		if rows[i].has("level"):
			_draw_level(rows[i].level, y, i == picked)
		else:
			var color: Color = MapScreen.LAND[rows[i].world.theme][1]
			draw_rect(Rect2(-WIDE, y + 10, WIDE * 2.0, 1), Color(color, 0.5))
			PixelLetters.draw_shaded(self, rows[i].world.name.to_upper(), Vector2(-WIDE, y), 1.0, color)
			_draw_totals(rows[i].levels, y, 1.0)
	var on_pad := HoldRestart.is_on_pad()
	PixelLetters.draw_centered(self, TouchControls.hint("%s  COMPARE WITH...     %s  EVERYONE'S TIMES     < >  WORLD     %s  BACK" % [Options.fill_keys("{dash}").to_upper(), "A" if on_pad else "ENTER", "B" if on_pad else "ESC"], "TAP A NAME ABOVE TO COMPARE     TAP A LEVEL TWICE FOR EVERYONE'S TIMES"), Vector2(0, 340), 1.0, MenuList.QUIET)


## Whose times stand beside the player's: the creators', or those of a pinned player or rival.
func _person() -> String:
	return Records.pinned() if Records.pinned().begins_with("online:") or Records.RIVALS.has(Records.pinned()) else "creator"


func _person_color() -> Color:
	return BOT if Records.RIVALS.has(_person()) else KelvinState.BRIGHT[KelvinState.ICE]


func _bot_color() -> Color:
	return BEST_BOT if Options.switches.fast_bot else BOT


func _draw_level(info: Dictionary, y: float, is_picked: bool) -> void:
	if is_picked:
		draw_rect(Rect2(-WIDE - 6, y - 3, WIDE * 2.0 + 12, ROW - 1), Color(KelvinState.COLORS[KelvinState.FLOW], 0.38 + 0.06 * sin(_time * 5.0)))
	PixelLetters.draw_shaded(self, info.name.to_upper(), Vector2(-WIDE + 10, y), 1.0, Color.WHITE if is_picked else MenuList.QUIET)
	var mine := Records.run_of("best", info)
	var theirs := Records.ticks_of(_person(), info)
	var goal := Records.ticks_of(Records.pinned(), info)
	_right(GhostRun.time_text(mine.ticks) if mine != null else "-", COLUMNS[0], y, 1.0, Color.WHITE)
	_right(GhostRun.time_text(theirs) if theirs > 0 else "UNBEATEN" if _person() == "creator" else "-", COLUMNS[1], y, 1.0, _person_color())
	var bot := Records.run_of(Records.shown_bot(), info)
	_right(GhostRun.time_text(bot.ticks) if bot != null else "-", COLUMNS[2], y, 1.0, _bot_color())
	if mine != null and goal > 0:
		_draw_gap(mine.ticks - goal, y, 1.0)


## Adds up a list of levels. Until every level has a time, the sum is dim and says how many it covers.
func _draw_totals(levels: Array, y: float, size: float) -> void:
	var mine := Records.total("best", levels)
	var theirs := Records.total(_person(), levels)
	var goal := Records.total(Records.pinned(), levels)
	var colors := [Color.WHITE, _person_color(), _bot_color()]
	for i in 3:
		var sum: Dictionary = [mine, theirs, Records.total(Records.shown_bot(), levels)][i]
		var is_whole: bool = sum.count == levels.size()
		var text := GhostRun.time_text(sum.ticks) if sum.count > 0 else "-"
		_right(text if is_whole else "%s  %d/%d" % [text, sum.count, levels.size()], COLUMNS[i], y, size if is_whole else 1.0, colors[i] if is_whole else Color(colors[i], 0.55))
	if mine.count == levels.size() and goal.count == levels.size():
		_draw_gap(mine.ticks - goal.ticks, y, 1.0)


func _draw_gap(ticks: int, y: float, size: float) -> void:
	_right(("+" if ticks > 0 else "-") + GhostRun.time_text(absi(ticks)), COLUMNS[3], y, size, KelvinState.BRIGHT[KelvinState.FIRE] if ticks > 0 else Color("7fe6b0"))


func _right(text: String, edge: float, y: float, size: float, color: Color) -> void:
	PixelLetters.draw_shaded(self, text, Vector2(edge - PixelLetters.width(text, size), y), size, color)
