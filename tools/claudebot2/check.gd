extends SceneTree
## Plays every best tape once on a level opened new, as a player finds it, and writes what counts:
## builds/claudebot2/times.json: {level: {"bot": steps, "maker": steps, "claude": steps}}. A tape that no longer finishes is named.
##   godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/check.gd     (LEVELS=a,b for some)
## OUT=<name> writes builds/claudebot2/<name>.json instead, so parts can run side by side.

## SHIP=1 also puts each run in the game, as Claude Optimized, when it beats the one there.
const SHIPPED := "res://data/records/claude_optimized/%s.json"
const BEST := "res://builds/claudebot2/best"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	var rooms := RunRoom.new(self)
	var out := {}
	var lost: Array[String] = []
	var wanted := OS.get_environment("LEVELS").split(",", false)
	for file in DirAccess.get_files_at(BEST):
		var id := file.trim_suffix(".txt")
		if file.get_extension() != "txt" or not wanted.is_empty() and id not in wanted:
			continue
		rooms.info = RunRoom.find(id)
		var result := await rooms.play(Tape.unpack(FileAccess.get_file_as_string(BEST + "/" + file)), 0, Callable(), Callable(), true)
		if result.done:
			out[id] = {"bot": result.ticks, "maker": _steps("spankymccracken", id), "claude": _steps("claude", id)}
			var there := _shipped(id)
			if OS.get_environment("SHIP") == "1" and (there == null or result.ticks < there.ticks):
				var run := rooms.room.trial.run
				run.ticks = result.ticks
				run.stamp = Records.stamp_of(rooms.info)
				DirAccess.make_dir_recursive_absolute(SHIPPED.get_base_dir())
				FileAccess.open(SHIPPED % id, FileAccess.WRITE).store_string(JSON.stringify(run.to_dict()))
		else:
			lost.append(id)
	var name := OS.get_environment("OUT") if OS.has_environment("OUT") else "times"
	FileAccess.open("res://builds/claudebot2/%s.json" % name, FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
	var ahead := out.values().filter(func(t: Dictionary) -> bool: return t.bot < t.maker).size()
	print("%d finish, %d of them faster than the maker's best. Lost: %s" % [out.size(), ahead, lost])
	RunRoom.clean_scratch()
	quit()


## The run in the game, if it still fits the level.
func _shipped(id: String) -> GhostRun:
	return Records.run_of("claude_optimized", RunRoom.find(id))


func _steps(who: String, id: String) -> int:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/records/%s/%s.json" % [who, id])) if FileAccess.file_exists("res://data/records/%s/%s.json" % [who, id]) else null
	return int(data.ticks) if data is Dictionary and data.has("ticks") else 0
