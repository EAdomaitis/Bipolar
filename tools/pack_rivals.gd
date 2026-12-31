extends SceneTree
## Puts the rivals' runs in the game: one small file for each level, and one with all their times.
##   Godot --headless --path . --audio-driver Dummy -s tools/pack_rivals.gd
## Make the runs first with tools/claudebot2/rivals.gd. A run for an older version of its level is left out and named.

const FROM := "res://builds/claudebot2/rivals/%s/%s.json"
const TO := "res://data/records/rivals"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(TO)
	var times := {}
	var missing := 0
	for world: Dictionary in Game.catalog().worlds:
		if world.get("in_progress", false):
			continue
		for info: Dictionary in TimesPage.timed_levels(world):
			if Online.board_of(info) == "":
				continue
			var runs := {}
			var ticks := {}
			for who: String in Records.RIVALS:
				var path := FROM % [who, info.id]
				var run := GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path))) if FileAccess.file_exists(path) else null
				if run == null or run.stamp != Records.stamp_of(info):
					missing += 1
					print("no run: %s on %s" % [who, info.id])
					continue
				runs[who] = run.pack()
				ticks[who] = run.ticks
			if runs.is_empty():
				continue
			times[info.id] = {"stamp": Records.stamp_of(info), "ticks": ticks}
			FileAccess.open("%s/%s.json" % [TO, info.id], FileAccess.WRITE).store_string(JSON.stringify(runs))
	FileAccess.open(Records.RIVAL_TIMES, FileAccess.WRITE).store_string(JSON.stringify(times))
	print("%d levels packed, %d runs missing" % [times.size(), missing])
	for who: String in Records.RIVALS:
		var sum := 0
		for info: Dictionary in TimesPage.all_levels():
			sum += int(times.get(info.id, {"ticks": {}}).ticks.get(who, 0))
		print("%s: %s" % [Records.RIVALS[who], GhostRun.time_text(sum)])
	quit()
