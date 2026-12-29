extends SceneTree
## Puts a creator's newest runs from the online leaderboards into the game, for people playing without a connection
## and so their runs can be raced at once. Only faster runs replace what is there. Run it before each release:
##   Godot --headless --path . --audio-driver Dummy -s tools/fetch_creator_times.gd

const AT_ONCE := 6

var _levels: Array = []
var _busy := 0
var _new := 0
var _failed := 0


func _initialize() -> void:
	Online.save_path = "user://fetch_creator_times.json" # Never written: only reads the leaderboards.
	Online.is_on = true
	for world: Dictionary in Game.catalog().worlds:
		for info: Dictionary in TimesPage.timed_levels(world):
			if Online.board_of(info) != "":
				_levels.append(info)


func _process(_delta: float) -> bool:
	while _busy < AT_ONCE and not _levels.is_empty():
		_busy += 1
		_ask(_levels.pop_front())
	if _busy > 0 or not _levels.is_empty():
		return false
	print("%d new times, %d failed" % [_new, _failed])
	return true


func _ask(info: Dictionary) -> void:
	Online.get_board(self, Online.board_of(info), Records.stamp_of(info), func(board: Dictionary) -> void:
		if board.has("error"):
			_done(info, "could not be read")
			return
		for who: String in Records.ONLINE_NAMES:
			var name: String = Records.ONLINE_NAMES[who]
			for row: Dictionary in board.top:
				var known := Records._run_of(who, info)
				if row.name == name and row.has_run and (known == null or row.ticks < known.ticks):
					Online.get_run(self, info, name, func(answer: Dictionary) -> void:
						_done(info, "its run could not be read" if answer.has("error") else _keep(who, name, info)))
					return
		_done(info))


func _keep(who: String, name: String, info: Dictionary) -> String:
	var run := Records._run_of("online:" + name, info)
	var known := Records._run_of(who, info)
	var file := FileAccess.open(Records.CREATOR_FOLDER % [who, info.id], FileAccess.WRITE)
	if file == null:
		return "could not be saved"
	file.store_string(JSON.stringify(run.to_dict()))
	_new += 1
	print("%s: %s (was %s)" % [info.id, GhostRun.time_text(run.ticks), GhostRun.time_text(known.ticks) if known != null else "unbeaten"])
	return ""


func _done(info: Dictionary, problem := "") -> void:
	_busy -= 1
	if problem != "":
		_failed += 1
		print("%s %s" % [info.id, problem])
