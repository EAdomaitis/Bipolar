extends SceneTree
## Writes what the leaderboards need to know about every level, to check the times sent in: where it starts and ends,
## its checkpoints, portals and walls. Run it after any level changes or is added, then run the file on the database.
##   Godot --headless --path . --audio-driver Dummy -s tools/leaderboard_facts.gd -- <website>/supabase/015_game_facts.sql

## A time shorter than this share of the fastest there is waits for the makers to look at it.
const LEAST := 0.3


func _initialize() -> void:
	var to := OS.get_cmdline_user_args()
	if to.size() != 1:
		print("Say where to write it")
		quit(1)
		return
	var rows: Array[String] = []
	var boards: Array[String] = []
	for world: Dictionary in Game.catalog().worlds:
		if world.get("in_progress", false):
			continue
		for info: Dictionary in TimesPage.timed_levels(world):
			rows.append(_row(info.id, Records.stamp_of(info), facts_of(info)))
			var best := _best(info)
			if best > 0:
				boards.append("  ('%s', %d)" % [info.id, int(best * LEAST)])
		if not TimesPage.timed_levels(world).is_empty():
			rows.append(_run_row(world.id))
	rows.append(_run_row(""))
	var text := "-- Made by Bipolar's tools/leaderboard_facts.gd. Do not change it by hand. Safe to run again. Needs 014.\n\n"
	text += "-- A limit only ever goes down, so a time that was let in stays possible.\ninsert into public.game_boards (level, least) values\n%s\non conflict (level) do update set least = least(game_boards.least, excluded.least);\n\n" % ",\n".join(boards)
	text += "delete from public.game_facts;\ninsert into public.game_facts (level, stamp, facts) values\n%s;\n" % ",\n".join(rows)
	var file := FileAccess.open(to[0], FileAccess.WRITE)
	file.store_string(text)
	print("%d boards" % rows.size())
	quit()


static func facts_of(info: Dictionary) -> Dictionary:
	var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.level_path(info)))
	var pieces: Array = level.get("pieces", [])
	return {
		"homes": [level.spawn] + level.get("checkpoints", []),
		"goal": level.get("goal"),
		"bullseyes": pieces.filter(func(p: Dictionary) -> bool: return p.kind == "bullseye").size(),
		"portals": pieces.filter(func(p: Dictionary) -> bool: return p.kind == "portal").map(func(p: Dictionary) -> Array: return p.a + p.b),
		"solids": level.solids,
	}


func _best(info: Dictionary) -> int:
	var best := 0
	for who: String in Records.CREATORS.keys() + Records.BOTS.keys():
		var run := Records.run_of(who, info)
		if run != null and (best == 0 or run.ticks < best):
			best = run.ticks
	return best


func _run_row(id: String) -> String:
	return _row(Online.speedrun_board(id), Speedrun.stamp_of(id), {"levels": Speedrun.levels_of(id).map(func(info: Dictionary) -> String: return info.id)})


func _row(board: String, stamp: String, facts: Dictionary) -> String:
	return "  ('%s', '%s', '%s')" % [board, stamp, JSON.stringify(facts).replace("'", "''")]
