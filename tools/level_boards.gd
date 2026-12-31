extends SceneTree
## Lists the main levels and which version of each one the online leaderboards are for, so spankylabs.com/play/100 can add up
## whole-game times and show one level at a time. The bots' times come from the game itself. tools/build_web.sh runs it, so the list always fits the game it ships with.
##   Godot --headless --path . -s tools/level_boards.gd -- builds/web/index.levels.json builds/web/index.boards.json
## A second file name gets every level with a leaderboard, by difficulty and world, for spankylabs.com/valhalla.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_write(args[0], Speedrun.levels_of("").map(_level))
	if args.size() > 1:
		var worlds := []
		for world: Dictionary in Game.catalog().worlds:
			var levels := TimesPage.timed_levels(world).filter(func(info: Dictionary) -> bool: return Online.board_of(info) != "").map(_level)
			if not levels.is_empty():
				worlds.append({"id": world.id, "name": world.name, "color": world.get("color", "ffffff"), "is_extra": world.get("is_extra", false), "levels": levels})
		# Another difficulty is another entry here, and the page then shows a switch for it.
		_write(args[1], {"modes": [{"id": "normal", "name": "Normal", "worlds": worlds}]})
	quit()


func _level(info: Dictionary) -> Dictionary:
	var bots := {}
	for who: String in Records.BOTS.keys() + Records.RIVALS.keys():
		var ticks := Records.ticks_of(who, info)
		if ticks > 0:
			bots[who] = ticks
	return {"id": Online.board_of(info), "stamp": Records.stamp_of(info), "name": info.name, "bots": bots}


func _write(path: String, what: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(what))
	file.close()
	print("%s written" % path.get_file())
