extends SceneTree
## Plays every best tape once on a level opened new, as a player finds it, and writes what counts:
## builds/claudebot2/times.json: {level: {"bot": steps, "maker": steps, "claude": steps}}. A tape that no longer finishes is named.
##   godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/check.gd     (LEVELS=a,b for some)
## OUT=<name> writes builds/claudebot2/<name>.json instead, so parts can run side by side.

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
		else:
			lost.append(id)
	var name := OS.get_environment("OUT") if OS.has_environment("OUT") else "times"
	FileAccess.open("res://builds/claudebot2/%s.json" % name, FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
	var ahead := out.values().filter(func(t: Dictionary) -> bool: return t.bot < t.maker).size()
	print("%d finish, %d of them faster than the maker's best. Lost: %s" % [out.size(), ahead, lost])
	RunRoom.clean_scratch()
	quit()


func _steps(who: String, id: String) -> int:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/records/%s/%s.json" % [who, id])) if FileAccess.file_exists("res://data/records/%s/%s.json" % [who, id]) else null
	return int(data.ticks) if data is Dictionary and data.has("ticks") else 0
