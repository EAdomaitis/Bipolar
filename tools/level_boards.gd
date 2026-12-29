extends SceneTree
## Lists the main levels and which version of each one the online leaderboards are for, so spankylabs.com/play/100 can add up
## whole-game times. tools/build_web.sh runs it, so the list always fits the game it ships with.
##   Godot --headless --path . -s tools/level_boards.gd -- builds/web/index.levels.json


func _initialize() -> void:
	var levels: Array = Speedrun.levels_of("").map(func(info: Dictionary) -> Dictionary:
		return {"id": Online.board_of(info), "stamp": Records.stamp_of(info)})
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(levels))
	file.close()
	print("%d levels listed" % levels.size())
	quit()
