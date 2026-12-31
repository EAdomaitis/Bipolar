class_name BoardPage
extends Node2D
## Everyone's times on one level, or for one speedrun. The times to beat are always on top: SpankyMcCracken's and Claude's. Other bots, marked as bots, fill places nobody has taken.
## What picking someone does depends on `wants`: "race" runs against their ghost, "watch" shows their run, "" asks which.

signal closed

const PER_PAGE := 8
const WIDE := 340.0
const GOAL := Color("ffd27a")
const HEADINGS := {"race": "RACE", "watch": "WATCH", "": "LEADERBOARD"}

var info := {}
## Set instead of `info` for a speedrun: a world, or "" for the whole game.
var speedrun := ""
var is_speedrun := false
var wants := ""
var world := ""
## The level's own list of times is where it leads back to.
var is_from_times := false
var _list := MenuList.new()
var _prompt := TextPrompt.new()
var _board := {}
var _page := 0
var _title := ""
var _note := "GETTING EVERYONE'S TIMES"
var _back := Callable()


func _ready() -> void:
	_list.wide = WIDE
	_list.position = Vector2(0, 78)
	_list.letter = 1.5
	add_child(_list)
	_list.backed.connect(func() -> void: _back.call())
	_prompt.position = Vector2(0, 180)
	_prompt.visible = false
	add_child(_prompt)
	_title = Speedrun.name_of(speedrun) if is_speedrun else info.name
	_show_board()
	_fetch()


func _process(_delta: float) -> void:
	queue_redraw()


func _fetch() -> void:
	Online.get_board(get_tree(), _board_id(), _stamp(), _on_board)


func _on_board(answer: Dictionary) -> void:
	_board = answer
	if answer.has("error"):
		_note = "TRY TO BEAT CLAUDE. THESE TIMES STAY ON THIS DEVICE" if info.get("is_local", false) else "SHARE THIS LEVEL TO GIVE IT A LEADERBOARD" if _board_id() == "" else "NO CONNECTION. ONLY YOUR OWN TIMES ARE SHOWN"
	elif answer.is_held:
		_note = Online.HELD
	elif answer.total == 0:
		_note = "NOBODY IS ON THIS LEADERBOARD YET. BE THE FIRST"
	elif not answer.me.is_empty():
		_note = "YOU ARE NUMBER %d OF %d" % [answer.me.rank, answer.total]
	else:
		_note = "%d %s ON THIS LEADERBOARD" % [answer.total, "PLAYER IS" if answer.total == 1 else "PLAYERS ARE"]
	_refresh()
	_fetch_creators()


func _refresh() -> void:
	# He may already be reading one of the choices.
	if _back == _close:
		_show_board(_list.picked)


## Gets a creator's run when they have been faster than the one that came with the game.
func _fetch_creators() -> void:
	if is_speedrun or Game.is_custom(info):
		return
	for who: String in Records.CREATORS:
		var row := _online_row(who)
		var known := Records.run_of(who, info)
		if row.get("has_run", false) and (known == null or row.ticks < known.ticks):
			Online.get_run(get_tree(), info, row.name, func(answer: Dictionary) -> void:
				if not answer.has("error"):
					_refresh())


## A creator's place on this leaderboard, or nothing.
func _online_row(who: String) -> Dictionary:
	for row: Dictionary in _board.get("top", []):
		if row.name == Records.ONLINE_NAMES.get(who, ""):
			return row
	return {}


func _board_id() -> String:
	return Online.speedrun_board(speedrun) if is_speedrun else Online.board_of(info)


func _stamp() -> String:
	return Speedrun.stamp_of(speedrun) if is_speedrun else Records.stamp_of(info)


func _close() -> void:
	closed.emit()


func _show(items: Array[Dictionary], back: Callable, first := 0) -> void:
	_back = back
	items.append({"label": "Back", "act": back})
	_list.row = minf(18.0, 262.0 / items.size())
	_list.show_items(items, first, 0.1)


# The board.

func _show_board(first := 0) -> void:
	var items: Array[Dictionary] = []
	if is_speedrun:
		items.append({"label": "Start the run", "act": func() -> void: Speedrun.start(get_tree(), speedrun)})
	items.append_array(_goals())
	var mine := _my_ticks()
	var me: Dictionary = _board.get("me", {})
	items.append({"label": "You" if not Online.has_name() else Online.name_or_blank(), "tag": "" if not Online.has_name() else "You", "rank": str(me.rank) if not me.is_empty() else "", "value": GhostRun.time_text(mine) if mine > 0 else "No time yet", "color": Color.WHITE,
		"act": _pick.bind("best", mine > 0)})
	var top: Array = _board.get("top", [])
	_page = clampi(_page, 0, maxi(top.size() - 1, 0) / PER_PAGE)
	var rows := top.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE)
	# Bots fill the places nobody has taken yet.
	for bot in _rivals(top.size(), mine):
		var at := rows.find_custom(func(row: Dictionary) -> bool: return row.ticks > bot.ticks)
		rows.insert(at if at >= 0 else rows.size(), bot)
	for i in rows.size():
		var line := _rival_line(rows[i]) if rows[i].has("who") else _player_line(rows[i], mine)
		if i == 0:
			line.line = true
		items.append(line)
	if top.size() > PER_PAGE:
		var pages := (top.size() - 1) / PER_PAGE + 1
		items.append({"label": "Page", "value": "%d / %d" % [_page + 1, pages], "adjust": func(by: int) -> void:
			_page = posmod(_page + by, pages)
			_show_board()
			_list.picked = _list.items.size() - (3 if not Online.has_name() else 2)})
	if not Online.has_name():
		items.append({"label": "Pick a name to join", "act": _ask_name})
	_show(items, _close, first)


func _player_line(row: Dictionary, mine: int) -> Dictionary:
	var is_record: bool = row.rank == 1 and row.ticks <= _creator_ticks()
	var line := {"rank": str(row.rank), "label": row.name, "value": GhostRun.time_text(row.ticks), "band": row.rank % 2 == 1,
		"act": _pick.bind("best" if row.name == Online.name_or_blank() and mine > 0 else "online:" + row.name, row.has_run)}
	if is_record:
		line.tag = "World record"
		line.color = GOAL
	if Options.pinned == Records.clean_pin("online:" + row.name):
		line.tag = "World record, pinned" if is_record else "Pinned"
		line.color = TimesPage.GAP
	return line


func _rival_line(bot: Dictionary) -> Dictionary:
	var is_pinned: bool = Options.pinned == bot.who
	return {"rank": "", "label": Records.RIVALS[bot.who], "tag": "Bot, pinned" if is_pinned else "Bot", "value": GhostRun.time_text(bot.ticks), "color": TimesPage.GAP if is_pinned else TimesPage.BOT,
		"act": _pick.bind(bot.who, true)}


func _rivals(players: int, mine: int) -> Array[Dictionary]:
	if not is_speedrun and Game.is_custom(info):
		return []
	return Records.rivals_on(Speedrun.levels_of(speedrun) if is_speedrun else [info], players, mine)


## The times everyone is up against.
func _goals() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if is_speedrun:
		var theirs := _online_row("spankymccracken")
		items.append({"rank": "", "label": "SpankyMcCracken", "value": GhostRun.time_text(theirs.ticks) if not theirs.is_empty() else "Unbeaten", "color": GOAL,
			"act": func() -> void: _note = "UNBEATEN BY SPANKYMCCRACKEN" if theirs.is_empty() else "A WHOLE RUN CANNOT BE WATCHED YET, ONLY SINGLE LEVELS"})
		var levels := Speedrun.levels_of(speedrun)
		var bot := Records.total(Records.shown_bot(), levels)
		items.append({"rank": "", "label": Records.name_of(Records.shown_bot()), "value": GhostRun.time_text(bot.ticks), "color": GOAL, "adjust": _switch_bot, "act": func() -> void: _note = "ITS LEVEL TIMES ADDED UP"})
		return items
	if info.get("has_run", false):
		var theirs := Records.run_of("maker", info)
		items.append({"rank": "", "label": "%s, who made it" % (info.author if info.author != "" else "The maker"), "value": GhostRun.time_text(theirs.ticks) if theirs != null else "-", "color": GOAL, "act": _pick.bind("maker", theirs != null)})
	if Game.is_custom(info):
		return items
	for who: String in Records.CREATORS.keys() + Records.bot_on(info):
		var run := Records.run_of(who, info)
		var name := Records.name_of(who)
		items.append({"rank": "", "label": name, "value": GhostRun.time_text(run.ticks) if run != null else "Unbeaten", "color": GOAL,
			"act": _pick.bind(who, true) if run != null else func() -> void: _note = "UNBEATEN BY %s. YOU CAN BE FIRST" % name.to_upper()})
		if Records.BOTS.has(who) and Records.BOTS.keys().all(func(bot: String) -> bool: return Records.run_of(bot, info) != null):
			items[-1].adjust = _switch_bot
	return items


## Left and right on Claude's row: the usual bot or the optimized one.
func _switch_bot(_by: int) -> void:
	Records.switch_bot()
	_note = "AS FAST AS WE KNOW HOW TO GO" if Options.switches.fast_bot else "PLAYS LIKE AN AVERAGE PLAYER"
	_show_board(_list.picked)


func _my_ticks() -> int:
	if is_speedrun:
		return int(Speedrun.best(speedrun).get("ticks", 0))
	var run := Records.run_of("best", info)
	return run.ticks if run != null else 0


func _creator_ticks() -> int:
	var run := Records.run_of(Records.fastest_creator(info), info) if not is_speedrun and not Game.is_custom(info) else null
	return run.ticks if run != null else 1 << 30


# Picking someone.

func _pick(who: String, has_run: bool) -> void:
	if is_speedrun:
		_note = "ITS LEVEL TIMES ADDED UP" if Records.is_bot(who) else "A WHOLE RUN CANNOT BE WATCHED YET, ONLY SINGLE LEVELS" if who != "best" else "YOUR OWN BEST RUN"
	elif not has_run:
		_note = "BEAT THE LEVEL FIRST" if who == "best" else "ONLY THE FASTEST HUNDRED KEEP THEIR RUN"
	elif wants != "":
		_go(who, wants)
	else:
		var name := Records.name_of(who) if who != "maker" else str(info.author)
		var at := _list.picked
		var items: Array[Dictionary] = [
			{"label": "Race " + name, "act": _go.bind(who, "race")},
			{"label": "Watch " + name, "act": _go.bind(who, "watch")},
		]
		var pin := Records.clean_pin(who)
		if pin != "":
			var is_pinned := pin == Options.pinned
			items.append({"label": "Stop comparing" if is_pinned else "Compare my times", "act": func() -> void:
				Records.pin("" if is_pinned else pin)
				_note = "YOUR TIMES ARE NO LONGER COMPARED WITH THEIRS" if is_pinned else "THEIR TIMES NOW SHOW NEXT TO YOURS EVERYWHERE"
				_show_board(at)})
		if who.begins_with("online:"):
			items.append({"label": "Report this name", "act": func() -> void:
				Online.report(get_tree(), "name", who.trim_prefix("online:"), func(answer: Dictionary) -> void:
					_note = Online.why(answer).to_upper() if answer.has("error") else "THANKS. SOMEONE WILL LOOK AT IT")})
		_show(items, _show_board.bind(at))


func _go(who: String, how: String) -> void:
	if not who.begins_with("online:"):
		_play(who, how)
		return
	_note = "GETTING THEIR RUN"
	Online.get_run(get_tree(), info, who.trim_prefix("online:"), func(answer: Dictionary) -> void:
		if answer.has("error"):
			_note = Online.why(answer).to_upper()
		else:
			_play(who, how))


func _play(who: String, how: String) -> void:
	if is_from_times:
		Game.play_from_times(get_tree(), world, info, who, how == "watch")
	else:
		Game.play(get_tree(), info, who, how == "watch")


func _ask_name() -> void:
	NamePage.ask_name(get_tree(), _prompt, func(answer: Dictionary) -> void:
		_note = Online.why(answer).to_upper() if answer.has("error") else "WELCOME, " + str(answer.name)
		if not answer.has("error"):
			_show_board()
			# The times from before are on their way too.
			get_tree().create_timer(1.5).timeout.connect(_fetch))


func _draw() -> void:
	draw_rect(Rect2(-WIDE * 0.5 - 24, 6, WIDE + 48, 346), Color(0.05, 0.03, 0.12, 0.92))
	draw_rect(Rect2(-WIDE * 0.5 - 24, 6, WIDE + 48, 346), Color(KelvinState.COLORS[KelvinState.FLOW], 0.6), false, 1.0)
	PixelLetters.draw_centered(self, HEADINGS[wants] if not is_speedrun else "SPEEDRUN", Vector2(0, 14), 1.0, KelvinState.BRIGHT[KelvinState.ICE])
	PixelLetters.draw_centered(self, _title.to_upper(), Vector2(0, 27), minf(2.5, WIDE / PixelLetters.width(_title, 1.0)), Color.WHITE)
	PixelLetters.draw_centered(self, _note, Vector2(0, 54), 1.0, MenuList.QUIET)
	var gap := _gap_text()
	if gap != "" and _back == _close:
		PixelLetters.draw_centered(self, gap, Vector2(0, 65), 1.0, TimesPage.GAP)


## How far the player is from whoever they pinned.
func _gap_text() -> String:
	if is_speedrun or Options.pinned == "" or _my_ticks() == 0:
		return ""
	var theirs := Records.ticks_of(Options.pinned, info)
	if theirs == 0:
		return ""
	var gap := _my_ticks() - theirs
	return "YOU ARE %s %s %s" % [GhostRun.time_text(absi(gap)), "BEHIND" if gap > 0 else "AHEAD OF", Records.name_of(Options.pinned).to_upper()]
